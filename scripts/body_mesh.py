"""Shared operations on the meshes of the bodies, the clothes and the equipment."""
import numpy as np

from body_textures import ramp, unit


def turn(axis, angle):
    x, y, z = unit(np.array(axis, float))
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def triangles(faces):
    return np.array([[f[0], f[i], f[i + 1]] for f in faces for i in range(1, len(f) - 1)])


def normals(points, tri):
    out = np.zeros_like(points)
    face = np.cross(points[tri[:, 1]] - points[tri[:, 0]], points[tri[:, 2]] - points[tri[:, 0]])
    for corner in range(3):
        np.add.at(out, tri[:, corner], face)
    return unit(out)


class Smoother:
    """Average of the neighbor points along the edges of a mesh."""

    def __init__(self, faces, count):
        pairs = np.array([(f[i], f[i - 1]) for f in faces for i in range(len(f))])
        pairs = np.unique(np.sort(pairs, 1), axis=0)
        self.a, self.b, self.count = np.r_[pairs[:, 0], pairs[:, 1]], np.r_[pairs[:, 1], pairs[:, 0]], count
        self.degree = np.bincount(self.a, minlength=count).clip(1)[:, None]
        self.first = np.zeros(count, int)
        self.first[self.a] = self.b

    def __call__(self, x):
        return np.stack([np.bincount(self.a, x[self.b, k], self.count) for k in range(x.shape[1])], 1) / self.degree


class Part:
    """One mesh. The deltas are the shapes that change it."""

    def __init__(self, name, points, faces, uvs, weights, deltas, labels=None):
        self.name, self.points, self.faces, self.uvs, self.weights = name, points, faces, uvs, weights
        self.deltas = {k: d for k, d in deltas.items() if np.abs(d).max() > 1e-4}
        self.labels = labels
        self.triangles = triangles(faces)


def top_four(weights):
    order = np.argsort(-weights, 1)[:, :4]
    values = np.take_along_axis(weights, order, 1)
    values /= values.sum(1, keepdims=True)
    dense = np.zeros_like(weights)
    np.put_along_axis(dense, order, values, 1)
    return order, values, dense


def open_edges(faces):
    edges = {(f[i - 1], f[i]) for f in faces for i in range(len(f))}
    return [(p, q) for p, q in edges if (q, p) not in edges]


def trim(faces):
    """Remove the faces that stick out of an open edge."""
    while True:
        border = set(open_edges(faces))
        kept = [f for f in faces if sum((f[i - 1], f[i]) in border for i in range(len(f))) < 2]
        if len(kept) == len(faces):
            return faces
        faces = kept


def refine(part, chosen):
    """Split the chosen faces into four. The new points follow the curve of the surface, so outlines become round.
    The old points stay, so contacts do not move. A neighbor face takes the new point on the shared edge, so no gap opens."""
    normal = normals(part.points, part.triangles)
    edges = {}
    points = list(part.points)
    parents = []

    def middle(a, b):
        key = (min(a, b), max(a, b))
        if key not in edges:
            pa, pb = part.points[a], part.points[b]
            mid = (pa + pb) / 2
            flat_a = mid - ((mid - pa) @ normal[a]) * normal[a]
            flat_b = mid - ((mid - pb) @ normal[b]) * normal[b]
            edges[key] = len(points)
            points.append(mid + 0.75 * ((flat_a + flat_b) / 2 - mid))
            parents.append(key)
        return edges[key]
    for i in np.nonzero(chosen)[0]:
        f = part.faces[i]
        for j in range(len(f)):
            middle(f[j - 1], f[j])
    centers = []
    faces, uvs, labels = [], [], []
    for i, (f, uv) in enumerate(zip(part.faces, part.uvs)):
        uv = np.asarray(uv)
        label = part.labels[i] if part.labels is not None else None
        n = len(f)
        if not chosen[i]:
            loop, place = [], []
            for j in range(n):
                a, b = f[j], f[(j + 1) % n]
                loop.append(a)
                place.append(uv[j])
                if (min(a, b), max(a, b)) in edges:
                    loop.append(edges[min(a, b), max(a, b)])
                    place.append((uv[j] + uv[(j + 1) % n]) / 2)
            faces.append(loop)
            uvs.append(np.array(place))
            labels.append(label)
            continue
        mids = [middle(f[j], f[(j + 1) % n]) for j in range(n)]
        half = [(uv[j] + uv[(j + 1) % n]) / 2 for j in range(n)]
        if n == 3:
            pieces = [([f[j], mids[j], mids[j - 1]], [uv[j], half[j], half[j - 1]]) for j in range(3)] + [(mids, half)]
        else:
            center = len(points) + len(centers)
            centers.append((i, mids))
            pieces = [([f[j], mids[j], center, mids[j - 1]], [uv[j], half[j], uv.mean(0), half[j - 1]]) for j in range(n)]
        for loop, place in pieces:
            faces.append(loop)
            uvs.append(np.array(place))
            labels.append(label)
    middle_of_edges = len(points)
    corner_mean = [part.points[part.faces[i]].mean(0) for i, _ in centers]
    edge_mean = [np.array([points[m] for m in mids]).mean(0) for _, mids in centers]
    points += [2 * e - c for c, e in zip(corner_mean, edge_mean)]
    assert middle_of_edges == len(part.points) + len(edges)

    def grow(values):
        out = np.concatenate([values, np.array([values[[a, b]].mean(0) for a, b in parents]).reshape(-1, *values.shape[1:])])
        if centers:
            out = np.concatenate([out, np.array([values[part.faces[i]].mean(0) for i, _ in centers])])
        return out
    return Part(part.name, np.array(points), faces, uvs, grow(part.weights), {k: grow(d) for k, d in part.deltas.items()},
                None if part.labels is None else np.array(labels, object))


def wrinkle(body, part):
    """Folds that follow a bent knee, elbow or hip. They grow with the same correction shape as the joint."""
    k = body.scale
    normal = normals(part.points, part.triangles)
    for name, joint, end, wave, reach in (("KneeFlex", "lowerleg01", "foot", 0.042, 0.11), ("ElbowFlex", "lowerarm01", "wrist", 0.036, 0.085),
                                          ("HipFlex", "upperleg01", "lowerleg01", 0.05, 0.12)):
        for side in "LR":
            center, way = body.at(f"{joint}.{side}"), unit(body.at(f"{end}.{side}") - body.at(f"{joint}.{side}"))
            offset = part.points - center
            along = offset @ way
            across = np.linalg.norm(offset - along[:, None] * way, axis=1)
            face = 0.35 + 0.65 * ramp(offset[:, 2] * (-1 if name == "KneeFlex" else 1), -0.02 * k, 0.04 * k)
            window = np.exp(-((along / (reach * k)) ** 4)) * (1 - ramp(across, 0.10 * k, 0.14 * k)) * face
            window *= part.points[:, 0] * center[0] > 0
            phase = along / (wave * k) * 2 * np.pi + 2.2 * np.sin(np.arctan2(offset[:, 2], offset[:, 0]) * 2 + (side == "L"))
            d = part.deltas.get(f"{name}{side}", np.zeros_like(part.points))
            part.deltas[f"{name}{side}"] = d + normal * (0.0045 * k * window * np.maximum(np.sin(phase), -0.35))[:, None]


def joined(name, parts):
    """One mesh from several pieces. Each piece keeps its own points and materials."""
    first = np.cumsum([0] + [len(p.points) for p in parts])
    deltas = {n: np.concatenate([p.deltas.get(n, np.zeros_like(p.points)) for p in parts]) for p in parts for n in p.deltas}
    labels = np.concatenate([p.labels if p.labels is not None else np.full(len(p.faces), p.name, object) for p in parts])
    return Part(name, np.concatenate([p.points for p in parts]), [[v + k for v in f] for p, k in zip(parts, first) for f in p.faces],
                [uv for p in parts for uv in p.uvs], np.concatenate([p.weights for p in parts]), deltas, labels)


class Surface:
    """Rays against a mesh. A new point takes the joints and the shapes of the place that its ray meets."""

    def __init__(self, points, tri, weights, deltas):
        self.points, self.tri, self.weights, self.deltas, self.normal = points, tri, weights, deltas, normals(points, tri)

    def cast(self, start, way):
        """The farthest hit of each ray as a distance (NaN without a hit), three corners and their shares."""
        a, b, c = (self.points[self.tri[:, i]] for i in range(3))
        ab, ac = b - a, c - a
        far, corner, share = np.full(len(start), np.nan), np.zeros((len(start), 3), int), np.zeros((len(start), 3))
        for i in range(0, len(start), 200):
            d, o = way[i:i + 200, None], start[i:i + 200, None] - a[None]
            h = np.cross(d, ac[None])
            det = (h * ab).sum(2)
            det = np.where(abs(det) < 1e-14, np.inf, det)
            v, q = (o * h).sum(2) / det, np.cross(o, ab[None])
            w, t = (d * q).sum(2) / det, (ac[None] * q).sum(2) / det
            t = np.where((v >= -1e-6) & (w >= -1e-6) & (v + w <= 1 + 1e-6) & (t > 0), t, -1)
            best = t.argmax(1)
            row = np.arange(len(best))
            found = t[row, best] > 0
            far[i:i + 200][found] = t[row, best][found]
            corner[i:i + 200] = self.tri[best]
            share[i:i + 200] = np.stack([1 - v[row, best] - w[row, best], v[row, best], w[row, best]], 1)
        return far, corner, share

    @staticmethod
    def mix(values, corner, share):
        return np.einsum("nc,ncd->nd", share, values[corner])

    def carry(self, corner, share):
        return self.mix(self.weights, corner, share), {n: self.mix(d, corner, share) for n, d in self.deltas.items()}


def strip(grid, uv, wrap=False):
    """Faces and texture places for a grid of points."""
    n, m = grid.shape[:2]
    quads = [((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)) for i in range(n - 1) for j in range(m - 1)]
    faces = [[a * m + (b % (m - 1) if wrap else b) for a, b in q] for q in quads]
    return faces, [np.array([uv[a, b] for a, b in q]) for q in quads]
