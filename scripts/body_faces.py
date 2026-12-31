"""The faces of the people: the shape of each head, the expressions and the painted details.

build-bodies.py calls this file. The shapes come from the CC0 detail targets of MakeHuman and from the CC0 Face Units targets.
The units of a recipe are weights of those targets. A name without a side moves both halves of the face.
"""
import numpy as np

from body_textures import EYE, EYE_REACH, OPEN, Noise, blend, near, ramp, tint_ratio, unit

# `mix` is the MakeHuman mix of the head, `shape` are detail targets and `units` make the calm neutral face.
# `lips`, `full`, `warm`, `iris`, `brow` and `lash` are for the picture: `full` is the height of the upper and the lower lip. A brow has the height of its start, its arch and its end above the eye,
# and its half thickness, in meters of an adult head.
FACES = {
    "adult": {
        "mix": {"age": 0.84, "sex": {"male": 1, "female": 0}, "race": {"caucasian": 1}},
        "units": {"mouthSmile": 0.75},
        "shape": {"head/head-rectangular": 0.6, "chin/chin-width-incr": 0.5, "chin/chin-bones-incr": 0.4, "nose/nose-hump-incr": 0.5,
                  "eyes/eye-scale-incr": 0.80, "eyes/eye-corner2-up": 1.0, "eyes/eye-bag-decr": 0.9, "eyes/eye-eyefold-angle-up": 1.0,
                  "eyes/eye-height2-incr": 0.30, "eyes/eye-height3-incr": 0.35, "ears/ear-scale-incr": 0.35, "mouth/mouth-angles-up": 1.0,
                  "cheek/cheek-bones-incr": 0.4},
        "lips": [0.95, 0.77, 0.76], "full": (0.0044, 0.0080), "warm": 0.85, "iris": [0.42, 0.50, 0.56], "brow": (0.0205, 0.0056, 0.0250, 0.0044), "lash": 0.0007},
    "helper": {
        "mix": {"age": 0.667, "sex": {"male": 0, "female": 1}, "race": {"caucasian": 1}},
        "units": {"mouthSmile": 0.60, "cheekSquint": 0.10},
        "shape": {"head/head-oval": 0.8, "chin/chin-width-decr": 0.6, "chin/chin-triangle": 0.35, "chin/chin-height-decr": 0.3,
                  "cheek/cheek-bones-incr": 0.35, "nose/nose-width3-decr": 0.5, "nose/nose-point-up": 0.4, "nose/nose-scale-vert-decr": 0.3,
                  "nose/nose-point-width-decr": 0.4, "mouth/mouth-scale-horiz-decr": 0.15, "mouth/mouth-upperlip-volume-incr": 0.4,
                  "mouth/mouth-lowerlip-volume-incr": 0.4, "mouth/mouth-cupidsbow-incr": 0.5, "mouth/mouth-angles-up": 0.6,
                  "eyebrows/eyebrows-trans-backward": 0.5, "eyes/eye-scale-incr": 1.0, "eyes/eye-corner2-up": 0.5, "eyes/eye-bag-decr": 0.8},
        "lips": [0.96, 0.68, 0.70], "full": (0.0062, 0.0086), "warm": 1.0, "iris": [0.46, 0.45, 0.30], "brow": (0.0240, 0.0055, 0.0262, 0.0027), "lash": 0.0021},
    "second": {
        "mix": {"age": 0.62, "sex": {"male": 1, "female": 0}, "race": {"caucasian": 1}},
        "units": {"mouthSmile": 0.55, "cheekSquint": 0.10},
        "shape": {"head/head-square": 0.5, "chin/chin-prominent-incr": 0.5, "chin/chin-width-incr": 0.4, "chin/chin-jaw-drop-incr": 0.3,
                  "nose/nose-scale-vert-incr": 0.4, "nose/nose-width2-decr": 0.4, "nose/nose-greek-incr": 0.4, "mouth/mouth-scale-horiz-incr": 0.4,
                  "mouth/mouth-angles-up": 0.6, "mouth/mouth-upperlip-volume-decr": 0.2, "eyes/eye-scale-incr": 0.8,
                  "eyes/eye-corner2-up": 0.4, "eyes/eye-bag-decr": 0.8},
        "lips": [0.96, 0.76, 0.75], "full": (0.0048, 0.0072), "warm": 0.8, "iris": [0.50, 0.33, 0.19], "brow": (0.0205, 0.0045, 0.0232, 0.0043), "lash": 0.0010},
    "child": {
        "mix": {},
        "units": {"mouthSmile": 0.70},
        "shape": {"head/head-round": 0.4, "eyes/eye-scale-incr": 0.8, "eyes/eye-bag-decr": 0.6, "eyes/eye-corner2-up": 0.7,
                  "mouth/mouth-angles-up": 1.0},
        "lips": [0.96, 0.72, 0.73], "full": (0.0060, 0.0092), "warm": 1.0, "iris": [0.46, 0.33, 0.21], "brow": (0.0205, 0.0050, 0.0238, 0.0027), "lash": 0.0010},
    "infant": {
        "mix": {},
        "units": {"mouthSmile": 0.40},
        "shape": {"head/head-round": 0.4, "eyes/eye-bag-decr": 0.6, "mouth/mouth-angles-up": 0.6},
        "lips": [0.97, 0.74, 0.75], "full": (0.0060, 0.0088), "warm": 1.0, "iris": [0.42, 0.48, 0.54], "brow": (0.0205, 0.0040, 0.0230, 0.0018), "lash": 0.0007},
}
# The shapes that the app mixes into a face. A patient lies with closed eyes, so such a face needs only the relaxed shape.
# Each one is small: it must look like a person who works with care, not like fear or pain.
EXPRESSIONS = {
    "Attention": {"browInnerUp": 0.45, "browOuterUp": 0.45, "eyeWide": 0.20, "mouthSmile": -0.25},
    "Effort": {"browDown": 0.40, "eyeSquint": 0.35, "cheekSquint": 0.25, "mouthPress": 0.55, "mouthSmile": -0.25},
    "Speech": {"jawOpen": 0.32, "mouthFunnel": 0.25, "mouthLowerDown": 0.20, "mouthUpperUp": 0.15, "browOuterUp": 0.15},
    "RescueBreath": {"jawOpen": 0.40, "mouthFunnel": 0.85, "mouthPucker": 0.40, "mouthSmile": -0.30},
}
RELAXED = {"mouthSmile": -0.35}
PATIENTS = ("adult", "child", "infant")


def expressions(name):
    return {"Relaxed": RELAXED} if name in PATIENTS else EXPRESSIONS


def units(data, count, weights):
    """The sum of weighted Face Units targets, in meters, for all points of the source mesh."""
    out, folder = np.zeros((count, 3)), data / "faceunits01/targets/faceunits"
    for name, weight in weights.items():
        files = [folder / f"{name}{side}.target" for side in ("", "Left", "Right")]
        for file in (f for f in files if f.exists()):
            for line in file.read_text().splitlines():
                p = line.split()
                if len(p) == 4 and p[0][0] != "#":
                    out[int(p[0])] += 0.1 * weight * np.array(p[1:], float)
    return out


# Shape

def bounded(delta, limit):
    """Shorten the long changes to the limit. There is no edge where the limit starts, so the surface stays smooth."""
    size = np.linalg.norm(delta, axis=1)
    return delta * (limit / (limit**4 + size**4) ** 0.25)[:, None]


def reshape(body, normal, plain, other, patient):
    """Take the head of another mix. `plain` is that mix without the details of the person.
    The middle of the mouth stays in its place, because the lips of the helper and of the patient meet there. The mouth, nose, chin
    and forehead of a patient stay within 2 mm of the shared figure, because hands and rescue breaths touch them."""
    s, k = body.source, body.face
    head = np.array([m in ("head", "neck03", "neck02") or m.startswith("eye") for m in body.main]) | s.is_eye
    middle = (body.at("eye.L") + body.at("eye.R")) / 2
    size = np.ptp(body.points[head, 1]) / np.ptp(plain.points[head, 1])
    lips = head & (np.linalg.norm(body.points - middle - np.array([0, -0.0685, 0.0255]) * k, axis=1) < 0.007 * k)
    amount = (ramp(body.points[:, 1], body.at("head")[1] - 0.06 * k, body.at("head")[1] + 0.01 * k) * head)[:, None]
    shift = body.points[lips].mean(0) - size * (plain if patient else other).points[lips].mean(0)
    base, detail = size * plain.points + shift - body.points, size * (other.points - plain.points)
    # A hand or a mouth touches these places.
    offset = body.points - middle
    front = head & (offset[:, 2] > 0)
    away = np.minimum(np.linalg.norm((offset - np.array([0, -0.068, 0.02]) * k) / [1.0, 1.3, 1.6], axis=1),
                      np.linalg.norm((offset - np.array([0, 0.078, 0.03]) * k) / [1.4, 1.5, 1.6], axis=1))
    if patient:
        free = 0.03 * np.maximum(ramp(away, 0.040 * k, 0.064 * k), ramp(-offset[:, 2], 0, 0.03 * k))
        # The surface stays, but the corners of the mouth can slide along it. They bend down in the shared figure.
        lips = np.linalg.norm((offset - np.array([0, -0.072, 0.03]) * k) / [1.6, 0.7, 2.0], axis=1)
        slide = 0.0016 + 0.0050 * (1 - ramp(lips, 0.018 * k, 0.030 * k))
        out = ((base + detail) * normal).sum(1, keepdims=True) * normal
        delta = bounded(out, 0.0016 + free) + bounded(base + detail - out, slide + free)
    else:
        delta = base + detail
    delta = delta * amount
    body.moved = abs((delta * normal).sum(1)[front & (away < 0.03 * k)]).max()
    body.eyes = {f"eye.{side}": size * other.at(f"eye.{side}") + shift for side in "LR"}
    body.blink = size * other.source.blink * head[:, None]
    body.expressions = {name: (bounded(size * d, 0.0007 + free) if patient else size * d) * amount for name, d in other.source.expressions.items()}
    x = body.points + delta
    # Soften the deep folds above and below the eyes. In a small picture they look like tired eyes.
    fold = sum(near(offset / k, [side * 0.031, y, 0.01], [0.022, 0.008, 0.03]) for side in (-1, 1) for y in (0.014, -0.019)) * front
    # The slide of the corners of the mouth pushes the points together there.
    fold += patient * sum(near(offset / k, [side * 0.025, -0.068, 0.014], [0.006, 0.006, 0.012]) for side in (-1, 1))
    for _ in range(6):
        x += 0.6 * fold.clip(0, 1)[:, None] * ~s.is_eye[:, None] * (body.smooth(x) - x)
    body.points = x


# Picture

def enlarge(place):
    """Give the front of the face more of the picture. The skin below the hair gets less. `place` is from 0 to 1 in the head island."""
    out = np.empty_like(place)
    grid = np.linspace(0, 1, 401)
    for axis, (low, high, gain) in enumerate(((0.44, 0.80, 2.4), (0.36, 0.64, 2.8))):
        density = 1 + gain * ramp(grid, low - 0.10, low) * (1 - ramp(grid, high, high + 0.10))
        total = np.r_[0, np.cumsum(density[1:] + density[:-1])]
        out[:, axis] = np.interp(place[:, axis], grid, total / total[-1])
    return out


def rims(body, layout):
    """The points where the skin of the face turns into the eye sockets (1 and -1) and into the mouth ("lips"), and the line between the lips (0)."""
    outer, inner = set(), set()
    for f, face in enumerate(body.source.faces):
        if layout.kind[f] == "head":
            outer.update(face)
        elif layout.kind[f] == "inside":
            inner.update(face)
    edge = body.points[sorted(outer & inner)]
    high = edge[:, 1] > body.at("eye.L")[1] - 0.03 * body.face
    steps, out = np.linspace(0, 1, 12)[:, None], {}

    def loop(points, center, flat=1):
        way = points - center
        points = points[np.argsort(np.arctan2(way[:, 1] * flat, way[:, 0]))]
        return np.concatenate([a + steps * (b - a) for a, b in zip(points, np.roll(points, -1, 0))])
    for side, name in ((1, "eye.L"), (-1, "eye.R")):
        out[side] = loop(edge[high & (np.sign(edge[:, 0]) == side)], body.at(name))
    # The lips touch, so the middle of both rims is one line across the mouth.
    mouth = edge[~high]
    out["lips"] = loop(mouth, mouth.mean(0), 12)
    way = np.linspace(mouth[:, 0].min(), mouth[:, 0].max(), 25)
    line = np.array([mouth[np.argsort(abs(mouth[:, 0] - x))[:4]].mean(0) for x in way])
    line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    line[:, 0] = way
    out[0] = np.concatenate([a + steps * (b - a) for a, b in zip(line, line[1:])])
    return out


def paint(body, layout, person, p, n, head, color, height):
    """Warm places, lips, brows, lashes and soft lines of age. All edges are soft, so no line looks like a cut."""
    k, face = body.face, FACES[person]
    old, hair = person == "adult", tint_ratio(body.look["hair"], body.look["skin"])
    strands, edge = Noise(4), rims(body, layout)
    left, right = body.at("eye.L"), body.at("eye.R")
    flat = (p - (left + right) / 2) / k
    front = head * ramp(n[..., 2], 0.0, 0.5)
    mouth = edge[0] - (left + right) / 2
    corner, middle = mouth[-1] / k, mouth[len(mouth) // 2] / k

    # The eyes lie deep, and the light comes from above. Paint less shadow there, so a face does not look tired.
    for side in (-1, 1):
        for y, share in ((0.012, 0.75), (-0.014, 0.6)):
            color = blend(color, OPEN, share * near(flat, [side * 0.029, y, 0.01], [0.022, 0.009, 0.04]) * head)
        # The fold in front of an ear looks like the edge of a mask.
        color = blend(color, OPEN, 0.8 * near(flat, [side * 0.073, -0.015, -0.030], [0.014, 0.055, 0.026]) * head)

    # Blood is near the surface at the cheeks, the nose, the ears and the chin.
    warm = 0.34 * near(flat, middle + [0, 0.034, 0], [0.017, 0.013, 0.05]) * front
    warm += 0.16 * near(flat, middle + [0, -0.036, 0], [0.020, 0.012, 0.05]) * front
    for side in (-1, 1):
        warm += 0.40 * near(flat, [side * 0.043, -0.036, 0.02], [0.021, 0.017, 0.05]) * front
        warm += 0.45 * near(flat, [side * 0.078, -0.008, -0.07], [0.017, 0.036, 0.03])
        warm += 0.14 * near(flat, [side * 0.031, 0.013, 0.02], [0.020, 0.007, 0.05]) * front
    color = blend(color, color * [1.0, 0.83, 0.82], (face["warm"] * warm * head).clip(0, 1))

    # Lips: the upper one is darker, the lower one has a pale middle, and both fade into the skin.
    across = abs(flat[..., 0]) / corner[0]
    place = np.interp(abs(flat[..., 0]), mouth[len(mouth) // 2:, 0] / k, mouth[len(mouth) // 2:, 1] / k)
    over, bow = flat[..., 1] - place, 1 - 0.16 * np.exp(-((across / 0.13) ** 2))
    above, below = (full * (1 - across.clip(0, 1) ** power) ** 0.9 for full, power in zip(face["full"], (1.7, 2.4)))
    shape = ramp(np.where(over > 0, above * bow - over, below + over), -0.0010, 0.0012) * ramp(1.10 - across, 0, 0.12)
    shape *= head * (flat[..., 2] > 0)
    upper = ramp(over, -0.0008, 0.0012)
    tone = np.array(face["lips"])
    color = blend(color, color * tone, 0.82 * shape)
    color = blend(color, color * [0.95, 0.88, 0.89], shape * upper)
    gloss = near(flat, middle + [0, -0.0055, 0], [0.011, 0.0024, 0.05]) * (1 - upper)
    color = blend(color, np.minimum(color * 1.10, 1), shape * gloss)
    height -= 0.00006 * k * shape * (0.5 + 0.5 * np.sin(p[..., 0] / k * 2600 + 2 * strands(p * 300 / k)))
    # The line between the lips. It fades at the corners and turns up a little.
    close = head & (np.linalg.norm(flat - middle, axis=2) < 0.040)
    line = np.concatenate([edge[0], edge["lips"]] + [edge[0][at] + np.linspace(0, 1, 8)[:, None] * np.array([side * 0.0028, 0.0016, -0.001]) * k for side, at in ((-1, 0), (1, -1))])
    away = np.linalg.norm(p[close][:, None] - line[None], axis=2).min(1) / k
    strength = 1 - 0.55 * ramp(abs(flat[close][:, 0]), 0.6 * corner[0], corner[0] + 0.003)
    color[close] = blend(color[close], color[close] * [0.60, 0.36, 0.36], 0.75 * strength * (1 - ramp(away, 0.0002, 0.0014)))

    # Brows of short strokes on a soft shape, and the line of the lashes along each lid.
    start, arch, end, thick = face["brow"]
    for side, eyeball in ((1, left), (-1, right)):
        t = (side * p[..., 0] / k - 0.0125) / 0.038
        across, inside = side * p[..., 0] / k, t.clip(0, 1)
        rise = (p[..., 1] - eyeball[1]) / k - (start + (end - start) * inside + arch * np.sin(np.pi * inside**1.25))
        half = thick * (0.70 + 0.30 * np.sin(np.pi * (0.25 + 0.6 * inside))) * (1 - 0.75 * inside**2.5)
        stroke = strands(np.stack([(across * 0.75 - rise * 0.9) * 1150, (rise + across * 0.4) * 130, 0 * t + side], 2))
        brow = ramp(half - abs(rise) + 0.0007 * stroke, -0.0010, 0.0016) * ramp(t, -0.08, 0.16) * ramp(1.06 - t, 0, 0.16) * head * (n[..., 2] > 0.1)
        color = blend(color, color * (hair * 0.90), (0.82 + 0.14 * stroke).clip(0, 1) * brow * (0.85 if old else 0.95))
        height += 0.0003 * k * brow * (0.5 + 0.5 * stroke)
        close = head & (np.linalg.norm(p - eyeball, axis=2) < 0.035 * k)
        distance = np.linalg.norm(p[close][:, None] - edge[side][None], axis=2)
        away, nearest = distance.min(1) / k, edge[side][distance.argmin(1)]
        upper = ramp(nearest[:, 1] - eyeball[1], -0.0035 * k, 0.001 * k)
        # The lashes are longer at the outer side of an eye.
        lash = face["lash"] * (0.6 + 0.6 * ramp(side * (nearest[:, 0] - eyeball[0]) / k, -0.006, 0.012))
        color[close] = blend(color[close], color[close] * [0.30, 0.23, 0.21], (1 - ramp(away, 0.0005, 0.0015 + lash * upper)) * (0.20 + 0.75 * upper))

    if old:
        # Wide soft folds show the age without a sad line below the mouth.
        lines = np.zeros(height.shape)
        for level, share in ((0.044, 0.8), (0.056, 1.0)):
            lines += share * np.exp(-(((flat[..., 1] - level - 0.0016 * np.sin(flat[..., 0] * 120 + level * 900)) / 0.0017) ** 2)) * (1 - ramp(abs(flat[..., 0]), 0.018, 0.042))
        a, b = middle[:2] + [0.021, 0.030], corner[:2] + [0.013, 0.010]
        for side in (-1, 1):
            x, y = side * flat[..., 0] - 0.050, flat[..., 1] + 0.001
            for slope in (0.55, 0.05, -0.40):
                lines += 0.8 * np.exp(-(((y - slope * x) / 0.0013) ** 2)) * ramp(x, 0, 0.006) * (1 - ramp(x, 0.010, 0.020))
            half = np.stack([side * flat[..., 0], flat[..., 1]], 2)
            share = np.clip(((half - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            lines += np.exp(-((np.linalg.norm(half - a - share[..., None] * (b - a), axis=2) / 0.0026) ** 2)) * (1 - 0.7 * share)
        lines = lines.clip(0, 1) * front * (1 - shape)
        color = blend(color, color * [0.90, 0.80, 0.78], 0.34 * lines)
        height -= 0.00022 * k * lines
    return color, height


def eyes(picture, person):
    """A round iris with a dark ring, a pupil and the reflection of a window. The first row is at the bottom."""
    size, tone = len(picture), np.array(FACES[person]["iris"])
    y, x = np.mgrid[:size, :size]
    flat = np.stack([(x + 0.5) / size - EYE[0], (y + 0.5) / size - EYE[1]], 2) / EYE[2]
    reach = np.linalg.norm(flat, axis=2)
    chosen = reach < 1.12
    flat = flat[chosen] * np.sin(np.radians(EYE_REACH)) * np.minimum(1, 1 / np.maximum(reach[chosen], 1e-9))[:, None]
    way = np.concatenate([flat, np.sqrt(1 - (flat**2).sum(1, keepdims=True))], 1)
    angle = np.degrees(np.arccos(way[:, 2].clip(-1, 1)))
    color = np.full(way.shape, 1.0) * [0.97, 0.965, 0.96]
    color = blend(color, color * [0.95, 0.86, 0.84], ramp(angle, 44, 62))
    ray = 0.5 + 0.5 * np.sin(np.arctan2(way[:, 1], way[:, 0]) * 22)
    iris = blend(np.full(way.shape, 1.0) * tone * 0.70, np.minimum(tone * 1.35, 1), ramp(angle, 31, 15) * (0.7 + 0.3 * ray))
    # The lower half of an iris is lighter, because the light comes from above.
    iris = iris * (1.05 - 0.75 * way[:, 1:2])
    iris = blend(iris, tone * 0.28, ramp(angle, 28, 34))
    color = blend(color, iris, 1 - ramp(angle, 33.5, 36.5))
    color = blend(color, [0.02, 0.018, 0.018], 1 - ramp(angle, 13.5, 16))
    # The upper lid has a soft shadow on the eye.
    color = color * (1 - 0.20 * ramp(way[:, 1], 0.12, 0.42))[:, None]
    for lamp, wide, share in (([-0.20, 0.13, 1.0], 9.0, 1.0), ([0.22, -0.24, 1.0], 6.0, 0.35)):
        away = np.degrees(np.arccos((way @ unit(np.array(lamp))).clip(-1, 1)))
        color = blend(color, [1, 1, 1], share * (1 - ramp(away, 0.7 * wide, wide)))
    picture[chosen] = color
