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
# The tints of the app for skin and hair. Brows and the short crop use their ratio, so they keep the color of the hair.
TINTS = {"skin": 0xF4C9B0, "helperSkin": 0xE3AE8A, "grayHair": 0xA4A2A0, "chestnut": 0x7A5238, "darkHair": 0x4A352B}
ANGLES = [0, 25, 45, 60, 75, 100, 130, 180]
# `edge` is the hairline in meters above the eyes for the angles in ANGLES, from the face to the nape. `crop` is the lower end of
# the short hair that is painted on the skin below it. `cap` is the thickness of the hair and `lock` the height of each lock.
STYLES = {
    "grey": {"edge": [0.076, 0.082, 0.066, 0.050, 0.036, 0.030, 0.002, -0.034],
             "crop": [0.069, 0.075, 0.056, 0.016, 0.000, 0.022, -0.034, -0.060], "cap": 0.0055, "lock": 0.0035},
    "bun": {"edge": [0.079, 0.074, 0.058, 0.040, 0.020, 0.004, -0.028, -0.046],
            "crop": [0.070, 0.065, 0.049, 0.029, 0.004, -0.010, -0.040, -0.055], "cap": 0.0075, "lock": 0.0042},
    "tousled": {"edge": [0.066, 0.068, 0.060, 0.046, 0.034, 0.028, 0.004, -0.030],
                "crop": [0.060, 0.062, 0.050, 0.006, -0.010, 0.018, -0.032, -0.058], "cap": 0.0100, "lock": 0.0085},
    "child": {"edge": [0.056, 0.056, 0.050, 0.036, 0.022, 0.014, -0.010, -0.034],
              "crop": [0.050, 0.050, 0.042, 0.022, 0.006, 0.002, -0.026, -0.052], "cap": 0.0095, "lock": 0.0060},
}
# The place and the radius of the front of an eye in the skin picture. The rim is EYE_REACH degrees from the middle of the pupil.
EYE, EYE_REACH = (0.455, 0.953, 0.040), 62


def tint_ratio(hair, skin_name):
    """How much darker than the skin the hair is, for each color channel."""
    color = lambda name: np.array([TINTS[name] >> shift & 255 for shift in (16, 8, 0)], float)
    return np.minimum(color(hair) / color(skin_name), 1)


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
        border = ~self.filled

        def slope(axis):
            nonlocal border
            step = np.roll(place, -1, axis) - np.roll(place, 1, axis)
            size = np.linalg.norm(step, axis=2)
            # Neighbors in the picture can be far apart on the body, where two islands touch.
            known = np.roll(self.filled, -1, axis) & np.roll(self.filled, 1, axis) & (size > 1e-6)
            near = size < 4 * np.median(size[known])
            border = border | known & ~near
            known &= near
            return np.where(known, (np.roll(height, -1, axis) - np.roll(height, 1, axis)) / np.where(known, size, 1), 0)
        across, along = slope(1), slope(0)
        # The directions of the picture turn at the border of an island, so the surface is flat there. Else it shows as a dotted line.
        flat = border.astype(float)
        for _ in range(4):
            wider = np.max([np.roll(flat, shift, axis) for shift in (-1, 1) for axis in (0, 1)], 0)
            flat = np.maximum(flat, 0.8 * wider)
        across, along = across * (1 - flat), along * (1 - flat)
        normal = unit(np.stack([-across, -along, np.ones_like(height)], 2))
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
                if s.is_eye[s.faces[f]].all():
                    self.uvs[f] = eye_place(body, s.faces[f])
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


def skin(body, layout, masks, folder, person):
    s, k = body.source, body.scale
    style, hair = STYLES[person["style"]], tint_ratio(person["hair"], person["skin"])
    woman, old = person["style"] == "bun", person["style"] == "grey"
    hollow = cavity(body)
    values = np.concatenate([body.points, body.normal, hollow[:, None]], 1)
    corners, data = [], []
    for f, face in enumerate(s.faces):
        # The left hand uses the picture of the right hand.
        if layout.kind[f] in ("foot", "eye", "other eye", "ball") or layout.kind[f] == "hand" and body.points[face, 0].mean() > 0:
            continue
        for t in range(1, len(face) - 1):
            pick = [0, t, t + 1]
            corners.append(layout.uvs[f][pick])
            data.append(np.concatenate([values[[face[c] for c in pick]], np.array([s.uvs[f][c] for c in pick]),
                                        np.full((3, 1), list(PLACES).index(layout.kind[f]))], 1))
    canvas = Canvas(SKIN, np.array(corners), np.array(data))
    p, n, hollow, place_old, kind = (canvas.values[..., a:b] for a, b in ((0, 3), (3, 6), (6, 7), (7, 9), (9, 10)))
    hollow, kind = hollow[..., 0], kind[..., 0].round()
    head, hand, inside = (canvas.filled & (kind == list(PLACES).index(name)) for name in ("head", "hand", "inside"))
    trunk = kind == list(PLACES).index("body")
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
    lips = ramp(sample(masks["lips"], place_old), 0.30, 0.95) * head * (1 - 0.7 * ramp(abs(p[..., 0]) / k, 0.018, 0.027))
    color = blend(color, color * ([0.90, 0.62, 0.66] if woman else [0.95, 0.78, 0.77]), 0.8 * lips)
    height -= 0.00010 * k * lips * (0.5 + 0.5 * np.sin(p[..., 0] / k * 2600 + 2 * strands(p * 300 / k)))
    color[inside] = np.where(p[inside][:, 1:2] > left[1] - 0.03 * k, [0.80, 0.56, 0.52], [0.42, 0.20, 0.19])

    # Brows of short strokes, and the line of the lashes along each lid.
    edge = lid_edges(body, layout)
    for side, eyeball in ((1, left), (-1, right)):
        across = side * p[..., 0] / k
        t = (across - 0.0125) / 0.038
        rise = (p[..., 1] - left[1]) / k - (0.0204 + 0.0097 * np.sin(np.pi * (0.10 + 0.65 * t.clip(0, 1))) - (-0.001 if old else 0.003) * t)
        half = (0.0030 if woman else 0.0048 if old else 0.0042) * (0.62 + 0.38 * np.sin(np.pi * (0.25 + 0.6 * t.clip(0, 1)))) * (1 - 0.72 * t.clip(0, 1) ** 2.5)
        stroke = strands(np.stack([(across * 0.75 - rise * 0.9) * 1150, (rise + across * 0.4) * 130, 0 * t + side], 2))
        shape = ramp(half - abs(rise) + 0.0009 * stroke, -0.0006, 0.0014) * ramp(t, -0.06, 0.10) * ramp(1.04 - t, 0, 0.12)
        shape *= head * (n[..., 2] > 0.1)
        color = blend(color, color * (hair * 0.82), (0.80 + 0.2 * stroke).clip(0, 1) * shape * (0.75 if old else 1))
        height += 0.0004 * k * shape * (0.5 + 0.5 * stroke)
        line = edge[side]
        away = np.full(height.shape, 1.0)
        close = head & (np.linalg.norm(p - eyeball, axis=2) < 0.035 * k)
        distance = np.linalg.norm(p[close][:, None] - line[None], axis=2)
        away[close] = distance.min(1) / k
        upper = np.zeros(height.shape)
        upper[close] = ramp(line[distance.argmin(1), 1] - eyeball[1], -0.0035 * k, 0.001 * k)
        lash = 0.0019 if woman else 0.0011
        color = blend(color, color * [0.26, 0.20, 0.18], (1 - ramp(away, 0.0006, 0.0011 + lash * upper)) * (0.25 + 0.75 * upper))

    # Nails: a pink plate, a pale edge and a groove around it.
    nail = sample(masks["nails"], place_old) * hand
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

    # Knuckles and tendons on the back of the hand.
    wrist = body.at("wrist.R")
    back = unit(np.cross(body.at("finger2-1.R") - wrist, body.at("finger5-1.R") - wrist))
    if back[1] + 0.5 * -back[0] < 0:
        back = -back
    top = ramp((n * back).sum(2), 0.2, 0.75) * hand
    for finger in "2345":
        knuckle = body.at(f"finger{finger}-1.R")
        bump = near(p, knuckle, 0.0085 * k) * top
        height += 0.0008 * k * bump
        way = knuckle - wrist
        share = np.clip(((p - wrist) @ way) / (way @ way), 0, 1)
        away = np.linalg.norm(p - wrist - share[..., None] * way, axis=2) / k
        # The tendons lie below the skin of the back, about a centimeter above the joint line.
        away = np.sqrt(np.maximum(away**2 - 0.011**2, 0))
        tendon = np.exp(-((away / 0.0055) ** 2)) * ramp(share, 0.25, 0.55) * (1 - ramp(share, 0.85, 1.0)) * top
        height += 0.0002 * k * tendon
        color = blend(color, color * [1.0, 0.93, 0.92], 0.5 * bump)

    # Age: lines on the forehead, beside the eyes and from the nose to the mouth, and a short beard shadow.
    if old:
        eyes_middle = (left + right) / 2
        face = (p - eyes_middle) / k
        front = head * ramp(n[..., 2], 0.1, 0.5)
        lines = np.zeros(height.shape)
        for level in (0.038, 0.049, 0.060):
            lines += np.exp(-(((face[..., 1] - level - 0.0016 * np.sin(face[..., 0] * 120 + level * 900)) / 0.0011) ** 2)) * (1 - ramp(abs(face[..., 0]), 0.025, 0.045))
        for side in (-1, 1):
            x, y = side * face[..., 0] - 0.052, face[..., 1]
            for slope in (0.45, 0.0, -0.45):
                lines += 0.8 * np.exp(-(((y - slope * x) / 0.0009) ** 2)) * ramp(x, 0, 0.006) * (1 - ramp(x, 0.012, 0.022))
            a, b = np.array([0.020, -0.036]), np.array([0.033, -0.074])
            flat = np.stack([side * face[..., 0], face[..., 1]], 2)
            share = np.clip(((flat - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            lines += 0.6 * np.exp(-((np.linalg.norm(flat - a - share[..., None] * (b - a), axis=2) / 0.0018) ** 2))
            lines += 0.7 * np.exp(-(((face[..., 1] + 0.013 - 6 * (side * face[..., 0] - 0.033) ** 2) / 0.0013) ** 2)) * np.exp(-(((side * face[..., 0] - 0.033) / 0.013) ** 2))
        lines = lines.clip(0, 1) * front * (1 - lips)
        color = blend(color, color * [0.88, 0.78, 0.76], 0.36 * lines)
        height -= 0.0003 * k * lines
        beard = near(face, [0, -0.088, 0.06], [0.050, 0.030, 0.07]) + 0.8 * near(face, [0, -0.052, 0.09], [0.024, 0.007, 0.05])
        beard = (beard * 1.5).clip(0, 1) * front * (1 - lips)
        grain = ramp(strands(p * 900 / k), -0.1, 0.5)
        color = blend(color, color * [0.80, 0.80, 0.82], beard * (0.35 + 0.45 * grain))

    # Short hair at the sides and the back, and a soft hairline that fades into the skin.
    line = scalp(p, body, style)
    ragged = line + 0.0030 * strands(p * [420, 60, 420] / k) + 0.0015 * strands(p * [900, 200, 900] / k)
    around = np.degrees(np.arctan2(abs(p[..., 0]), p[..., 2] - body.head_middle))
    wide = np.interp(around, ANGLES, np.subtract(style["edge"], style["crop"]))
    # The paint is full at the edge of the long hair, so the hair grows out of it without a border.
    fade = (ragged / wide).clip(0, 1) ** 1.2 * head
    crop = strands(p * [420, 210, 420] / k)
    crop_color = OPEN * hair * 0.80
    color = blend(color, crop_color, fade * (0.88 + 0.12 * crop))
    height += 0.0003 * k * fade * crop

    place = np.where(canvas.filled[..., None], p, 0)
    color = canvas.spread(np.where(canvas.filled[..., None], color, 0.9))
    eyes(color, person["iris"])
    save(folder / "skin", color[::-1], jpeg=90)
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


def eye_place(body, face):
    """Both eyes use one picture of the front of an eye. The white behind the lids takes the color of the rim."""
    points = body.points[face]
    way = unit(points - body.at("eye.L" if points[:, 0].mean() > 0 else "eye.R"))
    flat = way[:, :2] / np.maximum(np.linalg.norm(way[:, :2], axis=1, keepdims=True), 1e-9)
    size = np.where(way[:, 2] > 0, np.linalg.norm(way[:, :2], axis=1) / np.sin(np.radians(EYE_REACH)), 1).clip(0, 1)
    return np.array(EYE[:2]) + flat * size[:, None] * EYE[2]


IRIS = {"brown": ([0.34, 0.23, 0.14], [0.62, 0.45, 0.27]), "green": ([0.25, 0.28, 0.17], [0.50, 0.53, 0.33]), "gray": ([0.30, 0.34, 0.37], [0.55, 0.60, 0.63])}


def eyes(picture, tone):
    """A round iris with a dark ring, a pupil and small reflections of two lamps. The first row is at the bottom."""
    size = len(picture)
    y, x = np.mgrid[:size, :size]
    flat = np.stack([(x + 0.5) / size - EYE[0], (y + 0.5) / size - EYE[1]], 2) / EYE[2]
    reach = np.linalg.norm(flat, axis=2)
    chosen = reach < 1.12
    flat = flat[chosen] * np.sin(np.radians(EYE_REACH)) * np.minimum(1, 1 / np.maximum(reach[chosen], 1e-9))[:, None]
    way = np.concatenate([flat, np.sqrt(1 - (flat**2).sum(1, keepdims=True))], 1)
    angle = np.degrees(np.arccos(way[:, 2].clip(-1, 1)))
    color = np.full(way.shape, 1.0) * [0.965, 0.96, 0.955]
    color = blend(color, color * [0.95, 0.86, 0.84], ramp(angle, 42, 62))
    ray = 0.5 + 0.5 * np.sin(np.arctan2(way[:, 1], way[:, 0]) * 22)
    dark, light = IRIS[tone]
    iris = blend(np.full(way.shape, 1.0) * dark, light, ramp(angle, 29, 14) * (0.7 + 0.3 * ray))
    # The lower half of an iris is lighter, because the light comes from above.
    iris = iris * (1.08 - 0.45 * way[:, 1:2])
    iris = blend(iris, [0.13, 0.09, 0.065], ramp(angle, 26, 31))
    color = blend(color, iris, 1 - ramp(angle, 31.0, 33.5))
    color = blend(color, [0.02, 0.018, 0.018], 1 - ramp(angle, 12.5, 14.5))
    # The upper lid has a soft shadow on the eye.
    color = color * (1 - 0.22 * ramp(way[:, 1], 0.12, 0.42))[:, None]
    for lamp, wide, share in (([-0.20, 0.22, 1.0], 7.5, 1.0), ([0.20, -0.20, 1.0], 4.5, 0.45)):
        away = np.degrees(np.arccos((way @ unit(np.array(lamp))).clip(-1, 1)))
        color = blend(color, [1, 1, 1], share * (1 - ramp(away, 0.75 * wide, wide)))
    picture[chosen] = color


def scalp(p, body, style):
    """The height above the edge of the short hair, in units of the adult head."""
    k, eye = body.scale, body.at("eye.L")
    x = p - [0, eye[1], body.head_middle]
    around = np.degrees(np.arctan2(abs(x[..., 0]), x[..., 2]))
    return x[..., 1] / k - np.interp(around, ANGLES, style["crop"])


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
    spoke = spoke + 0.9 * bend[..., 2] + 0.35 * np.sign(q[..., 0])
    fold += 0.0014 * trunk * ridge(np.stack([spoke * 2.6 + 0.8 * bend[..., 0], reach * 4, 9 * q[..., 2] + 3 * q[..., 0]], 2)) * ramp(reach, 0.03, 0.08) * (1 - ramp(reach, 0.08, 0.18)) * (0.4 + 0.6 * ramp(q[..., 2], -0.03, 0.04))
    low = 1 - ramp(q[..., 1], hip + 0.08, hip + 0.26)
    fold += 0.0040 * trunk * low * ridge((q + 0.035 * bend) * [5, 21, 5] + np.stack([0 * q[..., 0], 5 * x[..., 0], 0 * q[..., 0]], 2))
    fold += 0.0016 * trunk * ridge((q + 0.05 * bend) * [13, 5, 13] + 5)
    fold += 0.0030 * arm * ridge(np.stack([along * 24 + 3.2 * q[..., 2] * 8 + 1.2 * bend[..., 1], q[..., 2] * 7, q[..., 0] * 3], 2))
    # The trousers fold at the hip, behind the knee and above the shoe.
    bent = np.exp(-(((q[..., 1] - knee[1]) / 0.075) ** 2))
    stack = 1 - ramp(q[..., 1], ankle + 0.03, ankle + 0.16)
    top = ramp(q[..., 1], hip - 0.17, hip - 0.04)
    # The corrective shapes add the folds of a bent knee. The rest pose has only a soft trace.
    fold += 0.0018 * legs * bent * ridge((q + 0.03 * bend) * [8, 27, 8] + np.stack([0 * x[..., 0], 9 * q[..., 2], 0 * x[..., 0]], 2))
    fold += 0.0058 * legs * stack * ridge((q + 0.025 * bend) * [9, 25, 9] + 3)
    fold += 0.0022 * legs * top * ridge(np.stack([(x[..., 0] * 0.7 + (q[..., 1] - hip) * 1.0) * 19 + bend[..., 0], x[..., 2] * 6, 0 * x[..., 0]], 2))
    fold += 0.0026 * legs * ridge((q + 0.05 * bend) * [11, 4, 11] + 9)
    height, shade = fold * k, np.ones(fold.shape)
    shade -= 0.12 * ramp(-fold, 0.0, 0.0045)
    for name, points in hems.items():
        chosen = canvas.filled.copy()
        if name == "Trousers":
            # The shirt and the trousers share the picture at the waist. The seam of the shirt is the waistband of the trousers.
            points = points[points[:, 1] / k < knee[1]]
        for sparse in (True, False):
            # Most of the cloth is far from a hem, so measure it to every tenth point first.
            away = nearest(p[chosen], points[::10] if sparse else points) / k
            if sparse:
                chosen[chosen] = away < 0.035
        seam = np.exp(-(((away - 0.017) / 0.0022) ** 2))
        soft_collar = 1 - 0.65 * ramp(q[..., 1][chosen], at["upperarm01.L"][1], at["upperarm01.L"][1] + 0.05)
        height[chosen] += k * (0.0010 * (1 - ramp(away, 0.014, 0.017)) - 0.0008 * seam * soft_collar)
        shade[chosen] -= 0.13 * seam * soft_collar
    shade += 0.020 * soft(q * 330)
    color = np.repeat((shade * 0.97)[..., None], 3, 2)
    save(folder / "cloth", canvas.spread(np.where(canvas.filled[..., None], color, 0.95))[::-1], jpeg=85)
    save(folder / "cloth_bumps", canvas.bumps(height, np.where(canvas.filled[..., None], p, 0))[::-1], jpeg=92)


# Hair

class Hair:
    """A smooth cap with large tapered locks on it. The hairline is painted on the skin, so it has no hard border."""
    COLUMNS, ROWS, SIZE, CELLS = 72, 18, 512, 5

    def __init__(self, body, style):
        self.body, self.k, self.name, self.style = body, body.scale, style, STYLES[style]
        self.center = np.array([0, body.at("eye.L")[1] + 0.035 * self.k, body.head_middle])
        head = np.array([m in ("head", "neck03", "neck02") for m in body.main]) & ~body.source.is_eye
        tri = body.tri[head[body.tri].all(1)]
        self.corners = body.points[tri] - self.center
        self.grid = self.survey()
        self.random = np.random.default_rng(5)
        self.points, self.faces, self.uvs, self.count, self.known, self.line = [], [], [], 0, {}, None

    def survey(self):
        """The distance from the center to the outside of the head for a grid of directions, without the ears."""
        around, up = np.radians(np.arange(-180, 181, 2.0)), np.radians(np.arange(-90, 91, 2.0))
        a, u = np.meshgrid(around, up, indexing="ij")
        ways = self.ways(a, u).reshape(-1, 3)
        p, ab, ac = self.corners[:, 0], self.corners[:, 1] - self.corners[:, 0], self.corners[:, 2] - self.corners[:, 0]
        out = np.zeros(len(ways))
        for start in range(0, len(ways), 256):
            d = ways[start:start + 256, None]
            h = np.cross(d, ac[None])
            det = (h * ab).sum(2)
            det = np.where(abs(det) < 1e-12, np.inf, det)
            v = -(h * p).sum(2) / det
            q = np.cross(-p, ab)
            w = (d * q[None]).sum(2) / det
            hit = (v >= -1e-6) & (w >= -1e-6) & (v + w <= 1 + 1e-6)
            out[start:start + 256] = np.where(hit, (ac * q).sum(1)[None] / det, 0).max(1)
        out = out.reshape(a.shape)
        # An ear is a narrow bump on the side of the head. Cut each bump that is narrower than 40 degrees.
        shifts = range(-10, 11)
        low = np.min([np.roll(out[:-1], s, 0) for s in shifts], 0)
        flat = np.max([np.roll(low, s, 0) for s in shifts], 0)
        flat = np.concatenate([flat, flat[:1]])
        side = ramp(abs(np.degrees(around)), 60, 75) * (1 - ramp(abs(np.degrees(around)), 125, 140))
        return out + side[:, None] * (np.minimum(flat, out) - out)

    def radius(self, ways):
        grid = self.grid
        a = (np.degrees(np.arctan2(ways[:, 0], ways[:, 2])) + 180) / 2
        u = (np.degrees(np.arcsin(ways[:, 1].clip(-1, 1))) + 90) / 2
        i, j = np.minimum(a.astype(int), len(grid) - 2), np.minimum(u.astype(int), grid.shape[1] - 2)
        a, u = a - i, u - j
        return ((1 - a) * ((1 - u) * grid[i, j] + u * grid[i, j + 1]) + a * ((1 - u) * grid[i + 1, j] + u * grid[i + 1, j + 1]))

    @staticmethod
    def ways(around, up):
        return np.stack([np.sin(around) * np.cos(up), np.sin(up), np.cos(around) * np.cos(up)], -1)

    def edge(self, around):
        """The elevation of the hairline for each direction around the head."""
        a = np.degrees(np.abs((around + np.pi) % (2 * np.pi) - np.pi))
        line = np.interp(a, ANGLES, self.style["edge"]) * self.k
        steps = np.radians(np.linspace(75, -35, 45))
        grid = np.stack([np.repeat(around, len(steps)), np.tile(steps, len(around))], 1)
        height = (self.radius(self.ways(grid[:, 0], grid[:, 1])) * np.sin(grid[:, 1])).reshape(len(around), -1)
        height += self.center[1] - self.body.at("eye.L")[1]
        return np.array([np.interp(l, h[::-1], steps[::-1]) for l, h in zip(line, height)])

    def add(self, grid, uv, wrap=False):
        """Add a grid of points. The rows go along the hair."""
        n, m = grid.shape[:2]
        self.points.append(grid.reshape(-1, 3))
        for i in range(n - 1):
            for j in range(m - 1):
                quad = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                # A closed surface ends where it starts, so that the shading has no seam.
                self.faces.append([self.count + a * m + (b % (m - 1) if wrap else b) for a, b in quad])
                self.uvs.append(np.array([uv[a, b] for a, b in quad]))
        self.count += n * m

    def lift(self, way, share):
        """The thickness of the cap. `share` goes from 0 at the top to 1 at the hairline."""
        front = ramp(way[..., 2], 0.1, 0.7) * ramp(way[..., 1], 0.2, 0.6)
        full = self.style["cap"] * (1 + {"tousled": 0.7, "child": 0.25}.get(self.name, 0.1) * front - 0.35 * ramp(-way[..., 2], 0.2, 0.9))
        # Thin at the edge, but always outside the skin.
        return 0.0014 + full * (1 - share.clip(0, 1) ** (1.6 if self.name == "bun" else 3))

    def cap(self):
        around = np.linspace(0, 2 * np.pi, self.COLUMNS + 1)
        edge = self.edge(around)
        a, t = np.meshgrid(around, np.linspace(0.0005, 1, self.ROWS + 1) ** 0.9)
        way = self.ways(a, np.pi / 2 + t * (edge - np.pi / 2))
        lift = self.lift(way, t)
        lift[-1] = -0.002
        base = self.radius(way.reshape(-1, 3)).reshape(a.shape)
        fold = abs((np.arange(self.COLUMNS + 1) / 6) % 2 - 1)
        uv = np.stack(np.broadcast_arrays((self.CELLS - 1 + 0.1 + 0.8 * fold) / self.CELLS, 1 - t), -1)
        self.add(self.center + way * (base + lift * self.k)[..., None], uv, wrap=True)

    def lock(self, path, out, wide, high, bend):
        """One lock along a path: a flat dome which gets narrow at its ends. `bend` is the radius of the surface below it."""
        across = np.linspace(-1, 1, 6)
        side = unit(np.cross(np.gradient(path, axis=0), out))
        x = across[None, :, None] * wide[:, None, None]
        rise = high[:, None] * np.sqrt(1 - across**2 * 0.98) - 0.0035 * self.k * across**6
        grid = path[:, None] + side[:, None] * x + out[:, None] * (rise - x[..., 0] ** 2 / (2 * bend))[..., None]
        cell = self.random.integers(self.CELLS - 1)
        u = (cell + 0.5 + 0.47 * across) / self.CELLS
        v = np.linspace(0.98, 0.02, len(path))
        self.add(grid[:, ::-1], np.stack(np.meshgrid(u[::-1], v), -1))

    def on_head(self, way, lift):
        return self.center + way * (self.radius(way) + lift * self.k)[:, None]

    def edge_from(self, crown, turns):
        """For each direction away from the crown, the angle to the hairline."""
        around = np.linspace(-np.pi, np.pi, 181)
        edge = self.edge(around)
        steps = np.radians(np.arange(4, 170, 1.5))
        way = self.away(crown, turns[:, None], steps[None])
        inside = np.arcsin(way[..., 1].clip(-1, 1)) > np.interp(np.arctan2(way[..., 0], way[..., 2]), around, edge)
        return np.array([steps[len(row) - 1 if row.all() else row.argmin()] for row in inside])

    @staticmethod
    def away(crown, turn, angle):
        right = unit(np.cross([0, 1, 0], crown))
        up = np.cross(crown, right)
        turn, angle = np.broadcast_arrays(turn, angle)
        side = np.cos(turn)[..., None] * right + np.sin(turn)[..., None] * up
        return np.cos(angle)[..., None] * crown + np.sin(angle)[..., None] * side

    def grow(self, crown, count, start, end, sweep, above, taper, high=1.0, tuck=8):
        """A ring of locks from the crown toward the hairline. Their ends go into the head, so no gap shows behind them. `start` and `end` are shares of that way."""
        draw, s = self.random.uniform, np.linspace(0, 1, 10)
        for i in range(count):
            turn = 2 * np.pi * (i + draw(-0.25, 0.25)) / count
            stop, twist = end + draw(-0.05, 0.03), sweep * (1 + draw(-0.2, 0.2))
            for _ in range(4):
                along = start + (stop - start) * s
                turns = turn + twist * (along - stop)
                way = self.away(crown, turns, along * np.interp(turns, *self.reach(crown), period=2 * np.pi))
                # The hairline has a notch at the ear. A lock that crosses it ends there.
                over = self.share(way) > 1.01
                if not over.any():
                    break
                stop = max(along[over.argmax()] - 0.03, start + 0.1)
            angle = np.arccos((way @ crown).clip(-1, 1))
            wide = 1.15 * np.pi / count * np.sin(angle) * 0.1 * self.k * np.sqrt((s / 0.12).clip(0, 1)) * (1 - s**taper) ** 0.7
            tall = self.style["lock"] * high * draw(0.75, 1.15) * self.k * np.sin(np.pi * (0.12 + 0.80 * s)) ** 0.8
            self.lock(self.on_head(way, self.lift(way, self.share(way)) + above * np.sin(np.pi * s) - 0.001 - 0.0045 * s**tuck), way,
                      wide.clip(0.0004), tall, 0.1 * self.k)

    def share(self, way):
        """How far each direction is from the top of the head to the hairline."""
        around = np.linspace(-np.pi, np.pi, 91)
        if self.line is None:
            self.line = self.edge(around)
        edge = np.interp(np.arctan2(way[..., 0], way[..., 2]), around, self.line)
        return (np.pi / 2 - np.arcsin(way[..., 1].clip(-1, 1))) / (np.pi / 2 - edge)

    def reach(self, crown):
        key = tuple(crown)
        if key not in self.known:
            turns = np.linspace(-np.pi, np.pi, 120, endpoint=False)
            self.known[key] = turns, self.edge_from(crown, turns)
        return self.known[key]

    def sweep_across(self, start, end, wide, drop, high=1.0, above=0.0025):
        """A single lock over the head between two directions, given as degrees around and above."""
        a, b = (self.ways(*np.radians(d)) for d in (start, end))
        s = np.linspace(0, 1, 14)
        full = np.arccos((a @ b).clip(-1, 1))
        way = (np.sin((1 - s) * full)[:, None] * a + np.sin(s * full)[:, None] * b) / np.sin(full)
        way = unit(way + np.sin(np.pi * s)[:, None] * np.array([0, drop, 0]))
        taper = np.sqrt((s / 0.15).clip(0, 1)) * (1 - s**4) ** 0.6
        lift = self.lift(way, self.share(way)) + above * np.sin(np.pi * s) - 0.001
        self.lock(self.on_head(way, lift), way, (wide * self.k * taper).clip(0.0004), self.style["lock"] * high * self.k * np.sin(np.pi * (0.1 + 0.85 * s)), 0.1 * self.k)

    def mesh(self):
        self.cap()
        top = unit(np.array([0.10, 0.80, -0.60]))
        if self.name == "tousled":
            self.grow(top, 26, 0.50, 1.0, 0.5, 0.001, 3, 0.7)
            self.grow(top, 19, 0.24, 0.82, 0.9, 0.003, 3)
            self.crown(0.006, 0.017)
        elif self.name == "child":
            self.grow(top, 24, 0.40, 1.0, 0.35, 0.001, 4, 0.8)
            self.grow(top, 15, 0.12, 0.70, 0.7, 0.002, 4)
            self.crown(0.004, 0.015)
        elif self.name == "grey":
            self.grow(top, 30, 0.42, 0.99, 0.35, 0.0005, 5, 0.8)
            self.grow(top, 17, 0.12, 0.68, 0.6, 0.001, 5)
            self.crown(0.002, 0.014)
        else:
            self.bun()
        used = np.unique(np.concatenate(self.faces))
        renumber = {v: i for i, v in enumerate(used)}
        return np.concatenate(self.points)[used], [[renumber[v] for v in f] for f in self.faces], self.uvs

    def crown(self, above, wide):
        """Locks that lie over the crown to the front, so the rings below do not meet in a star."""
        for i, (start, end) in enumerate((((-140, 46), (-34, 64)), ((146, 44), (38, 62)), ((-158, 43), (-16, 66)), ((162, 42), (18, 65)),
                                          ((-176, 42), (-4, 64)), ((172, 48), (8, 58)), ((-150, 50), (-14, 58)))):
            self.sweep_across(start, end, wide * (1 + 0.15 * (i % 3)), 0.0, 1.0, above * (0.6 + 0.12 * i))

    def bun(self):
        """Hair that lies back from a soft hairline to a low bun."""
        way = unit(np.array([0.0, 0.02, -1.0]))
        self.grow(way, 32, 0.10, 1.04, 0.0, 0.0010, 30, 1.0, 40)
        self.grow(way, 23, 0.10, 1.02, 0.06, 0.0020, 5, 1.0, 40)
        middle = self.center + way * (self.radius(way[None])[0] + 0.026 * self.k)
        side = unit(np.cross([0, 1, 0], way))
        up, size = np.cross(way, side), np.array([0.040, 0.037, 0.028]) * self.k
        turn, rise = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(-np.pi / 2 + 0.01, np.pi / 2 - 0.01, 13))

        def ball(lon, lat, grow=1.0):
            local = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1) * size * grow
            return middle + local[..., :1] * side + local[..., 1:2] * up + local[..., 2:] * way
        uv = np.stack([(self.CELLS - 0.9 + 0.8 * abs(turn / np.pi - 1)) / self.CELLS, 0.5 + rise / 3.4], -1)
        self.add(ball(turn, rise), uv, wrap=True)
        s = np.linspace(0, 1, 16)
        for i in range(7):
            # The locks wind around the bun and end in its middle.
            path = ball(2 * np.pi * i / 7 + 2.6 * s, -0.5 + 1.95 * s, 0.98)
            self.lock(path, unit(path - middle), 0.0150 * self.k * np.sin(np.pi * (0.1 + 0.86 * s)) ** 0.7,
                      0.0055 * self.k * np.sin(np.pi * (0.08 + 0.86 * s)), 0.035 * self.k)

    def paint(self, folder):
        """Strands along the locks. The first cells are for locks, which are darker at their sides. The last cell is for the cap."""
        size, cells = self.SIZE, self.CELLS
        u, v = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
        noise = Noise(21)

        def strands(wide, long):
            return noise(np.stack([u * wide, v * long + 0.4 * np.sin(u * 40), 0 * u + wide], 2))
        fine = 0.6 * strands(90, 2.5) + 0.4 * strands(200, 4)
        cell = np.minimum((u * cells).astype(int), cells - 1)
        x = (u * cells - cell) * 2 - 1
        locks = cell < cells - 1
        tone = np.array([1.0, 0.94, 0.97, 0.90, 0.87])[cell]
        shade = tone * (1 - 0.26 * locks * ramp(abs(x), 0.45, 1.0)) * (1 + 0.075 * fine) * (0.93 + 0.07 * np.sin(np.pi * v))
        color = shade[..., None] * np.array([1.0, 0.985, 0.97])
        height = 0.0004 * fine
        slope = np.gradient(height, axis=1) / (0.12 / size)
        normal = unit(np.stack([-slope, 0 * slope, 1 + 0 * slope], 2))
        save(folder / "hair", color[::-1], jpeg=86)
        save(folder / "hair_bumps", (normal * 0.5 + 0.5)[::-1], jpeg=88)
