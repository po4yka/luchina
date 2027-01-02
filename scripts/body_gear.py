"""A jacket, a hat, gloves, a life vest and a backpack for the adults. build-bodies.py calls this file.

Each garment starts from the outside of the clothes of all adults, so it covers each of them, and it takes the joints and the shapes of the body below it.
"""
from types import SimpleNamespace

import numpy as np

from body_mesh import Part, Smoother, Surface, joined, normals, open_edges, refine, strip, triangles, unit, wrinkle
from body_textures import Noise, ramp, save

DARK, LIGHT = np.array([0.97, 0.10]), np.array([0.97, 0.30])


class Gear:
    def __init__(self, body, wardrobes, wardrobe):
        """`wardrobes` are the clothes of the adults. `wardrobe` makes clothes on the shared body."""
        self.body, self.wardrobes, self.base = body, wardrobes, wardrobe
        self.k, self.outward = body.scale, body.normal
        self.hems = {}
        self.cover()

    def cover(self):
        """Move the shared body out to the shirts, trousers and skin of all adults."""
        b, g = self.body, self.base
        far = np.zeros(len(b.points))
        for w in self.wardrobes:
            far = np.maximum(far, ((w.body.points - b.points) * self.outward).sum(1))
            for part in (w.shirt(), w.trousers()):
                np.maximum.at(far, part.origin, ((part.points - b.points[part.origin]) * self.outward[part.origin]).sum(1))
        far[b.source.is_eye] = 0
        wide = far.copy()
        for _ in range(3):
            np.maximum.at(wide, b.smooth.a, 0.9 * wide[b.smooth.b])
        for _ in range(6):
            wide = np.maximum(far, b.smooth(wide[:, None])[:, 0])
        g.under = b.points + self.outward * wide[:, None]
        even, trunk = g.under, 0.8 * (~b.arm & ~b.source.is_eye & (b.points[:, 1] < g.neck - 0.05 * self.k))[:, None]
        for _ in range(14):
            even = even + trunk * (b.smooth(even) - even)
        lift = ((g.under - even) * self.outward).sum(1).clip(0)
        for _ in range(4):
            np.maximum.at(lift, b.smooth.a, 0.92 * lift[b.smooth.b])
        for _ in range(8):
            lift = b.smooth(lift[:, None])[:, 0]
        g.under = even + self.outward * lift[:, None]
        g.outward = normals(g.under, b.tri)
        g.covered = g.smooth_cover()
        self.reach = np.full(len(b.points), -1.0)
        for side in "LR":
            elbow, wrist = b.at(f"lowerarm01.{side}"), b.at(f"wrist.{side}")
            lower = np.array([m.startswith("lowerarm") and m.endswith(side) for m in b.main])
            hand = np.array([m.startswith(("wrist", "finger", "metacarpal")) and m.endswith(side) for m in b.main])
            along = (b.points - elbow) @ (wrist - elbow) / ((wrist - elbow) @ (wrist - elbow))
            self.reach[lower] = along[lower]
            self.reach[hand] = np.maximum(along[hand], 1.0)

    def finer(self, part, near):
        """Smaller faces where the outline is round."""
        center = np.array([part.points[f].mean(0) for f in part.faces])
        mean = np.array([part.weights[f].mean(0) for f in part.faces])
        return refine(part, near(center) & (np.sort(mean, 1)[:, -4:].sum(1) > 0.985 * mean.sum(1)))

    def arms_and_shoulders(self, center):
        b, near = self.body, np.zeros(len(center), bool)
        for side in "LR":
            shoulder, elbow, wrist = (b.at(f"{n}.{side}") for n in ("upperarm01", "lowerarm01", "wrist"))
            for p, q in ((shoulder, elbow), (elbow, wrist)):
                t = np.clip((center - p) @ (q - p) / ((q - p) @ (q - p)), 0, 1)
                near |= np.linalg.norm(center - p - t[:, None] * (q - p), axis=1) < 0.095 * self.k
            near |= np.linalg.norm(center - shoulder, axis=1) < 0.13 * self.k
        return near

    def jacket(self):
        b, g, k = self.body, self.base, self.k
        x = b.points
        low = b.at("upperleg01.L")[1] - 0.035 * k
        sleeve = b.arm & (self.reach < 0.955)
        mask = (x[:, 1] < g.neck + 0.004 * k) & ~b.source.is_eye & (sleeve | ~b.arm & (x[:, 1] > low))
        gap = (0.0075 + 0.0045 * ramp(self.reach, 0.2, 0.8) * b.arm + 0.004 * (1 - ramp(x[:, 1], low, low + 0.16 * k)) * ~b.arm) * k
        shell = g.shell("Jacket", mask, gap)
        self.hems["Jacket"] = g.hems["Jacket"]
        self.trunk = Surface(shell.points, np.array([t for t in shell.triangles if (g.sleeve[shell.origin[t]] < 0.12).all()]), shell.weights, shell.deltas)
        inner = Surface(shell.points, shell.triangles, shell.weights, shell.deltas)
        whole = b.tri[((g.sleeve < 0.25) & (x[:, 1] < b.at("neck02")[1]) & (x[:, 1] > low) & ~b.source.is_eye)[b.tri].all(1)]
        self.back = Surface(np.r_[shell.points - 0.006 * k * inner.normal, g.under], np.r_[self.trunk.tri, whole + len(shell.points)],
                            np.r_[shell.weights, b.source.weights], {n: np.r_[shell.deltas.get(n, np.zeros_like(shell.points)), d] for n, d in b.deltas.items()})
        shell = self.finer(shell, self.arms_and_shoulders)
        wrinkle(b, shell)
        return joined("Jacket", [shell, self.collar(), self.zip(low)])

    def ring(self, heights, columns=49):
        """Places around the neck at the largest radius of all adults."""
        b, k = self.body, self.k
        turns = np.linspace(0, 2 * np.pi, columns)
        y, a = np.meshgrid(heights, turns, indexing="ij")
        neck = b.at("neck01")
        ways = np.stack([np.sin(a), 0 * a, np.cos(a)], 2)
        middle = np.stack([0 * y, y, neck[2] + (y - neck[1]) * 0.35 + 0.012 * k + 0 * y], 2)
        far = np.zeros(y.shape)
        for w in self.wardrobes:
            keep = (w.body.points[w.body.tri][..., 1] < b.at("head")[1] + 0.03 * k).all(1) & ~w.body.arm[w.body.tri].any(1)
            surface = Surface(w.body.points, w.body.tri[keep], b.source.weights, {})
            far = np.fmax(far, surface.cast(middle.reshape(-1, 3), ways.reshape(-1, 3))[0].reshape(y.shape))
        surface = Surface(b.points, b.tri[~b.arm[b.tri].any(1)], b.source.weights, {})
        _, corner, share = surface.cast(middle.reshape(-1, 3), ways.reshape(-1, 3))
        return turns, middle, ways, far, surface.carry(corner, share)[0].reshape(*y.shape, -1)

    def collar(self):
        """A stand-up collar which is open at the front of the neck and closed by the zip below it."""
        k, base = self.k, self.base.neck
        turns, middle, ways, far, weights = self.ring(np.linspace(base - 0.022 * self.k, base + 0.034 * self.k, 6))
        front = ramp(np.cos(turns), 0.55, 1.0)
        far = far[3].max(0) * 0 + np.minimum(far, far[2][None] * 1.06)
        for _ in range(4):
            far[:, :-1] = (np.roll(far[:, :-1], 1, 1) + 2 * far[:, :-1] + np.roll(far[:, :-1], -1, 1)) / 4
            far[:, -1] = far[:, 0]
        drop = np.stack([0 * front, -0.030 * k * front, 0 * front], 1)

        def row(i, gap, lift=0.0):
            return middle[i] + ways[i] * (far[i] + gap * k)[:, None] + drop + [0, lift * k, 0]
        hem = self.hems["Jacket"]
        hem = hem[(hem[:, 1] > base - 0.07 * k) & (abs(hem[:, 0]) < 0.14 * k)]
        way = np.arctan2(hem[:, 0], hem[:, 2] - middle[0, 0, 2])
        order = np.argsort(way)
        reach = np.linalg.norm(hem[:, [0, 2]] - middle[0, 0, [0, 2]], axis=1)
        wide, high = (np.interp(turns, way[order], v[order], period=2 * np.pi) for v in (reach, hem[:, 1]))

        def foot(gap, lift):
            return np.stack([0 * turns, high + lift * k, np.full(len(turns), middle[0, 0, 2])], 1) + ways[0] * (wide + gap * k)[:, None]
        low = foot(0.002, 0.010)
        rows = [foot(0.016, -0.008), 0.75 * low + 0.25 * row(2, 0.0155), 0.35 * low + 0.65 * row(2, 0.0155), row(3, 0.0145), row(4, 0.0140), row(5, 0.0140), row(5, 0.0125, 0.0025), row(5, 0.0090, 0.0025),
                row(5, 0.0075), row(4, 0.0070), row(3, 0.0070), row(2, 0.006), row(1, 0.004)]
        pick = [0, 1, 2, 3, 4, 5, 5, 5, 5, 4, 3, 2, 1]
        v = np.array([0.0, 0.2, 0.4, 0.6, 0.8, 1, 1, 1, 1, 0.8, 0.6, 0.4, 0.2])
        uv = np.stack(np.meshgrid(0.905 + 0.008 * np.cos(turns), 0.03 + 0.06 * v), -1)
        return self.sheet("Jacket", np.array(rows), uv, weights[pick], wrap=True)

    def sheet(self, name, grid, uv, weights, deltas=None, wrap=False, out=None):
        """A part from rows of points, with its front to the outside."""
        faces, uvs = strip(grid, uv, wrap)
        points = grid.reshape(-1, 3)
        if out is None:
            out = points - points.mean(0) * [1, 0, 1] - points * [0, 1, 0]
        tri = triangles(faces)
        side = np.cross(points[tri[:, 1]] - points[tri[:, 0]], points[tri[:, 2]] - points[tri[:, 0]])
        if (side * out.reshape(-1, 3)[tri].mean(1)).sum() < 0:
            faces, uvs = [f[::-1] for f in faces], [u[::-1] for u in uvs]
        return Part(name, points, faces, uvs, weights.reshape(len(points), -1), deltas or {})

    def zip(self, low):
        """A dark zip on the front line of the jacket."""
        k = self.k
        y = np.linspace(low + 0.030 * k, self.base.neck - 0.030 * k, 40)
        line = self.ribbon("Jacket", self.trunk, np.stack([0 * y, y, 0 * y + 0.0], 1), np.tile([0.0, 0, 1], (40, 1)), 0.0075 * k, 0.0022 * k, DARK, across=np.array([1.0, 0, 0]))
        return line

    def ribbon(self, name, surface, start, way, wide, thick, cell, across=None, lift=0.0, columns=5):
        """A band on a surface. Its middle line is where the rays meet the surface. `wide` and `thick` can change along the band."""
        far, corner, share = surface.cast(start, way)
        known = np.isfinite(far)
        far = np.interp(np.arange(len(far)), np.nonzero(known)[0], far[known])
        line = start + way * far[:, None]
        for _ in range(3):
            line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
        normal = surface.mix(surface.normal, corner, share)
        normal[~known] = way[~known]
        for _ in range(6):
            normal[1:-1] = (normal[:-2] + 2 * normal[1:-1] + normal[2:]) / 4
        normal = unit(normal)
        ahead = unit(np.gradient(line, axis=0))
        side = unit(np.cross(ahead, normal)) if across is None else np.tile(across, (len(line), 1))
        wide, thick = np.broadcast_to(wide, len(line)), np.broadcast_to(thick, len(line))
        s = np.linspace(-1, 1, columns)
        flat = line[:, None] + side[:, None] * s[None, :, None] * wide[:, None, None]
        depth = 0.05 * self.k
        far, corner, share = surface.cast((flat - normal[:, None] * depth).reshape(-1, 3), np.repeat(normal, columns, 0))
        far = far.reshape(flat.shape[:2]) - depth
        middle = np.where(np.isfinite(far[:, [columns // 2]]), far[:, [columns // 2]], 0)
        far = np.where(np.isfinite(far) & (abs(far - middle) < 0.02 * self.k), far, middle)
        far = np.maximum(far, far.mean(1, keepdims=True)) + lift
        weights, deltas = surface.carry(corner, share)
        low = flat + normal[:, None] * (far - 0.003 * self.k)[..., None]
        top = flat + normal[:, None] * (far + thick[:, None] * (1 - 0.35 * s**8))[..., None]
        grid = np.concatenate([low[:, :1], top, low[:, -1:]], 1)
        pick = [0, *range(columns), columns - 1]

        def spread(values):
            values = values.reshape(len(line), columns, -1)
            return values[:, pick]
        uv = np.broadcast_to(cell, (*grid.shape[:2], 2)).copy()
        uv[..., 1] += np.linspace(-0.05, 0.05, grid.shape[1])
        uv[..., 0] += np.linspace(-0.01, 0.01, len(line))[:, None]
        return self.sheet(name, grid, uv, spread(weights), {n: spread(d).reshape(-1, 3) for n, d in deltas.items()}, out=np.repeat(normal[:, None], grid.shape[1], 1))

    def gloves(self, layout):
        """Knitted gloves with a long cuff below the sleeve of the jacket."""
        b, g, k = self.body, self.base, self.k
        plain = SimpleNamespace(cloth=[np.asarray(uv) * 20 for uv in layout.uvs])
        layout, g.layout = g.layout, plain
        under, outward, covered = g.under, g.outward, g.covered
        g.under, g.outward, g.covered = b.points, b.normal, b.points
        gap = (0.0026 + 0.0010 * (1 - ramp(self.reach, 0.92, 1.02))) * k
        part = g.shell("Gloves", b.arm & (self.reach > 0.83), gap)
        inside = np.ones(len(part.points), bool)
        inside[np.unique(np.array(open_edges(part.faces)))] = False
        count = len(np.unique(part.origin))
        inside[count:] = False
        inside[np.isin(part.origin, part.origin[count:])] = False
        skin, normal, x, relax = b.points[part.origin], b.normal[part.origin], part.points, Smoother(part.faces, len(part.points))
        x[inside] = (skin + normal * gap[part.origin][:, None])[inside]
        for _ in range(12):
            x += 0.5 * inside[:, None] * (relax(x) - x)
            x += inside[:, None] * normal * (gap[part.origin] - ((x - skin) * normal).sum(1)).clip(0)[:, None]
        g.under, g.outward, g.covered, g.layout = under, outward, covered, layout
        return part

    def hat(self):
        """A knitted hat with a folded edge. The hair below it has to be hidden."""
        b, k = self.body, self.body.face
        center = np.array([0, b.at("eye.L")[1] + 0.035 * k, b.head_middle])
        turns = np.linspace(0, 2 * np.pi, 65)
        degrees = np.degrees(np.arccos(np.cos(turns)))
        line = np.interp(degrees, [0, 40, 80, 120, 180], [0.024, 0.018, 0.000, -0.018, -0.034]) * k
        line = (np.roll(line[:-1], 1) + line[:-1] + np.roll(line[:-1], -1)) / 3
        line = np.r_[line, line[0]]
        steps = np.linspace(0.003, 1, 24)

        def radius(ways):
            far = np.zeros(len(ways))
            for w in self.wardrobes:
                head = np.array([m in ("head", "neck03", "neck02") for m in w.body.main]) & ~w.body.source.is_eye
                surface = Surface(w.body.points, w.body.tri[head[w.body.tri].all(1)], w.body.source.weights, {})
                far = np.fmax(far, surface.cast(np.tile(center, (len(ways), 1)), ways)[0])
            return far
        edge = np.arctan2(line, 0.098 * k)
        up = np.pi / 2 + steps[:, None] * (edge - np.pi / 2)
        a = np.broadcast_to(turns, up.shape)
        ways = np.stack([np.sin(a) * np.cos(up), np.sin(up), np.cos(a) * np.cos(up)], 2)
        far = radius(ways.reshape(-1, 3)).reshape(up.shape)
        shifts = range(-4, 5)
        low = np.min([np.roll(far[:, :-1], s, 1) for s in shifts], 0)
        far[:, :-1] = np.minimum(far[:, :-1], np.max([np.roll(low, s, 1) for s in shifts], 0) + 0.002 * k)
        for _ in range(10):
            far[:, :-1] = np.maximum(far[:, :-1], (np.roll(far[:, :-1], 1, 1) + np.roll(far[:, :-1], -1, 1)) / 2 * 0.998)
            far[:, :-1] = (np.roll(far[:, :-1], 1, 1) + 4 * far[:, :-1] + np.roll(far[:, :-1], -1, 1)) / 6
            far[1:-1] = (far[:-2] + 4 * far[1:-1] + far[2:]) / 6
            far[:, -1] = far[:, 0]
        high = ramp(up, 0.55, 1.5)
        slack = (0.0065 + 0.007 * high * ramp(-np.cos(a), -0.6, 0.9) + 0.002 * high) * k
        slack[0] = slack[:2].mean()
        brim = steps > 0.68
        out = far + slack
        rows = [center + ways[i] * out[i][:, None] for i in range(len(steps)) if not brim[i]]
        fold = np.nonzero(brim)[0]
        rows += [center + ways[fold[0]] * (out[fold[0]] + 0.0005 * k)[:, None]]
        rows += [center + ways[i] * (far[i] + bulge * k)[:, None] for i, bulge in zip(fold, np.interp(np.arange(len(fold)), [0, 1, 2, len(fold) - 2, len(fold) - 1], [0.0120, 0.0135, 0.0135, 0.0130, 0.0115]))]
        rows += [center + ways[-1] * (far[-1] + d * k)[:, None] - [0, e * k, 0] for d, e in ((0.0085, 0.0015), (0.0045, 0.0), (0.0010, -0.006))]
        grid = np.array(rows)
        v = np.r_[0, np.cumsum(np.linalg.norm(np.diff(grid[:, 0], axis=0), axis=1))] / (0.045 * k)
        uv = np.stack(np.meshgrid(turns / (2 * np.pi) * 14, -v), -1)
        weights = np.zeros((*grid.shape[:2], len(b.joints)))
        weights[..., b.source.index["head"]] = 1
        return self.sheet("Hat", grid, uv, weights, wrap=True, out=(grid - center))

    def vest(self):
        """A foam life vest: two halves from the front over the shoulder to the back, a zip and two belts."""
        k, middle = self.k, -0.05 * self.k
        surface, pieces, tops = self.back, [], []
        s = np.r_[np.linspace(-0.245, 0, 22), np.linspace(0, np.pi, 34)[1:-1], np.pi + np.linspace(0, 0.235, 18)]
        front, back = s <= 0, s >= np.pi
        y = np.where(front, 1.265 + s, np.where(back, 1.265 - (s - np.pi), 1.265)) * k
        turn = np.clip(s, 0, np.pi)
        far = surface.cast(np.stack([0 * y, y, 0 * y + middle], 1), np.tile([1.0, 0, 0], (len(y), 1)))[0]
        far = np.where(np.isfinite(far), far, 1)
        outer = np.interp(s, [-0.245, -0.10, 0, 0.7, np.pi / 2, 2.4, np.pi, np.pi + 0.235], [0.150, 0.140, 0.128, 0.120, 0.122, 0.124, 0.135, 0.145]) * k
        outer = np.where(front | back, np.minimum(outer, 0.93 * far), outer)
        inner = np.interp(s, [-0.06, 0.10, 0.8, np.pi / 2, 2.1, 2.5], [0.007, 0.014, 0.052, 0.070, 0.050, 0.0]) * k
        for _ in range(4):
            outer[1:-1] = (outer[:-2] + 2 * outer[1:-1] + outer[2:]) / 4
        along = np.r_[0, np.cumsum(np.where(np.diff(turn) > 0, np.diff(turn) * 0.13, np.diff(s)))]
        full = np.interp(s, [-0.245, 0, 0.9, np.pi / 2, 2.3, np.pi, 3.4], [0.032, 0.031, 0.025, 0.022, 0.025, 0.026, 0.025]) * k
        for at in (-0.155, -0.065):
            full = full * (1 - 0.5 * np.exp(-(((s - at) / 0.006) ** 2)))
        for at in (np.pi + 0.06, np.pi + 0.15):
            full = full * (1 - 0.5 * np.exp(-(((s - at) / 0.007) ** 2)))
        end = np.minimum(along, along[-1] - along)
        full = full * (1 - (1 - (end / 0.020).clip(0, 1)) ** 2.5) ** 0.5
        u = np.array([-1, -1, -0.97, -0.90, -0.78, -0.55, -0.28, 0, 0.28, 0.55, 0.78, 0.90, 0.97, 1, 1])
        for sign in (1, -1):
            x = inner[:, None] + (outer - inner)[:, None] * (u + 1) / 2
            start = np.stack([sign * x, np.repeat(y[:, None], len(u), 1), np.full(x.shape, middle)], 2)
            way = np.repeat(np.stack([0 * turn, np.sin(turn), np.cos(turn)], 1)[:, None], len(u), 1)
            far, corner, share = surface.cast(start.reshape(-1, 3), way.reshape(-1, 3))
            far = far.reshape(x.shape)
            for row in far:
                known = np.isfinite(row)
                row[~known] = np.interp(np.nonzero(~known)[0], np.nonzero(known)[0], row[known])
            flat = start + way * far[..., None]
            normal = surface.mix(surface.normal, corner, share).reshape(flat.shape)
            for _ in range(12):
                for grid in (flat, normal):
                    grid[1:-1] = (grid[:-2] + 2 * grid[1:-1] + grid[2:]) / 4
                normal[:, 1:-1] = (normal[:, :-2] + 2 * normal[:, 1:-1] + normal[:, 2:]) / 4
            normal = unit(normal)
            joined_back = (turn > 2.45)[:, None] & (u < 0)
            edge = np.where(joined_back, 1, (1 - abs(u) ** 4).clip(0) ** 0.4)
            high = full[:, None] * edge
            high[:, [0, -1]] = -0.005 * k
            grid = flat + normal * high[..., None]
            grid[:, 0, 0] = np.where(turn > 2.45, 0, grid[:, 0, 0])
            place = np.stack([np.broadcast_to(0.03 + 0.80 * (u + 1) / 2, x.shape), np.repeat((0.02 + 0.96 * along / along[-1])[:, None], len(u), 1)], 2)
            weights, deltas = surface.carry(corner, share)
            part = self.sheet("LifeVest", grid, place, weights, deltas, out=normal)
            pieces.append(part)
            tops.append(part)
        height = np.linspace(1.03, 1.27, 16) * k
        pieces.append(self.ribbon("LifeVest", surface, np.stack([0 * height, height, 0 * height + middle], 1), np.tile([0.0, 0, 1], (16, 1)), 0.016 * k, 0.012 * k, DARK, across=np.array([1.0, 0, 0])))
        for at in (1.085, 1.195):
            pieces += self.belt("LifeVest", at * k, 0.0125 * k, tops)
        return joined("LifeVest", pieces)

    def belt(self, name, y, wide, over):
        """A tight belt around the foam with a buckle at the front."""
        k, middle = self.k, np.array([0, y, -0.05 * self.k])
        turns = np.linspace(0, 2 * np.pi, 73)
        ways = np.stack([np.sin(turns), 0 * turns, np.cos(turns)], 1)
        rows = []
        for rise in (-0.8, 0, 0.8):
            start = np.tile(middle + [0, rise * wide, 0], (73, 1))
            far, corner, share = self.back.cast(start, ways)
            for part in over:
                far = np.fmax(far, Surface(part.points, part.triangles, part.weights, {}).cast(start, ways)[0])
            rows.append(far)
            if rise == 0:
                weights, deltas = self.back.carry(corner, share)
        far = np.nanmax(rows, 0)
        flat = ways[:-1][:, [0, 2]]
        support = ((flat * far[:-1, None]) @ flat.T).max(0)
        line = self.base.outline(support, flat, np.zeros(2))
        line = np.r_[line, line[:1]]
        out = unit(line)
        profile = [(-1, -0.004), (-1, 0.0022), (-0.5, 0.0030), (0.5, 0.0030), (1, 0.0022), (1, -0.004)]
        grid = np.stack([np.stack([line[:, 0] + out[:, 0] * t * k, np.full(73, y + r * wide), middle[2] + line[:, 1] + out[:, 1] * t * k], 1) for r, t in profile], 1)
        pick = np.repeat(np.arange(73)[:, None], len(profile), 1)
        uv = np.broadcast_to(DARK, (*grid.shape[:2], 2)) + np.stack([0 * pick, np.linspace(-0.03, 0.03, len(profile)) + 0 * pick], 2)
        belt = self.sheet(name, grid, uv, weights[pick], {n: d[pick].reshape(-1, 3) for n, d in deltas.items()}, out=np.repeat(np.stack([out[:, 0], 0 * out[:, 0], out[:, 1]], 1)[:, None], len(profile), 1))
        front = np.array([0, y, middle[2] + line[0, 1] + 0.005 * k])
        buckle = self.block(name, front, [0.026 * k, 0.019 * k, 0.006 * k], weights[0], DARK + [0, 0.05], power=6)
        return [belt, buckle]

    def block(self, name, center, half, weights, cell=None, power=5.0, rows=9, columns=24, shape=None):
        """A box with round edges which does not bend. Without a `cell` the picture goes around it."""
        lat, lon = np.linspace(-np.pi / 2, np.pi / 2, rows), np.linspace(0, 2 * np.pi, columns + 1)

        def bend(v):
            return np.sign(v) * abs(v) ** (2 / power)
        p, a = np.meshgrid(lat, lon, indexing="ij")
        unit_box = np.stack([bend(np.cos(p)) * bend(np.sin(a)), bend(np.sin(p)), bend(np.cos(p)) * -bend(np.cos(a))], 2)
        grid = np.asarray(half) * unit_box
        if shape:
            grid = shape(grid, unit_box)
        place = np.stack([0.02 + 0.84 * a / (2 * np.pi), 0.03 + 0.94 * (unit_box[..., 1] + 1) / 2], 2) if cell is None else np.broadcast_to(cell, (*grid.shape[:2], 2)).copy()
        return self.sheet(name, center + grid, place, np.broadcast_to(weights, (*grid.shape[:2], len(weights))), wrap=True, out=unit_box)

    def backpack(self):
        """A bag that follows the upper back, with a lid, pockets and two padded straps over the shoulders."""
        k, surface, index = self.k, self.back, self.body.source.index
        stiff = np.zeros(len(self.body.joints))
        stiff[index["spine02"]], stiff[index["spine01"]] = 0.6, 0.4
        x, y = (v.ravel() * k for v in np.meshgrid(np.linspace(-0.10, 0.10, 7), np.linspace(1.03, 1.38, 9)))
        back = surface.cast(np.stack([x, y, 0 * x - 0.05 * k], 1), np.tile([0.0, 0, -1], (len(x), 1)))[0]
        near, deep = -0.05 * k - np.nanmax(back) + 0.014 * k, 0.080 * k

        def soft(grid, box):
            belly = (1 - box[..., 1] ** 2) * (1 - box[..., 0] ** 2)
            grid[..., 2] -= 0.014 * k * belly * (box[..., 2] < 0)
            grid[..., 0] *= 1 - 0.07 * box[..., 1]
            return grid
        high = np.array([0, 1.205, 0]) * k
        bag = self.block("Backpack", high + [0, 0, near - deep], [0.142 * k, 0.215 * k, deep], stiff, power=6.5, rows=25, columns=48, shape=soft)
        rear = near - 2 * deep - 0.012 * k
        parts = [bag,
                 self.block("Backpack", [0, 1.375 * k, near - deep - 0.004 * k], [0.139 * k, 0.062 * k, deep + 0.012 * k], stiff, power=6, rows=15, columns=48),
                 self.block("Backpack", [0, 1.115 * k, rear], [0.108 * k, 0.100 * k, 0.030 * k], stiff, power=5, rows=17, columns=36)]
        for sign in (1, -1):
            parts.append(self.block("Backpack", [sign * 0.150 * k, 1.085 * k, near - deep], [0.020 * k, 0.075 * k, 0.055 * k], stiff, power=4, rows=13, columns=24))
            line = np.array([[1.425, -0.055], [1.435, -0.110], [1.40, -0.1665], [1.33, -0.1715], [1.235, -0.186]])
            steps = np.linspace(0, 4, 24)
            spot = np.stack([np.interp(steps, range(5), line[:, 0]) * k, near + np.interp(steps, range(5), line[:, 1] + 0.0) * k], 1)
            for _ in range(3):
                spot[1:-1] = (spot[:-2] + 2 * spot[1:-1] + spot[2:]) / 4
            bagmesh = joined("Backpack", parts[:3])
            solid = Surface(bagmesh.points, bagmesh.triangles, bagmesh.weights, {})
            aim = np.stack([0 * steps + sign * 0.066 * k, spot[:, 0], spot[:, 1]], 1)
            core = np.array([sign * 0.066 * k, 1.25 * k, near - deep])
            way = unit(aim - core)
            parts.append(self.ribbon("Backpack", solid, np.tile(core, (24, 1)), way, 0.011 * k, 0.003 * k, DARK, across=np.array([1.0, 0, 0]), columns=3))
            parts.append(self.block("Backpack", core + way[17] * (solid.cast(core[None], way[17:18])[0][0] + 0.003 * k), [0.017 * k, 0.015 * k, 0.006 * k], stiff, DARK, power=5, rows=7, columns=16))
            parts += self.strap(sign, near, stiff)
        arc = np.linspace(0, np.pi, 14)
        hoop = np.stack([0.034 * np.cos(arc), 1.428 + 0.026 * np.sin(arc), 0 * arc], 1) * k + [0, 0, near - 0.022 * k]
        ring = np.linspace(0, 2 * np.pi, 9)
        side = np.stack([np.cos(arc), np.sin(arc), 0 * arc], 1)
        tube = hoop[:, None] + 0.0055 * k * (np.cos(ring)[None, :, None] * side[:, None] + np.sin(ring)[None, :, None] * np.array([0, 0, 1.8]))
        parts.append(self.sheet("Backpack", tube, np.broadcast_to(DARK, (*tube.shape[:2], 2)).copy(), np.broadcast_to(stiff, (*tube.shape[:2], len(stiff))), wrap=True, out=tube - hoop[:, None]))
        return joined("Backpack", parts)

    def strap(self, sign, near, stiff):
        """A padded strap from the top of the bag over the shoulder, then a narrow belt below the arm to the bottom of the bag."""
        k, surface, middle = self.k, self.back, -0.05 * self.k
        over = np.linspace(2.75, 0.0, 26)
        x = np.interp(over, [0, 0.6, np.pi / 2, 2.75], [0.108, 0.098, 0.082, 0.062]) * k
        start = np.stack([sign * x, np.full(26, 1.265 * k), np.full(26, middle)], 1)
        way = np.stack([0 * over, np.sin(over), np.cos(over)], 1)
        a = surface.cast(start, way)[0]
        line = start + way * a[:, None]
        level = np.linspace(1.235, 1.075, 24) * k
        turn = np.linspace(0.72, 2.45, 24)
        start = np.stack([0 * level, level, 0 * level + middle], 1)
        way = np.stack([sign * np.sin(turn), 0 * turn, np.cos(turn)], 1)
        far = surface.cast(start, way)[0]
        line = np.r_[line, start + way * far[:, None]]
        line = line[np.isfinite(line).all(1)]
        for _ in range(10):
            line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
        along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
        even = np.linspace(0, along[-1], 64)
        line = np.stack([np.interp(even, along, line[:, i]) for i in range(3)], 1)
        core = np.stack([line[:, 0] * 0.55, np.minimum(line[:, 1], 1.30 * k) - 0.01 * k, np.full(64, middle)], 1)
        share = even / even[-1]
        pad = 1 - ramp(share, 0.52, 0.56)
        wide = (0.011 + 0.017 * pad * (0.75 + 0.25 * ramp(share, 0.0, 0.12))) * k
        thick = (0.0085 + 0.0095 * pad) * k
        picture = np.array([0.45, 0.5])
        cut = int(np.nonzero(share > 0.56)[0][0])
        way = unit(line - core)
        upper = self.ribbon("Backpack", surface, core[:cut + 1], way[:cut + 1], wide[:cut + 1], thick[:cut + 1], picture, columns=7)
        lower = self.ribbon("Backpack", surface, core[cut - 1:], way[cut - 1:], wide[cut - 1:], thick[cut - 1:], DARK, columns=5)
        return [upper, lower]

    def parts(self, layout):
        return [self.jacket(), self.hat(), self.gloves(layout), self.vest(), self.backpack()]


def details(body):
    """The seams, pockets and zip places of the jacket."""
    k = body.scale

    def draw(q, height, shade, filled):
        x, y, front = abs(q[..., 0]), q[..., 1], ramp(q[..., 2], -0.02, 0.01)
        chest, hip, arm = body.at("spine01")[1] / k, body.at("upperleg01.L")[1] / k, body.at("upperarm01.L") / k

        def seam(away, share, wide=0.0016):
            line = np.exp(-((away / wide) ** 2)) * share
            height[:] -= 0.0011 * k * line
            shade[:] -= 0.13 * line
        trunk = x < arm[0] - 0.005
        seam(y - chest - 0.030 - 0.10 * x, trunk * front)
        seam(y - chest - 0.050, trunk * (1 - front))
        at = np.stack([x, y], 2)
        a, b = np.array([0.075, hip + 0.195]), np.array([0.115, hip + 0.065])
        share = np.clip(((at - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        away = np.linalg.norm(at - a - share[..., None] * (b - a), axis=2)
        pocket = (1 - ramp(away, 0.0025, 0.0040)) * front * trunk
        shade[:] -= 0.55 * pocket
        height[:] += 0.0012 * k * (1 - ramp(away, 0.006, 0.009)) * front * trunk - 0.0012 * k * pocket
        u, v = np.meshgrid((np.arange(len(shade)) + 0.5) / len(shade), (np.arange(len(shade)) + 0.5) / len(shade))
        dark = u > 0.93
        filled[dark] = True
        shade[dark] = 0.24 + 0.10 * (np.sin(v[dark] * 900) > 0)
    return draw


def knit(folder, size=128, columns=4, rows=6):
    """A tile of knitted stitches for the hat and the gloves."""
    u, v = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    x, y = (u * columns) % 1, v * rows
    half = abs(x - 0.5) * 2
    leg = np.sqrt(np.maximum(1 - ((half - 0.5) / 0.52) ** 2, 0))
    wave = 0.5 + 0.5 * np.cos(2 * np.pi * (y - 0.9 * half))
    height = leg * (0.45 + 0.55 * wave**0.6)
    shade = 0.66 + 0.33 * height
    save(folder / "knit", np.repeat(shade[..., None], 3, 2)[::-1], jpeg=84)
    slope = [(np.roll(height, -1, axis) - np.roll(height, 1, axis)) * 2.2 for axis in (1, 0)]
    save(folder / "knit_bumps", (unit(np.stack([-slope[0], -slope[1], np.ones_like(u)], 2)) * 0.5 + 0.5)[::-1], jpeg=84)


def cells(picture, u, dark, light):
    picture[u > 0.93] = dark
    v = np.linspace(0, 1, len(u))[:, None]
    picture[(u > 0.93) & (v > 0.22) & (v < 0.40)] = light


def sew(u, v, lines, height, shade, wide=0.0030):
    """Seams with stitches. A line is (direction, place, start, end)."""
    for across, at, low, high in lines:
        here, along = (v, u) if across else (u, v)
        inside = (along > low) & (along < high)
        seam = np.exp(-(((here - at) / wide) ** 2)) * inside
        height -= 1.0 * seam
        shade -= 0.20 * seam * (0.55 + 0.45 * (np.sin(along * 420) > -0.2))


def grain(width, height):
    u, v = np.meshgrid((np.arange(width) + 0.5) / width, (np.arange(height) + 0.5) / height)
    soft = Noise(51)
    return u, v, soft(np.stack([u * 190, v * 190, 0 * u], 2)), soft(np.stack([u * 6, v * 9, 0 * u + 3], 2))


def finish(folder, name, color, height, strength=1.0):
    save(folder / name, color[::-1], jpeg=84)
    slope = [np.gradient(height, axis=axis) * strength for axis in (1, 0)]
    save(folder / f"{name}_bumps", (unit(np.stack([-slope[0], -slope[1], np.ones_like(height)], 2)) * 0.5 + 0.5)[::-1], jpeg=82)


def paint(folder):
    knit(folder)
    u, v, fine, cloud = grain(192, 1024)
    height, shade = 0.5 * cloud + 0.05 * fine, 0.95 + 0.02 * cloud + 0.015 * fine
    sew(u, v, [(False, 0.075, 0, 1), (False, 0.785, 0, 1)], height, shade, 0.008)
    color = shade[..., None] * np.array([0.97, 0.36, 0.07])
    for at in (0.285, 0.715):
        band = (abs(v - at) < 0.022) & (u < 0.90)
        color[band] = (0.90 + 0.05 * (np.sin(u[band] * 400) * np.sin(v[band] * 400) > 0))[:, None] * np.array([1.0, 1.0, 0.98])
    cells(color, u, [0.13, 0.14, 0.16], [0.9, 0.9, 0.88])
    finish(folder, "vest", color, height)
    u, v, fine, cloud = grain(512, 512)
    height, shade = 0.35 * cloud + 0.10 * np.sin(u * 2 * np.pi * 128) * np.sin(v * 2 * np.pi * 128), 0.96 + 0.02 * cloud + 0.012 * fine
    sew(u, v, [(True, 0.20, 0, 0.9), (True, 0.66, 0, 0.9), (False, 0.19, 0, 1), (False, 0.69, 0, 1)], height, shade)
    line = (abs(v - 0.80) < 0.007) & (u < 0.90)
    shade[line] = 0.34 + 0.12 * (np.sin(u[line] * 900) > 0)
    color = np.repeat(shade[..., None], 3, 2)
    cells(color, u, [0.20, 0.20, 0.21], [0.95, 0.95, 0.95])
    finish(folder, "pack", color, height)
