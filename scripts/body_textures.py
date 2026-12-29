"""Paint the pictures of the bodies: skin, eyes, cloth and hair.

The app multiplies each color picture by one tone, so these pictures contain only the differences: lips, nails, brows, folds and seams.
The normal pictures add small shapes that the mesh is too coarse to show. All of them are drawn from the rest pose of the body.
"""
import struct
import subprocess
import zlib

import numpy as np

SKIN, CLOTH = 1024, 1024
# Open skin is darker than white, so that nails can be paler than it. SceneBody.openSkin in the app has the same values.
OPEN = np.array([0.97, 0.90, 0.86])


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-15)


def ramp(x, start, end):
    t = np.clip((x - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


def blend(color, other, amount):
    return color + np.asarray(amount)[..., None] * (np.asarray(other, float) - color)


class Noise:
    """Smooth random values in space, from -1 to 1."""

    def __init__(self, seed):
        self.grid = np.random.default_rng(seed).uniform(-1, 1, (32, 32, 32))

    def __call__(self, p):
        cell = np.floor(p).astype(int)
        f = p - cell
        f = f * f * (3 - 2 * f)
        out = 0
        for corner in range(8):
            bits = [corner >> a & 1 for a in range(3)]
            weight = np.prod([f[..., a] if bits[a] else 1 - f[..., a] for a in range(3)], 0)
            out = out + weight * self.grid[tuple((cell[..., a] + bits[a]) % 32 for a in range(3))]
        return out


# Pictures

def save(path, picture, jpeg):
    """Write rows from the top. A value of 1 is white."""
    rows = (np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8)
    height, width = rows.shape[:2]
    raw = b"".join(b"\0" + row.tobytes() for row in rows)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    png = path.with_suffix(".png")
    png.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 2, 0, 0, 0))
                    + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", str(jpeg), png, "--out", path.with_suffix(".jpg")],
                   check=True, stdout=subprocess.DEVNULL)
    png.unlink()


def read_mask(path, folder):
    """The red channel of a picture from the source, with the first row at the bottom."""
    flat = folder / "mask.bmp"
    subprocess.run(["sips", "-s", "format", "bmp", path, "--out", flat], check=True, stdout=subprocess.DEVNULL)
    data = flat.read_bytes()
    start, width, height, bits = (struct.unpack_from(form, data, at)[0] for form, at in (("<I", 10), ("<i", 18), ("<i", 22), ("<H", 28)))
    row = (width * bits // 8 + 3) // 4 * 4
    pixels = np.frombuffer(data, np.uint8, row * abs(height), start).reshape(abs(height), row)[:, :width * bits // 8]
    pixels = pixels.reshape(abs(height), width, bits // 8)[:, :, -2 if bits == 32 else -1] / 255
    return pixels if height > 0 else pixels[::-1]


def sample(picture, uv):
    size = np.array(picture.shape[::-1])
    p = np.clip(uv * size - 0.5, 0, size - 1.001)
    cell = p.astype(int)
    f = p - cell
    x, y = cell[..., 0], cell[..., 1]
    return ((1 - f[..., 0]) * (1 - f[..., 1]) * picture[y, x] + f[..., 0] * (1 - f[..., 1]) * picture[y, x + 1]
            + (1 - f[..., 0]) * f[..., 1] * picture[y + 1, x] + f[..., 0] * f[..., 1] * picture[y + 1, x + 1])


class Canvas:
    """The values of the mesh at each pixel of a square picture. The first row is at the bottom."""

    def __init__(self, size, corners, values):
        """`corners` has the picture position and `values` the mesh values for the three corners of each triangle."""
        self.values = np.zeros((size, size, values.shape[2]))
        self.filled = np.zeros((size, size), bool)
        for uv, value in zip(corners * size - 0.5, values):
            low, high = np.floor(uv.min(0)).astype(int).clip(0), np.ceil(uv.max(0)).astype(int).clip(max=size - 1)
            (ax, ay), (bx, by), (cx, cy) = uv
            area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
            if abs(area) < 1e-9 or (high < low).any():
                continue
            x, y = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
            v = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area
            w = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area
            inside = (v > -0.02) & (w > -0.02) & (v + w < 1.02)
            x, y, v, w = x[inside], y[inside], v[inside], w[inside]
            self.values[y, x] = value[0] + v[:, None] * (value[1] - value[0]) + w[:, None] * (value[2] - value[0])
            self.filled[y, x] = True

    def spread(self, picture, passes=6):
        """Repeat the edge of each island, so that small copies of the picture do not show the background."""
        picture, filled = picture.copy(), self.filled.copy()
        for _ in range(passes):
            total, count = np.zeros_like(picture), np.zeros(filled.shape)
            for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
                near = np.roll(filled, step, axis)
                total += np.roll(picture, step, axis) * near[..., None]
                count += near
            new = ~filled & (count > 0)
            picture[new] = total[new] / count[new][:, None]
            filled |= new
        return picture

    def bumps(self, height, place):
        """A normal picture for a height in meters over the points in `place`."""
        def slope(axis):
            step = np.roll(place, -1, axis) - np.roll(place, 1, axis)
            size = np.linalg.norm(step, axis=2)
            known = np.roll(self.filled, -1, axis) & np.roll(self.filled, 1, axis) & (size > 1e-6) & (size < 0.03)
            return np.where(known, (np.roll(height, -1, axis) - np.roll(height, 1, axis)) / np.where(known, size, 1), 0)
        normal = unit(np.stack([-slope(1), -slope(0), np.ones_like(height)], 2))
        return self.spread(np.where(self.filled[..., None], normal, [0, 0, 1])) * 0.5 + 0.5


# The layout

# The corner and the scale of each island of the source texture map.
PLACES = {"head": (0.004, 0.004, 1.4), "hand": (0.508, 0.004, 2.5), "body": (0.508, 0.478, 0.6),
          "eye": (0.010, 0.946, 3.6), "ball": (0.215, 0.950, 0.2), "other eye": (0.230, 0.946, 3.6), "inside": (0.090, 0.946, 0.2), "foot": (0.150, 0.946, 0.2)}


class Layout:
    """New places for the islands of the source texture map. The head and the hands get most of the picture. Both hands use one place."""
    def __init__(self, body):
        s = body.source
        parent, corner = [], {}

        def top(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        first = []
        for face, uvs in zip(s.faces, s.uvs):
            here = []
            for v, uv in zip(face, uvs):
                key = (v, round(uv[0], 5), round(uv[1], 5))
                if key not in corner:
                    corner[key] = len(parent)
                    parent.append(len(parent))
                here.append(corner[key])
            for other in here[1:]:
                parent[top(other)] = top(here[0])
            first.append(here[0])
        island = np.array([top(i) for i in first])
        self.kind = np.empty(len(s.faces), object)
        self.uvs = [None] * len(s.faces)
        self.cloth = [None] * len(s.faces)
        for i in np.unique(island):
            mine = np.nonzero(island == i)[0]
            uv = np.concatenate([s.uvs[f] for f in mine])
            low, high = uv.min(0), uv.max(0)
            vertices = np.unique(np.concatenate([s.faces[f] for f in mine]))
            names, counts = np.unique(body.main[vertices], return_counts=True)
            name = names[counts.argmax()]
            if s.is_eye[vertices].all():
                kind = "ball" if body.points[vertices, 2].mean() < body.at("eye.L")[2] else "eye" if name.endswith("L") else "other eye"
            elif name.startswith("finger"):
                kind = "hand"
            elif name.startswith(("foot", "toe")):
                kind = "foot"
            elif name == "head":
                kind = "head" if len(mine) > 1000 else "inside"
            else:
                kind = "body"
            self.kind[mine] = kind
            x, y, scale = PLACES[kind]
            mirror = kind == "hand" and name.endswith("L")
            for f in mine:
                c = np.array(s.uvs[f])
                local = np.stack([high[0] - c[:, 0] if mirror else c[:, 0] - low[0], c[:, 1] - low[1]], 1)
                self.uvs[f] = local * scale + [x, y]
                self.cloth[f] = (local if kind == "body" else local * 0) / 0.85 + 0.004


# Skin

def cavity(body):
    """How far each point is inside a hollow: 0 on open skin, 1 in a deep fold."""
    x, out = body.points, np.zeros(len(body.points))
    smooth = x
    for step in range(1, 13):
        smooth = body.smooth(smooth)
        if step in (2, 5, 12):
            depth = ((smooth - x) * body.normal).sum(1) / body.scale
            out = np.maximum(out, ramp(depth, 0.0004 * step**0.5, 0.0022 * step**0.5))
    for _ in range(2):
        out = 0.5 * out + 0.5 * body.smooth(out[:, None])[:, 0]
    return out


def nearest(p, points):
    """The distance from each place to the closest of the points."""
    out = np.empty(len(p))
    for start in range(0, len(p), 4096):
        part = p[start:start + 4096]
        square = (part**2).sum(1)[:, None] + (points**2).sum(1)[None] - 2 * part @ points.T
        out[start:start + 4096] = np.sqrt(square.min(1).clip(0))
    return out


def near(p, center, radius):
    return np.exp(-(((p - center) / np.asarray(radius)) ** 2).sum(-1))


def skin(body, layout, masks, folder):
    s, k = body.source, body.scale
    hollow = cavity(body)
    values = np.concatenate([body.points, body.normal, hollow[:, None]], 1)
    corners, data = [], []
    for f, face in enumerate(s.faces):
        # The left hand uses the picture of the right hand.
        if layout.kind[f] == "foot" or layout.kind[f] == "hand" and body.points[face, 0].mean() > 0:
            continue
        for t in range(1, len(face) - 1):
            pick = [0, t, t + 1]
            corners.append(layout.uvs[f][pick])
            data.append(np.concatenate([values[[face[c] for c in pick]], np.array([s.uvs[f][c] for c in pick]),
                                        np.full((3, 1), list(PLACES).index(layout.kind[f]))], 1))
    canvas = Canvas(SKIN, np.array(corners), np.array(data))
    p, n, hollow, old, kind = (canvas.values[..., a:b] for a, b in ((0, 3), (3, 6), (6, 7), (7, 9), (9, 10)))
    hollow, kind = hollow[..., 0], kind[..., 0].round()
    head, hand, eye, inside = (canvas.filled & (kind == list(PLACES).index(name)) for name in ("head", "hand", "eye", "inside"))
    trunk, eye = kind == list(PLACES).index("body"), eye | canvas.filled & (kind == list(PLACES).index("other eye"))
    color, height = np.full(p.shape, 1.0) * OPEN, np.zeros(p.shape[:2])
    speckle, strands = Noise(3), Noise(4)
    color *= 1 + 0.018 * speckle(p * 55 / k)[..., None] + 0.012 * speckle(p * 160 / k)[..., None]
    color = blend(color, color * [0.82, 0.62, 0.58], np.where(trunk, 0.25, 0.7) * hollow)

    # Warm places, where the blood is near the surface.
    left, right = body.at("eye.L"), body.at("eye.R")
    warm = np.zeros(height.shape)
    face = p - (left + right) / 2
    front = ramp(n[..., 2], 0.0, 0.5)
    for side in (-1, 1):
        warm += 0.34 * near(face, [side * 0.043 * k, -0.038 * k, 0.03 * k], np.array([0.022, 0.018, 0.05]) * k) * front
        warm += 0.55 * near(face, [side * 0.078 * k, -0.008 * k, -0.07 * k], np.array([0.017, 0.036, 0.03]) * k)
    warm += 0.55 * near(face, [0, -0.036 * k, 0.07 * k], np.array([0.016, 0.014, 0.05]) * k)
    warm += 0.25 * near(face, [0, -0.105 * k, 0.05 * k], np.array([0.02, 0.012, 0.05]) * k)
    warm *= head
    for finger in "12345":
        for joint, reach in (("2", 0.010), ("3", 0.008)) if finger != "1" else (("2", 0.011), ("3", 0.010)):
            warm += 0.30 * near(p, body.at(f"finger{finger}-{joint}.R"), reach * k) * hand
        knuckle, tip = body.at(f"finger{finger}-1.R"), body.at(f"finger{finger}-3.R")
        way = unit(tip - body.at(f"finger{finger}-2.R"))
        warm += 0.34 * ramp((p - tip) @ way, 0.004 * k, 0.022 * k) * (np.linalg.norm(p - tip, axis=2) < 0.034 * k) * hand
        warm += 0.22 * near(p, knuckle, 0.014 * k) * hand
    for side in "LR":
        warm += 0.4 * near(p, body.at(f"lowerarm01.{side}") - [0, 0, 0.03 * k], 0.032 * k) * trunk
    color = blend(color, color * [1.0, 0.82, 0.84], warm.clip(0, 1))

    # Lips
    lips = ramp(sample(masks["lips"], old), 0.25, 0.75) * head
    color = blend(color, color * [0.90, 0.66, 0.70], 0.80 * lips)
    height -= 0.00022 * k * lips * (0.5 + 0.5 * np.sin(p[..., 0] / k * 2600 + 2 * strands(p * 300 / k)))
    color[inside] = np.where(p[inside][:, 1:2] > left[1] - 0.03 * k, [0.80, 0.56, 0.52], [0.42, 0.20, 0.19])

    # Brows of short strokes, and the line of the lashes along each lid.
    edge = lid_edges(body, layout)
    for side, eyeball in ((1, left), (-1, right)):
        across = side * p[..., 0] / k
        t = (across - 0.0125) / 0.038
        rise = (p[..., 1] - left[1]) / k - (0.0204 + 0.0097 * np.sin(np.pi * (0.10 + 0.65 * t.clip(0, 1))) - 0.003 * t)
        half = 0.0042 * (0.62 + 0.38 * np.sin(np.pi * (0.25 + 0.6 * t.clip(0, 1)))) * (1 - 0.72 * t.clip(0, 1) ** 2.5)
        stroke = strands(np.stack([(across * 0.75 - rise * 0.9) * 1150, (rise + across * 0.4) * 130, 0 * t + side], 2))
        shape = ramp(half - abs(rise) + 0.0009 * stroke, -0.0006, 0.0014) * ramp(t, -0.06, 0.10) * ramp(1.04 - t, 0, 0.12)
        shape *= head * (n[..., 2] > 0.1)
        color = blend(color, color * [0.42, 0.31, 0.26], (0.80 + 0.2 * stroke).clip(0, 1) * shape)
        height += 0.0004 * k * shape * (0.5 + 0.5 * stroke)
        line = edge[side]
        away = np.full(height.shape, 1.0)
        close = head & (np.linalg.norm(p - eyeball, axis=2) < 0.035 * k)
        distance = np.linalg.norm(p[close][:, None] - line[None], axis=2)
        away[close] = distance.min(1) / k
        upper = np.zeros(height.shape)
        upper[close] = ramp(line[distance.argmin(1), 1] - eyeball[1], -0.0035 * k, 0.001 * k)
        color = blend(color, color * [0.26, 0.20, 0.18], (1 - ramp(away, 0.0006, 0.0011 + 0.0011 * upper)) * (0.25 + 0.75 * upper))

    # Nails: a pink plate, a pale edge and a groove around it.
    nail = sample(masks["nails"], old) * hand
    plate = ramp(nail, 0.35, 0.65)
    color = blend(color, [1.0, 0.955, 0.965], 0.9 * plate)
    for finger in "12345":
        tip, way = body.at(f"finger{finger}-3.R"), unit(body.at(f"finger{finger}-3.R") - body.at(f"finger{finger}-2.R"))
        mine = np.linalg.norm(p - tip, axis=2) < 0.036 * k
        along = (p - tip) @ way
        last = along[mine & (plate > 0.5)]
        if len(last):
            color = blend(color, [1.0, 1.0, 1.0], 0.9 * plate * mine * ramp(along, last.max() - 0.0026 * k, last.max() - 0.0012 * k))
    rim = ramp(nail, 0.05, 0.4) * (1 - ramp(nail, 0.5, 0.95))
    color = blend(color, color * [0.93, 0.78, 0.77], 0.6 * rim)
    height += k * (0.0005 * plate - 0.0003 * rim)

    # Creases across the finger joints.
    for finger in "12345":
        for a, b in (("1", "2"), ("2", "3")):
            start, joint = body.at(f"finger{finger}-{a}.R"), body.at(f"finger{finger}-{b}.R")
            along = (p - joint) @ unit(joint - start) / k
            close = ramp(0.017 * k - np.linalg.norm(p - joint, axis=2), 0, 0.006 * k) * hand
            wave = along + 0.0009 * strands(p * 260 / k)
            lines = sum(share * np.exp(-(((wave - at) / 0.0006) ** 2)) for at, share in ((-0.0032, 0.45), (0, 1), (0.0029, 0.35)))
            color = blend(color, color * [0.93, 0.80, 0.78], 0.5 * close * lines.clip(0, 1))
            height -= 0.00035 * k * close * lines

    # Short hair at the sides and the back, which gets thinner to the edge.
    line = scalp(p, body)
    fade = ramp(line, 0.0, 0.034) * head
    crop = strands(p * [420, 210, 420] / k)
    crop_color = blend(OPEN * [0.46, 0.36, 0.31], OPEN * [0.33, 0.255, 0.225], ramp(line, 0.02, 0.05))
    color = blend(color, crop_color, fade * (0.86 + 0.14 * crop) * 0.96)
    height += 0.0003 * k * fade * crop

    color[eye] = eyes(p[eye], left, right)
    place = np.where(canvas.filled[..., None], p, 0)
    save(folder / "skin", canvas.spread(np.where(canvas.filled[..., None], color, 0.9))[::-1], jpeg=88)
    save(folder / "skin_bumps", canvas.bumps(height, place)[::-1], jpeg=92)


def lid_edges(body, layout):
    """The points where the skin of the face turns into the eye socket, for each side."""
    outer, inner = set(), set()
    for f, face in enumerate(body.source.faces):
        if layout.kind[f] == "head":
            outer.update(face)
        elif layout.kind[f] == "inside" and body.points[face, 1].mean() > body.at("eye.L")[1] - 0.03 * body.scale:
            inner.update(face)
    edge = body.points[sorted(outer & inner)]
    out = {}
    for side, name in ((1, "eye.L"), (-1, "eye.R")):
        mine = edge[np.sign(edge[:, 0]) == side] - body.at(name)
        mine = mine[np.argsort(np.arctan2(mine[:, 1], mine[:, 0]))]
        steps = np.linspace(0, 1, 12)[:, None]
        out[side] = np.concatenate([a + steps * (b - a) for a, b in zip(mine, np.roll(mine, -1, 0))]) + body.at(name)
    return out


def eyes(p, left, right):
    """A round iris with a dark ring, a pupil and a small reflection of a lamp."""
    ball = p - np.where(p[:, :1] > 0, left, right)
    way = unit(ball)
    angle = np.degrees(np.arccos(way[:, 2].clip(-1, 1)))
    color = np.full(p.shape, 1.0) * [0.955, 0.95, 0.945]
    color = blend(color, color * [0.93, 0.80, 0.78], ramp(angle, 45, 85))
    ray = 0.5 + 0.5 * np.sin(np.arctan2(way[:, 1], way[:, 0]) * 22)
    iris = blend(np.full(p.shape, 1.0) * [0.34, 0.25, 0.17], [0.60, 0.46, 0.30], ramp(angle, 27, 12) * (0.55 + 0.45 * ray))
    iris = blend(iris, [0.12, 0.085, 0.065], ramp(angle, 24, 29))
    color = blend(color, iris, 1 - ramp(angle, 28.5, 31))
    color = blend(color, [0.02, 0.018, 0.018], 1 - ramp(angle, 11.5, 13.5))
    lamp = np.degrees(np.arccos((way @ unit(np.array([-0.24, 0.24, 1.0]))).clip(-1, 1)))
    return blend(color, [1, 1, 1], 1 - ramp(lamp, 4.5, 6.5))


def scalp(p, body):
    """The height above the edge of the short hair, in units of the adult head."""
    k, eye = body.scale, body.at("eye.L")
    x = p - [0, eye[1], body.head_middle]
    around = np.degrees(np.arctan2(abs(x[..., 0]), x[..., 2]))
    line = np.interp(around, [0, 25, 45, 58, 68, 78, 88, 95, 116, 128, 180],
                     [0.068, 0.066, 0.058, 0.040, 0.012, -0.004, 0.012, 0.022, 0.018, -0.040, -0.062])
    return x[..., 1] / k - line


# Cloth

def cloth(body, layout, hems, folder):
    """Folds, seams and hems of the shirt and the trousers. `hems` has points along the open edges of each piece."""
    s, k = body.source, body.scale
    corners, data = [], []
    for f, face in enumerate(s.faces):
        if layout.kind[f] == "body":
            for t in range(1, len(face) - 1):
                pick = [0, t, t + 1]
                corners.append(layout.cloth[f][pick])
                data.append(body.points[[face[c] for c in pick]])
    canvas = Canvas(CLOTH, np.array(corners), np.array(data))
    p = canvas.values
    q = p / k
    soft, wide = Noise(11), Noise(12)
    bend = np.stack([wide(q * 9 + shift) for shift in (0, 7.3, 13.7)], 2)

    def ridge(at):
        """Long soft folds with narrow valleys."""
        return 1 - abs(soft(at)) * 2
    at = {n: body.at(n) / k for n in ("upperarm01.L", "lowerarm01.L", "upperleg01.L", "lowerleg01.L", "foot.L")}
    x = np.stack([abs(q[..., 0]), q[..., 1], q[..., 2]], 2)
    hip, knee, ankle = at["upperleg01.L"][1], at["lowerleg01.L"], at["foot.L"][1]
    way = unit(at["lowerarm01.L"] - at["upperarm01.L"])
    along = (x - at["upperarm01.L"]) @ way
    arm = ramp(along, 0.02, 0.07) * (x[..., 0] > at["upperarm01.L"][0] - 0.01)
    trunk = (1 - arm) * ramp(q[..., 1], hip - 0.02, hip + 0.03)
    legs = (1 - arm) * (1 - ramp(q[..., 1], hip - 0.02, hip + 0.03))
    fold = np.zeros(q.shape[:2])
    # The shirt is pulled from below the arm and collects at the waist.
    pit = at["upperarm01.L"] + [-0.025, -0.075, 0]
    spoke, reach = np.arctan2(x[..., 1] - pit[1], pit[0] - x[..., 0]), np.linalg.norm((x - pit)[..., :2], axis=2)
    fold += 0.0050 * trunk * ridge(np.stack([spoke * 2.6 + 0.8 * bend[..., 0], reach * 4, 9 * q[..., 2] + 3 * q[..., 0]], 2)) * ramp(reach, 0.03, 0.08) * (1 - ramp(reach, 0.08, 0.18)) * (0.4 + 0.6 * ramp(q[..., 2], -0.03, 0.04))
    low = 1 - ramp(q[..., 1], hip + 0.08, hip + 0.26)
    fold += 0.0066 * trunk * low * ridge((q + 0.035 * bend) * [5, 21, 5] + np.stack([0 * q[..., 0], 5 * x[..., 0], 0 * q[..., 0]], 2))
    fold += 0.0032 * trunk * ridge((q + 0.05 * bend) * [13, 5, 13] + 5)
    fold += 0.0042 * arm * ridge(np.stack([along * 24 + 3.2 * q[..., 2] * 8 + 1.2 * bend[..., 1], q[..., 2] * 7, q[..., 0] * 3], 2))
    # The trousers fold at the hip, behind the knee and above the shoe.
    bent = np.exp(-(((q[..., 1] - knee[1]) / 0.075) ** 2))
    stack = 1 - ramp(q[..., 1], ankle + 0.03, ankle + 0.16)
    top = ramp(q[..., 1], hip - 0.17, hip - 0.04)
    fold += 0.0050 * legs * bent * ridge((q + 0.03 * bend) * [8, 27, 8] + np.stack([0 * x[..., 0], 9 * abs(q[..., 2]), 0 * x[..., 0]], 2))
    fold += 0.0058 * legs * stack * ridge((q + 0.025 * bend) * [9, 25, 9] + 3)
    fold += 0.0042 * legs * top * ridge(np.stack([(x[..., 0] * 0.7 + (q[..., 1] - hip) * 1.0) * 19 + bend[..., 0], x[..., 2] * 6, 0 * x[..., 0]], 2))
    fold += 0.0026 * legs * ridge((q + 0.05 * bend) * [11, 4, 11] + 9)
    height, shade = fold * k, np.ones(fold.shape)
    shade -= 0.17 * ramp(-fold, 0.0, 0.0045)
    for name, points in hems.items():
        chosen = canvas.filled & (legs > 0.5 if name == "Trousers" else legs < 0.98)
        for sparse in (True, False):
            # Most of the cloth is far from a hem, so measure it to every tenth point first.
            away = nearest(p[chosen], points[::10] if sparse else points) / k
            if sparse:
                chosen[chosen] = away < 0.035
        seam = np.exp(-(((away - 0.017) / 0.0016) ** 2))
        height[chosen] += k * (0.0010 * (1 - ramp(away, 0.014, 0.017)) - 0.0011 * seam)
        shade[chosen] -= 0.20 * seam
    side = np.exp(-((x[..., 2] - knee[2] + 0.004) / 0.0018) ** 2) * legs * (x[..., 0] > knee[0])
    height -= k * 0.0010 * side
    shade -= 0.14 * side
    shade += 0.020 * soft(q * 330)
    color = np.repeat((shade * 0.97)[..., None], 3, 2)
    save(folder / "cloth", canvas.spread(np.where(canvas.filled[..., None], color, 0.95))[::-1], jpeg=85)
    save(folder / "cloth_bumps", canvas.bumps(height, np.where(canvas.filled[..., None], p, 0))[::-1], jpeg=92)


# Hair

class Hair:
    """Short swept hair. The shell is a grid around the head: columns go around it, rows go from the top to the edge."""
    COLUMNS, ROWS, WIDE, HIGH = 112, 26, 1024, 512

    def __init__(self, body):
        self.body, self.k = body, body.scale
        self.center = np.array([0, body.at("eye.L")[1] + 0.035 * self.k, body.head_middle])
        head = np.array([m in ("head", "neck03", "neck02") for m in body.main]) & ~body.source.is_eye
        tri = body.tri[head[body.tri].all(1)]
        self.corners = body.points[tri] - self.center
        self.noise = Noise(21)

    def radius(self, ways):
        """The distance to the outside of the head."""
        a, ab, ac = self.corners[:, 0], self.corners[:, 1] - self.corners[:, 0], self.corners[:, 2] - self.corners[:, 0]
        out = np.zeros(len(ways))
        for start in range(0, len(ways), 256):
            d = ways[start:start + 256, None]
            h = np.cross(d, ac[None])
            det = (h * ab).sum(2)
            det = np.where(abs(det) < 1e-12, np.inf, det)
            u = -(h * a).sum(2) / det
            q = np.cross(-a, ab)
            v = (d * q[None]).sum(2) / det
            t = (ac * q).sum(1)[None] / det
            hit = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
            out[start:start + 256] = np.where(hit, t, 0).max(1)
        return out

    @staticmethod
    def ways(around, up):
        return np.stack([np.sin(around) * np.cos(up), np.sin(up), np.cos(around) * np.cos(up)], -1)

    def edge(self, around):
        """The elevation of the edge of the long hair for each direction around the head."""
        a = np.degrees(np.abs((around + np.pi) % (2 * np.pi) - np.pi))
        line = np.interp(a, [0, 25, 45, 60, 75, 100, 130, 180], [0.071, 0.069, 0.063, 0.050, 0.038, 0.031, 0.012, -0.012]) * self.k
        steps = np.radians(np.linspace(75, -25, 41))
        grid = np.stack([np.repeat(around, len(steps)), np.tile(steps, len(around))], 1)
        height = (self.radius(self.ways(grid[:, 0], grid[:, 1])) * np.sin(grid[:, 1])).reshape(len(around), -1)
        height += self.center[1] - self.body.at("eye.L")[1]
        return np.array([np.interp(l, h[::-1], steps[::-1]) for l, h in zip(line, height)])

    def locks(self, way, fine):
        """The height of the locks from 0 to 1, and with `fine` also single strands. The hair grows from the crown in all directions."""
        crown = unit(np.array([0.10, 0.80, -0.60]))
        right = unit(np.cross([0, 1, 0], crown))
        away = np.arccos((way @ crown).clip(-1, 1))
        around = np.arctan2(way @ right, way @ np.cross(crown, right))
        # Comb the hair to one side.
        around = around + 0.55 * away + 0.16 * self.noise(way * 2.6 + 2)
        ring = np.stack([np.cos(around), np.sin(around)], -1)

        def strands(count, long):
            return self.noise(np.concatenate([ring * count, (away * long)[..., None]], -1) + 9)
        big = np.abs(np.sin(11 * around + 0.5 * strands(3, 1.5))) ** 0.6
        small = np.abs(np.sin(29 * around + 1.6 * strands(6, 2))) ** 0.8
        out = 0.62 * big + 0.38 * small
        if fine:
            out = out + 0.16 * strands(26, 2.5) + 0.10 * strands(60, 3.5)
        # The locks end at the crown, where they are too narrow to see.
        return 0.7 + (out - 0.7) * ramp(away, 0.05, 0.55)

    def thickness(self, way, t):
        side = ramp(np.abs(way[..., 0]), 0.45, 0.9)
        front = ramp(way[..., 2], 0.15, 0.75)
        rear = ramp(-way[..., 2], 0.1, 0.8)
        full = 0.0145 + 0.0135 * front * (1 - side) + 0.004 * ramp(way[..., 1], 0.6, 1) - 0.005 * side - 0.004 * rear
        # The hair is full at the forehead and gets thin at the sides and the back.
        thin = np.maximum(side, rear)
        share = np.minimum((1 - t) / (0.16 + 0.55 * thin), 1)
        return full * (np.sqrt((1 - (1 - share) ** 2).clip(0)) * (1 - thin) + share * thin)

    def surface(self, around, t, edge, fine=False):
        up = np.pi / 2 + t * (edge - np.pi / 2)
        way = self.ways(around, up)
        lift = self.thickness(way, t)
        return way, lift * (0.70 + 0.40 * self.locks(way, fine))

    def mesh(self):
        around = np.linspace(0, 2 * np.pi, self.COLUMNS + 1)
        rows = np.linspace(0, 1, self.ROWS + 1) ** 0.9
        edge = self.edge(around)
        a, t = np.meshgrid(around, rows)
        way, lift = self.surface(a, t, np.broadcast_to(edge, a.shape))
        base = self.radius(way.reshape(-1, 3)).reshape(a.shape)
        points = self.center + way * (base - 0.0012 * self.k * (t > 0.99) + lift * self.k)[..., None]
        uv = np.stack([a / (2 * np.pi), 1 - t], -1)
        wide = self.COLUMNS + 1
        faces, uvs = [], []
        for r in range(self.ROWS):
            for c in range(self.COLUMNS):
                quad = [(r, c), (r + 1, c), (r + 1, c + 1), (r, c + 1)]
                # The columns end where they start, so that the shading has no seam.
                loop = [i * wide + j % self.COLUMNS for i, j in quad]
                keep = [0, 1, 2] if r == 0 else [0, 1, 2, 3]
                faces.append([0 if r == 0 and i == 0 else loop[i] for i in keep])
                uvs.append(np.array([uv[quad[i]] for i in keep]))
        used = np.unique(np.concatenate(faces))
        renumber = {v: i for i, v in enumerate(used)}
        return points.reshape(-1, 3)[used], [[renumber[v] for v in f] for f in faces], uvs

    def paint(self, folder):
        around = (np.arange(self.WIDE) + 0.5) / self.WIDE * 2 * np.pi
        t = 1 - (np.arange(self.HIGH) + 0.5) / self.HIGH
        a, t = np.meshgrid(around, t)
        edge = np.broadcast_to(self.edge(around), a.shape)
        way, lift = self.surface(a, t, edge, fine=True)
        coarse = self.surface(a, t, edge)[1]
        locks = self.locks(way, True)
        place = way * 0.105 * self.k
        detail = lift - coarse + 0.2 * (coarse - self.thickness(way, t) * 0.95)

        def slope(axis):
            step = np.linalg.norm(np.gradient(place, axis=axis), axis=2)
            return np.gradient(detail * self.k, axis=axis) / np.maximum(step, 1.5e-4 * self.k)
        normal = unit(np.stack([-slope(1), -slope(0), np.ones_like(t)], 2))
        shade = 0.70 + 0.30 * ramp(locks, 0.05, 0.95)
        color = shade[..., None] * np.array([1.0, 0.985, 0.97])
        save(folder / "hair", color[::-1], jpeg=88)
        save(folder / "hair_bumps", (normal * 0.5 + 0.5)[::-1], jpeg=92)
