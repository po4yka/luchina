"""Two forearms with hands for close views, on the skeleton of the adults. build-bodies.py calls this file."""
import numpy as np

from body_mesh import Part, Surface, joined, open_edges, refine, strip, trim, unit
from body_textures import PLACES, Noise, ramp, save

ROOM = {"hand": (0.004, 0.004, 3.85), "body": (0.762, 0.004, 2.25)}
START, CUFF, COLUMNS = 0.06, 0.74, 44


def place(body, layout):
    """Give the hand and the forearm the whole picture. Both sides use the picture of the right arm."""
    s = body.source
    across = np.concatenate([s.uvs[f] for f in np.nonzero(layout.kind == "body")[0]])[:, 0]
    low, high = across.min(), across.max()
    arms = {side: reach(body, side) > START - 0.03 for side in "LR"}
    bottom = min(np.array(s.uvs[f])[:, 1].min() for f, face in enumerate(s.faces) if layout.kind[f] == "body" and arms["R"][face].all())
    for f, face in enumerate(s.faces):
        kind, x = layout.kind[f], PLACES.get(layout.kind[f])
        left = body.points[face, 0].mean() > 0
        if kind == "hand":
            layout.uvs[f] = (layout.uvs[f] - x[:2]) / x[2] * ROOM[kind][2] + ROOM[kind][:2]
        elif kind == "body" and arms["L" if left else "R"][face].all():
            uv = np.array(s.uvs[f])
            uv[:, 0] = high - uv[:, 0] if left else uv[:, 0] - low
            uv[:, 1] -= bottom
            layout.uvs[f] = uv * ROOM[kind][2] + ROOM[kind][:2]
            if left:
                layout.kind[f] = "foot"
        else:
            layout.kind[f] = "foot"


def reach(body, side):
    """The place of each point from the elbow (0) to the wrist (1) and on into the hand. Other points have -1."""
    mine = np.array([m.startswith(("lowerarm", "wrist", "finger", "metacarpal")) and m.endswith(side) for m in body.main])
    elbow, wrist = body.at(f"lowerarm01.{side}"), body.at(f"wrist.{side}")
    along = (body.points - elbow) @ (wrist - elbow) / ((wrist - elbow) @ (wrist - elbow))
    hand = np.array([m.startswith(("wrist", "finger", "metacarpal")) for m in body.main])
    return np.where(mine, np.where(hand, np.maximum(along, 0.9), along), -1)


def skin(body, layout, side, name):
    """The skin from the elbow to the fingers with a round closed end below the sleeve."""
    s, along = body.source, reach(body, side)
    place = {tuple(f): uv for f, uv in zip(s.faces, layout.uvs)}
    faces = trim([f for f in s.faces if (along[f] > START).all()])
    used = np.unique(np.concatenate(faces))
    renumber = {v: i for i, v in enumerate(used)}
    uvs, faces = [np.asarray(place[tuple(f)]) for f in faces], [[renumber[v] for v in f] for f in faces]
    chain = np.array([n.startswith(("lowerarm", "wrist", "finger", "metacarpal")) and n.endswith(side) for n in s.names])
    weights = s.weights[used] * chain
    weights /= weights.sum(1, keepdims=True)
    part = refine(Part(name, body.points[used], faces, uvs, weights, {}), np.ones(len(faces), bool))
    points, weights, border = part.points, part.weights, open_edges(part.faces)
    ring = np.unique(np.array(border))
    middle, way = points[ring].mean(0), unit(body.at(f"lowerarm01.{side}") - body.at(f"wrist.{side}"))
    size = np.linalg.norm(points[ring] - middle, axis=1).mean()
    last, flat = {v: v for v in ring}, np.array([ROOM["body"][0] + 0.01, ROOM["body"][1] + 0.01])
    for angle in (0.5, 1.0):
        new = {v: len(points) + i for i, v in enumerate(ring)}
        points = np.r_[points, middle + np.cos(angle) * (points[ring] - middle) + np.sin(angle) * 0.6 * size * way]
        weights = np.r_[weights, weights[ring]]
        part.faces += [[last[q], last[p], new[p], new[q]] for p, q in border]
        part.uvs += [np.tile(flat, (4, 1)) for _ in border]
        last = new
    points, weights = np.r_[points, [middle + 0.6 * size * way]], np.r_[weights, weights[ring].mean(0)[None]]
    part.faces += [[last[q], last[p], len(points) - 1] for p, q in border]
    part.uvs += [np.tile(flat, (3, 1)) for _ in border]
    return Part(name, points, part.faces, part.uvs, weights, {})


def sleeve(body, side, bare, name):
    """A long sleeve with a cuff. The end at the elbow is round and closed."""
    k, elbow, wrist = body.scale, body.at(f"lowerarm01.{side}"), body.at(f"wrist.{side}")
    way = unit(wrist - elbow)
    across = unit(np.cross(way, [0, 1, 0]))
    up = np.cross(across, way)
    surface = Surface(bare.points, bare.triangles, bare.weights, {})
    rows = np.r_[np.linspace(START + 0.05, CUFF - 0.085, 30), np.linspace(CUFF - 0.080, CUFF, 7)]
    turns = np.linspace(0, 2 * np.pi, COLUMNS + 1)
    t, a = np.meshgrid(rows, turns, indexing="ij")
    ways = np.cos(a)[..., None] * across + np.sin(a)[..., None] * up
    middle = np.array([bare.points[abs((bare.points - elbow) @ way / np.linalg.norm(wrist - elbow) - row) < 0.05].mean(0) for row in rows])
    middle -= ((middle - elbow) @ way)[:, None] * way - rows[:, None] * (wrist - elbow)
    line = np.polynomial.polynomial.polyval(rows, np.polynomial.polynomial.polyfit(rows, middle, 2)).T
    start = np.repeat(line[:, None], COLUMNS + 1, 1)
    far, corner, share = surface.cast(start.reshape(-1, 3), ways.reshape(-1, 3))
    weights, _ = surface.carry(corner, share)
    far = far.reshape(t.shape)
    far[:, -1] = far[:, 0]
    wide = far.copy()
    for _ in range(3):
        wide[:, :-1] = (np.roll(wide[:, :-1], 1, 1) + 2 * wide[:, :-1] + np.roll(wide[:, :-1], -1, 1)) / 4
        wide[:, -1] = wide[:, 0]
        wide[1:-1] = (wide[:-2] + 2 * wide[1:-1] + wide[2:]) / 4
    wide = np.maximum(wide, far)
    noise, cuff = Noise(31), t > CUFF - 0.082
    at = np.stack([t * 13 + 0.9 * np.cos(a) + (side == "L"), 1.1 * np.cos(a) + 0.5, 1.1 * np.sin(a)], 2)
    fold = (1 - 2 * abs(noise(at))) * (0.5 + 0.9 * ramp(t, 0.35, 0.62)) + 0.6 * noise(at * [2.2, 1.5, 1.5] + 9)
    radius = wide + np.where(cuff, 0.0052, 0.0078 + 0.0024 * fold * ramp(t, START, START + 0.10) + 0.0015 * ramp(t, 0.5, 0.64)) * k
    radius[-1] -= 0.0008 * k
    outside = start + ways * radius[..., None]
    dome = [line[0] + np.cos(g) * (outside[0] - line[0]) - np.sin(g) * 0.55 * radius[0].mean() * way for g in np.radians([89.95, 70, 52, 34, 17])]
    inside = [start[-1] + ways[-1] * (far[-1] + 0.0016 * k)[:, None] - 0.0006 * way, start[-5] + ways[-5] * (far[-5] + 0.0008 * k)[:, None]]
    grid = np.concatenate([dome, outside, inside])
    weights = weights.reshape(*t.shape, -1)
    weights = np.concatenate([np.repeat(weights[:1], 5, 0), weights, weights[[-1, -5]]])
    v = np.r_[np.linspace(0, 0.06, 6)[:5], 0.06 + 0.94 * (rows - rows[0]) / (rows[-1] - rows[0]), 0.995, 0.93]
    uv = np.stack(np.meshgrid(turns / (2 * np.pi), v), -1)
    faces, uvs = strip(grid, uv, wrap=True)
    if np.linalg.det(np.stack([way, ways[0, 0], ways[0, 3]])) > 0:
        faces, uvs = [f[::-1] for f in faces], [u[::-1] for u in uvs]
    return Part(name, grid.reshape(-1, 3), faces, uvs, weights.reshape(len(grid) * (COLUMNS + 1), -1), {})


def paint(folder, size=512):
    """Cloth with a stitched cuff. The picture goes around the arm and from the elbow to the cuff."""
    u, v = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    soft, edge = Noise(41), 1 - 0.94 * 0.080 / (CUFF - START - 0.05)
    turn = np.stack([np.cos(2 * np.pi * u), np.sin(2 * np.pi * u)], 2)

    def spots(wide, long):
        return soft(np.concatenate([turn * wide, v[..., None] * long], 2) + 40)
    height = 0.10 * np.sin(2 * np.pi * u * 128) * np.sin(2 * np.pi * v * 128) + 0.5 * spots(2.2, 11) + 0.25 * spots(5, 26)
    shade = 0.965 + 0.012 * spots(50, 160) + 0.018 * spots(4, 14)
    for at in (edge + 0.016, edge + 0.028, 0.972):
        seam = np.exp(-(((v - at) / 0.0035) ** 2))
        stitch = seam * (0.35 + 0.65 * (np.sin(2 * np.pi * u * 52) > -0.3))
        height -= 0.9 * seam
        shade -= 0.10 * stitch
    shade -= 0.16 * np.exp(-(((v - edge) / 0.006) ** 2))
    slope = [np.gradient(height, axis=1) * 0.9, np.gradient(height, axis=0) * 0.9]
    save(folder / "sleeve", np.repeat(shade[..., None], 3, 2)[::-1], jpeg=82)
    save(folder / "sleeve_bumps", (unit(np.stack([-slope[0], -slope[1], np.ones_like(u)], 2)) * 0.5 + 0.5)[::-1], jpeg=82)


def arms(body, layout):
    parts = []
    for side, word in (("L", "Left"), ("R", "Right")):
        bare = skin(body, layout, side, f"Arm{word}")
        parts += [bare, sleeve(body, side, bare, f"Sleeve{word}")]
    return joined("Figure", parts)
