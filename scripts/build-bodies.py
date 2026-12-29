#!/usr/bin/env python3
"""Build the skinned adult and child in Luchina/Resources/Bodies.

    git clone --depth 1 --branch v0.6.2 https://github.com/naver/anny.git /some/folder/anny
    ./scripts/build-bodies.py /some/folder/anny

Only the CC0 1.0 files in src/anny/data/mpfb2 and src/anny/data/faceunits01 are read. Clothes, hair, shoes and shapes are made here.
Requires numpy and the USD tools of macOS (usdcat, usdzip, usdchecker).
Units are meters, Y is up, the figure faces +Z and its left side is +X.
"""
import argparse
import gzip
import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np

REVISION = "8f35dc2df1c4062fd2fae86734f9705de50c0c2b"
OUTPUT = Path(__file__).resolve().parent.parent / "Luchina/Resources/Bodies"
# Age and height positions on the MakeHuman scales for an average person, for the male and the female half of the mix.
FIGURES = {
    "adult": {"age": 0.779, "height": {"male": 0.391, "female": 0.347}},
    "child": {"age": 0.301, "height": {"male": 0.340, "female": 0.381}},
}
AGES = ["newborn", "baby", "child", "young", "old"]
# The face moves with the head. These joints of the source rig join their parent.
MERGED = ("breast", "jaw", "levator", "oculi", "orbicularis", "oris", "risorius", "special", "temporalis", "tongue")
SOLE = 0.018
MATERIALS = {
    "Skin": (0.72, 0.50, 0.40), "SkinUnderShirt": (0.72, 0.50, 0.40), "Lips": (0.62, 0.34, 0.30), "Nails": (0.80, 0.60, 0.52), "Eyes": (0.93, 0.92, 0.90),
    "Iris": (0.24, 0.15, 0.09), "Pupil": (0.02, 0.02, 0.02), "Hair": (0.12, 0.08, 0.06), "Shirt": (0.16, 0.36, 0.60),
    "Trousers": (0.16, 0.19, 0.25), "Shoes": (0.10, 0.12, 0.16),
}


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-15)


def ramp(x, start, end):
    t = np.clip((x - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


def turn(axis, angle):
    x, y, z = unit(np.array(axis, float))
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def triangles(faces):
    return np.array([t for f in faces for t in ([f] if len(f) == 3 else [[f[0], f[1], f[2]], [f[0], f[2], f[3]]])])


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

    def grow(self, mask, rings=1):
        for _ in range(rings):
            mask = mask | (np.bincount(self.a, mask[self.b], self.count) > 0)
        return mask


class Source:
    """The neutral MakeHuman mesh, blended to an age and height, with the joints of the default rig."""

    def __init__(self, root, figure):
        data = root / "src/anny/data/mpfb2"
        vertices, uvs, groups, group = [], [], {}, None
        for line in (data / "3dobjs/base.obj").read_text().splitlines():
            p = line.split()
            if not p:
                continue
            if p[0] == "v":
                vertices.append([float(x) for x in p[1:4]])
            elif p[0] == "vt":
                uvs.append([float(x) for x in p[1:3]])
            elif p[0] == "g":
                group = p[1]
            elif p[0] == "f":
                groups.setdefault(group, []).append([[int(x) - 1 for x in q.split("/")[:2]] for q in p[1:]])
        vertices = np.array(vertices)
        for name, weight in self.targets(figure).items():
            path = data / f"targets/macrodetails/{name}.target.gz"
            if not path.exists():
                # The source has no proportion shapes for babies.
                assert name.startswith("proportions/") and "-baby-" in name, name
                continue
            for line in gzip.decompress(path.read_bytes()).decode().splitlines():
                p = line.split()
                if len(p) == 4 and p[0][0] != "#":
                    vertices[int(p[0])] += weight * np.array(p[1:], float)
        vertices *= 0.1
        blink = np.zeros_like(vertices)
        for side in ("Left", "Right"):
            for line in (data.parent / f"faceunits01/targets/faceunits/eyeBlink{side}.target").read_text().splitlines():
                p = line.split()
                if len(p) == 4 and p[0][0] != "#":
                    blink[int(p[0])] += 0.1 * np.array(p[1:], float)
        rig = json.loads((data / "rigs/standard/rig.default.json").read_text())
        rig = rig.get("bones", rig)
        self.heads = {name: self.joint(bone["head"], vertices, groups) for name, bone in rig.items()}
        self.names = []

        def visit(name):
            if not name.startswith(MERGED):
                self.names.append(name)
            for child in rig:
                if rig[child]["parent"] == name:
                    visit(child)
        visit("root")
        self.index = {name: i for i, name in enumerate(self.names)}

        def owner(name):
            while name not in self.index:
                name = rig[name]["parent"]
            return self.index[name]
        self.parents = [-1] + [owner(rig[name]["parent"]) for name in self.names[1:]]
        self.joints = np.array([self.heads[name] for name in self.names])

        def moves_with_jaw(name):
            while name and name != "jaw":
                name = rig[name]["parent"]
            return name == "jaw"
        weights = json.loads((data / "rigs/standard/weights.default.json").read_text())
        weights = weights.get("weights", weights)
        dense, jaw = np.zeros((len(vertices), len(self.names))), np.zeros(len(vertices))
        for name, entries in weights.items():
            if name not in rig:
                continue
            for vertex, value in entries:
                dense[int(vertex), owner(name)] += value
                if moves_with_jaw(name):
                    jaw[int(vertex)] += value
        faces = [f for key in ("body", "helper-l-eye", "helper-r-eye") for f in groups[key]]
        used = sorted({corner[0] for f in faces for corner in f})
        renumber = {v: i for i, v in enumerate(used)}
        self.points, self.blink = vertices[used], blink[used]
        self.faces = [[renumber[c[0]] for c in f] for f in faces]
        uvs = np.array(uvs)
        self.uvs = [[uvs[c[1]] for c in f] for f in faces]
        self.weights = dense[used] / dense[used].sum(1, keepdims=True)
        self.jaw = jaw[used].clip(0, 1)
        self.is_eye = np.zeros(len(used), bool)
        for key in ("helper-l-eye", "helper-r-eye"):
            self.is_eye[[renumber[c[0]] for f in groups[key] for c in f]] = True

    @staticmethod
    def joint(head, vertices, groups):
        if head["strategy"] == "VERTEX":
            return vertices[head["vertex_index"]]
        if head["strategy"] == "MEAN":
            return vertices[head["vertex_indices"]].mean(0)
        cube = sorted({c[0] for f in groups[head["cube_name"]] for c in f})
        return vertices[cube].mean(0)

    @staticmethod
    def targets(figure):
        x = (figure["age"] + 1 / 3) * 3
        young = int(x)
        out = {}
        for sex, height in figure["height"].items():
            for age, share in ((AGES[young], 1 - (x - young)), (AGES[young + 1], x - young)):
                body = f"{sex}-{age}-averagemuscle-averageweight"
                out[f"universal-{body}"] = 0.5 * share
                out[f"height/{body}-minheight"] = 0.5 * share * (1 - height)
                out[f"height/{body}-maxheight"] = 0.5 * share * height
                for race in ("african", "asian", "caucasian"):
                    out[f"{race}-{sex}-{age}"] = share / 6
                for proportion in ("idealproportions", "uncommonproportions"):
                    out[f"proportions/{body}-{proportion}"] = 0.25 * share
        return out


class Part:
    """One mesh. The deltas are the shapes that change it."""

    def __init__(self, name, points, faces, weights, deltas, labels=None):
        self.name, self.points, self.faces, self.weights = name, points, faces, weights
        self.deltas = {k: d for k, d in deltas.items() if np.abs(d).max() > 1e-4}
        self.labels = labels
        self.triangles = triangles(faces)


class Body:
    def __init__(self, source):
        s = self.source = source
        self.faces = s.faces
        self.tri = triangles(s.faces)
        self.smooth = Smoother(s.faces, len(s.points))
        shift = np.array([0, SOLE - s.points[:, 1].min(), -self.middle_of_feet()])
        self.points, self.joints = s.points + shift, s.joints + shift
        self.jaw_joint = s.heads["jaw"] + shift
        self.height = np.ptp(self.points[:, 1])
        self.scale = self.height / 1.66
        self.main = np.array(s.names)[s.weights.argmax(1)]
        self.arm = np.array([m.startswith(("upperarm", "lowerarm", "wrist", "finger", "metacarpal")) for m in self.main])
        self.foot = np.array([m.startswith(("foot", "toe")) for m in self.main])
        self.flatten_chest()
        self.soften_shoulders()
        self.normal = normals(self.points, self.tri)
        self.deltas, self.controls = {}, {}

    def flatten_chest(self):
        """Give the chest a plain surface, as on a training manikin. The pads of a defibrillator go here."""
        x, k = self.points.copy(), self.scale
        low, high = self.at("spine02")[1] - 0.03 * k, self.at("neck01")[1] - 0.05 * k
        amount = ramp(x[:, 1], low, low + 0.11 * k) * (1 - ramp(x[:, 1], high - 0.08 * k, high))
        amount *= (1 - ramp(abs(x[:, 0]), 0.125 * k, 0.16 * k)) * ramp(x[:, 2], -0.05 * k, 0) * ~self.arm * ~self.source.is_eye

        def terms(p):
            u, v = p[:, 0] ** 2, p[:, 1] - low
            return np.stack([np.ones(len(p)), u, v, v * v, v**3, u * v], 1)
        # The middle and the edges of the chest give the shape of the ribs.
        ribs = (amount > 0.05) & ((abs(x[:, 0]) < 0.025 * k) | (amount < 0.5))
        surface = np.linalg.lstsq(terms(x[ribs]), x[ribs, 2], rcond=None)[0]
        start = x.copy()
        for _ in range(300):
            x[:, :2] += 0.9 * amount[:, None] * (self.smooth(x) - x)[:, :2]
        x[:, 2] = start[:, 2] + amount * (terms(x) @ surface - start[:, 2])
        for _ in range(10):
            x += 0.5 * amount[:, None] * (self.smooth(x) - x)
        self.points = x

    def soften_shoulders(self):
        """Spread the pull of the upper arm. The rig stops it abruptly at the neck, which tears the collar of a shirt."""
        s, x = self.source, self.points
        for side in "LR":
            shoulder, girdle = self.at(f"upperarm01.{side}"), s.index[f"clavicle.{side}"]
            arm = [i for i, n in enumerate(s.names) if n.startswith("upperarm") and n.endswith(side)]
            # Near the neck, the skin follows the collarbone instead of the arm.
            share = x[:, 0] / shoulder[0]
            moved = s.weights[:, arm] * (1 - ramp(share, 0.45, 0.85))[:, None] * (share > 0)[:, None]
            s.weights[:, arm] -= moved
            s.weights[:, girdle] += moved.sum(1)
            near = np.exp(-((np.linalg.norm(x - shoulder, axis=1) / (0.15 * self.scale)) ** 4))[:, None]
            for _ in range(12):
                s.weights += 0.6 * near * (self.smooth(s.weights) - s.weights)
        s.weights /= s.weights.sum(1, keepdims=True)

    def middle_of_feet(self):
        s = self.source
        z = s.points[s.points[:, 1] < s.points[:, 1].min() + 0.03, 2]
        return (z.min() + z.max()) / 2

    def at(self, name):
        return self.joints[self.source.index[name]]

    # Pose helpers

    def pose(self, turns):
        """Global matrices for local rotations around the joints. The rest rotations are zero."""
        s, out = self.source, np.zeros((len(self.joints), 4, 4))
        for i, parent in enumerate(s.parents):
            local = np.eye(4)
            local[:3, :3] = turns.get(s.names[i], np.eye(3))
            local[:3, 3] = self.joints[i] - (self.joints[parent] if parent >= 0 else 0)
            out[i] = local if parent < 0 else out[parent] @ local
        move = out.copy()
        move[:, :3, 3] -= np.einsum("jab,jb->ja", out[:, :3, :3], self.joints)
        return move

    @staticmethod
    def skin(points, weights, move):
        blend = np.einsum("vj,jab->vab", weights, move)
        return np.einsum("vab,vb->va", blend[:, :3, :3], points) + blend[:, :3, 3], blend[:, :3, :3]

    # Shapes

    def frames(self, x):
        normal = normals(x, self.tri)
        tangent = x[self.smooth.first] - x
        tangent = unit(tangent - (tangent * normal).sum(1, keepdims=True) * normal)
        return np.stack([tangent, normal, np.cross(tangent, normal)], 2)

    def correction(self, mask, turns, passes=24):
        """Keep the surface detail of the rest pose on a smoothed bent surface."""
        four = top_four(self.source.weights)[2]
        mask = mask[:, None].clip(0, 1)

        def relax(x):
            for _ in range(passes):
                x = x + 0.6 * mask * (self.smooth(x) - x)
            return x
        move = self.pose(turns)
        full, _ = self.skin(self.points, self.source.weights, move)
        posed, blend = self.skin(self.points, four, move)
        flat, bent = relax(self.points), relax(full)
        detail = np.einsum("vab,va->vb", self.frames(flat), self.points - flat)
        wanted = full + mask * (bent + np.einsum("vab,vb->va", self.frames(bent), detail) - full)
        return np.linalg.solve(blend, (wanted - posed)[:, :, None])[:, :, 0] * mask

    def bend(self, name, joint, bones, axis, degrees, mask):
        """Add a correction for one bent joint and the angles that control it."""
        chain = [i for i, n in enumerate(self.source.names) if n.startswith(bones) and n.endswith(joint[-2:])
                 or n.startswith(bones) and not n.endswith((".L", ".R"))]
        mask = mask * self.source.weights[:, chain].sum(1)
        full = self.correction(mask, {joint: turn(axis, np.radians(degrees))})
        self.deltas[name] = full
        curve = [[0.0, 0.0]]
        for share in (0.25, 0.5, 0.75):
            part = self.correction(mask, {joint: turn(axis, np.radians(degrees * share))})
            curve.append([degrees * share, round(float(np.clip((part * full).sum() / (full * full).sum(), 0, 1)), 3)])
        self.controls[name] = {"joint": joint, "axis": [round(float(a), 5) for a in unit(np.array(axis, float))],
                               "zeroDegrees": 0, "oneDegrees": degrees, "curve": [*curve, [float(degrees), 1.0]]}

    def add_shapes(self):
        x = self.points
        for side in "LR":
            hip, knee, ankle = (self.at(f"{n}.{side}") for n in ("upperleg01", "lowerleg01", "foot"))
            shoulder, elbow, wrist = (self.at(f"{n}.{side}") for n in ("upperarm01", "lowerarm01", "wrist"))
            shin, forearm = np.linalg.norm(ankle - knee), np.linalg.norm(wrist - elbow)

            def along(center, end, reach):
                return 1.25 * np.exp(-(((x - center) @ unit(end - center) / reach) ** 4))

            def around(center, reach):
                return 1.25 * np.exp(-((np.linalg.norm(x - center, axis=1) / reach) ** 4))
            # Keep the kneecap at the front.
            front = 1 - 0.6 * ramp(x[:, 2] - knee[2], -0.03 * self.scale, 0.05 * self.scale)
            self.bend(f"KneeFlex{side}", f"lowerleg01.{side}", ("upperleg", "lowerleg"), [1, 0, 0], 120,
                      along(knee, ankle, 0.34 * shin) * front)
            self.bend(f"ElbowFlex{side}", f"lowerarm01.{side}", ("upperarm", "lowerarm"), np.cross(elbow - shoulder, wrist - elbow), 100,
                      along(elbow, wrist, 0.3 * forearm))
            self.bend(f"HipFlex{side}", f"upperleg01.{side}", ("upperleg", "pelvis", "root", "spine05"), [-1, 0, 0], 100,
                      around(hip, 0.17 * self.scale))
            # The arm rises to the front, as it does for chest compressions.
            self.bend(f"ShoulderRaise{side}", f"upperarm01.{side}", ("upperarm", "shoulder", "clavicle", "spine01", "spine02"),
                      np.cross(elbow - shoulder, [0, 0, 1]), 80, around(shoulder, 0.13 * self.scale))
        self.add_chest()
        self.add_mouth()
        self.deltas["EyesClosed"] = self.source.blink * ~self.source.is_eye[:, None]

    def add_chest(self):
        """The press of the compressions and the rise of a rescue breath. Both change only the front."""
        x, k = self.points, self.scale
        # The middle of the lower half of the breastbone.
        y = self.at("neck01")[1] - 0.21 * k
        line = (abs(x[:, 0]) < 0.02 * k) & (abs(x[:, 1] - y) < 0.02 * k) & (x[:, 2] > 0) & ~self.arm
        center = np.array([0, y, x[line, 2].max()])
        front = ramp(x[:, 2], center[2] - 0.13 * k, center[2] - 0.05 * k) * ~self.arm

        def field(wide, high, flat):
            offset = (x[:, :2] - center[:2]) / [wide * k, high * k]
            return (1 - ramp(np.linalg.norm(offset, axis=1), flat, 1)) * front
        depth = 0.055 if self.height > 1.4 else 0.05
        self.deltas["ChestPress"] = field(0.13, 0.13, 0.22)[:, None] * [0, 0, -depth]
        self.deltas["ChestRise"] = field(0.16, 0.17, 0.3)[:, None] * [0, 0.004 * k, 0.015 * k]
        self.press = {"center": [round(float(c), 5) for c in center], "depth": depth}

    def add_mouth(self):
        opened = (self.points - self.jaw_joint) @ turn([1, 0, 0], np.radians(16)).T + self.jaw_joint
        self.deltas["MouthOpen"] = self.source.jaw[:, None] * (opened - self.points)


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


class Wardrobe:
    """Clothes from the body surface. Each piece is a separate mesh, so the app can hide it."""

    def __init__(self, body):
        self.body = b = body
        self.points = b.points
        hip, neck = b.at("upperleg01.L")[1], b.at("neck01")[1]
        self.waist = hip + 0.30 * (b.at("spine01")[1] - hip)
        self.neck = neck - 0.004 * b.scale
        self.sleeve = np.zeros(len(b.points))
        for side in "LR":
            start, end = b.at(f"upperarm01.{side}"), b.at(f"lowerarm01.{side}")
            mine = b.arm & (np.sign(b.points[:, 0]) == np.sign(start[0]))
            self.sleeve[mine] = ((b.points[mine] - start) @ (end - start)) / ((end - start) @ (end - start))
        self.ankle = b.at("foot.L")[1]
        self.covered = self.smooth_cover()

    def smooth_cover(self):
        """A smooth surface over the trunk and legs, without the small shapes of the body."""
        b, x = self.body, self.points
        cover = ~b.source.is_eye & (x[:, 1] < self.neck) & (x[:, 1] > self.ankle) & ~(b.arm & (self.sleeve > 0.8)) & ~b.foot
        hip = b.at("upperleg01.L")[1]
        trunk = cover & (x[:, 1] > hip + 0.5 * (self.neck - hip)) & (abs(x[:, 0]) > 0.03 * b.scale) & (abs(x[:, 0]) < 0.14 * b.scale)
        front = x[np.where(trunk)[0][x[trunk, 2].argmax()]]

        def near(center, radius):
            return np.exp(-(((x - center) / (np.array(radius) * b.scale)) ** 2).sum(1))
        flat = near([0, hip - 0.09 * b.scale, 0.04 * b.scale], [0.09, 0.1, 0.16])
        for sign in (-1, 1):
            flat += 3 * near([sign * abs(front[0]), front[1], front[2]], [0.075, 0.075, 0.09])
        flat = np.where(flat < 0.3, 0, flat.clip(0, 1)) * cover
        for step in range(500):
            amount = 0.4 * cover if step < 20 else 0.9 * flat
            x = x + amount[:, None] * (b.smooth(x) - x)
        return x

    def shell(self, name, mask, gap, edge=None):
        """Copy the masked faces outside the body and turn the open edges back to the skin."""
        b = self.body
        # With an exact edge, `edge` has the points of the faces that cross it. Without one, the hem is made level.
        level = edge is None
        faces = trim([f for f in b.faces if mask[f].all()]) if level else self.crossed(mask, edge)
        used = np.unique(np.concatenate(faces))
        renumber = {v: i for i, v in enumerate(used)}
        faces = [[renumber[v] for v in f] for f in faces]
        border = open_edges(faces)
        line = np.zeros(len(used), bool)
        line[np.array(border).ravel()] = True
        base, normal = (self.points if level else edge)[used], b.normal[used]
        x = (self.covered if level else edge)[used].copy()
        # Straighten each hem along its own line.
        near = [[] for _ in used]
        for p, q in border:
            near[p].append(q)
            near[q].append(p)
        for _ in range(60 if level else 2):
            y = x.copy()
            for i in np.nonzero(line)[0]:
                y[i] = 0.5 * x[i] + 0.5 * x[near[i]].mean(0)
            # Level the height of the hem. Keep its outline, which would shrink.
            x += (y - x) * ([0.1, 1, 0.1] if level else 1)
        # Let the cloth settle: relax it, then push it out of the body.
        gap, relax = np.broadcast_to(gap, len(b.points))[used], Smoother(faces, len(used))
        x += normals(x, triangles(faces)) * gap[:, None]
        for _ in range(40):
            x += np.where(line, 0, 0.5)[:, None] * (relax(x) - x)
            short = gap * 0.8 - ((x - base) * normal).sum(1)
            x += normal * short.clip(0)[:, None]
        for _ in range(3):
            x += np.where(line, 0, 0.5)[:, None] * (relax(x) - x)
        if name == "Shirt":
            # Hands rest on the breastbone, so the cloth is close to the skin there.
            away = np.linalg.norm(base - b.press["center"], axis=1) / b.scale
            tight = (1 - ramp(away, 0.10, 0.17))[:, None] * (normal[:, 2:] > 0)
            x += tight * (base + normal * 0.0045 - x)
        # Close the space between the hem and the skin.
        ring = {v: len(used) + i for i, v in enumerate(np.nonzero(line)[0])}
        inner = np.array([base[v] - normal[v] * 0.002 for v in ring])
        faces += [[q, p, ring[p], ring[q]] for p, q in border]
        origin = np.r_[used, used[list(ring)]]
        return Part(name, np.r_[x, inner], faces, b.source.weights[origin], {k: d[origin] for k, d in b.deltas.items()})

    def shirt_area(self):
        x = self.points
        mask = (x[:, 1] < self.neck) & (x[:, 1] > self.waist - 0.075 * self.body.scale) & ~self.body.source.is_eye
        return mask & (~self.body.arm | (self.sleeve < 0.62))

    def shirt(self):
        return self.shell("Shirt", self.shirt_area(), 0.010 * self.body.scale)

    def legs(self, inset=0.0):
        x = self.points
        return ~self.body.arm & (x[:, 1] < self.waist - inset) & (x[:, 1] > self.ankle + 0.012 + inset)

    def trousers(self):
        b = self.body
        # The legs are wider at the ankle, over the top of the shoes.
        knee = b.at("lowerleg01.L")[1]
        gap = 0.006 + 0.006 * ramp(b.points[:, 1], self.waist, knee) + 0.012 * ramp(b.points[:, 1], knee, self.ankle)
        return self.shell("Trousers", self.legs(), gap * b.scale)

    def crossed(self, mask, edge):
        """The faces inside the edge and the cut parts of the faces that cross it."""
        faces = [[v for v in f if np.isfinite(edge[v, 0])] for f in self.body.faces if mask[f].any()]
        return [f for f in faces if len(f) > 2]

    def hair(self):
        """Short hair: a thick shell over the scalp and two thin eyebrows."""
        b, k = self.body, self.body.scale
        eye = b.at("eye.L")
        head = np.array([m in ("head", "neck03", "neck02") for m in b.main]) & ~b.source.is_eye
        x = b.points - [0, eye[1], (b.points[head, 2].max() + b.points[head, 2].min()) / 2]
        around = np.degrees(np.arctan2(abs(x[:, 0]), x[:, 2]))
        line = np.interp(around, [0, 25, 45, 62, 74, 86, 90, 118, 124, 180],
                         [0.068, 0.066, 0.056, 0.030, -0.004, -0.012, 0.022, 0.022, -0.050, -0.072]) * k
        rise = x[:, 1] - line
        mask = head & (rise > 0)
        gap = (0.003 + 0.011 * ramp(rise, 0, 0.05 * k)) * k
        # Move the points outside the hairline onto it, along the edges that cross it.
        edge = np.full_like(b.points, np.nan)
        edge[mask] = b.points[mask]
        total, count = np.zeros_like(edge), np.zeros(len(edge))
        cross = mask[b.smooth.b] & ~mask[b.smooth.a] & head[b.smooth.a]
        out, into = b.smooth.a[cross], b.smooth.b[cross]
        share = rise[out] / (rise[out] - rise[into])
        np.add.at(total, out, b.points[out] + share[:, None] * (b.points[into] - b.points[out]))
        np.add.at(count, out, 1)
        edge[count > 0] = total[count > 0] / count[count > 0][:, None]
        shell = self.shell("Hair", mask, gap, edge)
        points, faces, weights = shell.points, list(shell.faces), shell.weights
        for sign in (-1, 1):
            strip, count = [], 9
            for i, t in enumerate(np.linspace(0, 1, count)):
                across = sign * (0.013 + 0.036 * t) * k
                up = eye[1] + (0.021 + 0.010 * np.sin(np.pi * (0.15 + 0.62 * t)) - 0.004 * t) * k
                half = 0.0038 * k * (0.55 + 0.45 * np.sin(np.pi * min(1, 0.25 + t * 0.6))) * (1 - 0.75 * t**3)
                strip += [self.on_face(across, up + half), self.on_face(across, up - half)]
                if i:
                    j = len(points) + 2 * i
                    quad = [j - 2, j - 1, j + 1, j]
                    faces.append(quad if sign > 0 else quad[::-1])
            points = np.r_[points, strip]
        extra = np.zeros((len(points) - len(weights), weights.shape[1]))
        extra[:, b.source.index["head"]] = 1
        return Part("Hair", points, faces, np.r_[weights, extra], {})

    def on_face(self, x, y):
        """The point just in front of the face at this place."""
        p, q, r = (self.points[self.body.tri[:, i]] for i in range(3))
        area = (q[:, 0] - p[:, 0]) * (r[:, 1] - p[:, 1]) - (r[:, 0] - p[:, 0]) * (q[:, 1] - p[:, 1])
        area = np.where(abs(area) < 1e-14, np.inf, area)
        v = ((x - p[:, 0]) * (r[:, 1] - p[:, 1]) - (r[:, 0] - p[:, 0]) * (y - p[:, 1])) / area
        w = ((q[:, 0] - p[:, 0]) * (y - p[:, 1]) - (x - p[:, 0]) * (q[:, 1] - p[:, 1])) / area
        hit = (v >= 0) & (w >= 0) & (v + w <= 1) & np.isfinite(area)
        return np.array([x, y, (p + v[:, None] * (q - p) + w[:, None] * (r - p))[hit, 2].max() + 0.0022])

    def shoe(self, side):
        """Stack smooth outlines of the foot from the sole to the ankle."""
        b = self.body
        chosen = np.array([m.endswith("." + side) and m.startswith(("foot", "toe", "lowerleg")) for m in b.main])
        top = self.ankle + 0.035 * b.scale
        chosen &= b.points[:, 1] < top + 0.03 * b.scale
        foot, count = b.points[chosen], 32
        angles = np.arange(count) * 2 * np.pi / count
        ways = np.stack([np.cos(angles), np.sin(angles)], 1)
        spine = np.array([self.body.at(f"foot.{side}")[0], self.body.at(f"foot.{side}")[2]])
        levels = np.r_[SOLE + np.array([0.004, 0.014, 0.026, 0.036, 0.046, 0.056, 0.068, 0.082]) * b.scale]
        levels = np.r_[levels[levels < top - 0.02], np.linspace(top - 0.02, top, 3)]
        rings, gap = [], 0.006 * b.scale
        for y in levels:
            slab = foot[foot[:, 1] >= y - 0.004][:, [0, 2]]
            slab = foot[(foot[:, 1] >= y - 0.004) & (foot[:, 1] < y + 0.03)][:, [0, 2]] if y > top - 0.03 else slab
            support = (slab @ ways.T).max(0) + gap
            rings.append(self.outline(support, ways, spine))
        rings = np.array(rings)
        for _ in range(3):
            rings[1:-1] = (rings[:-2] + 2 * rings[1:-1] + rings[2:]) / 4
        base = rings[0] + 0.004 * b.scale * unit(rings[0] - rings[0].mean(0))
        layers = [(0.0, base - 0.006 * unit(base - base.mean(0))), (0.004, base), (SOLE, base), (SOLE + 0.002, rings[0])]
        layers += list(zip(levels, rings))
        layers += [(top - 0.004, rings[-1] - 0.007 * unit(rings[-1] - rings[-1].mean(0)))]
        points = np.array([[p[0], y, p[1]] for y, ring in layers for p in ring])
        faces = []
        for r in range(len(layers) - 1):
            for i in range(count):
                j = (i + 1) % count
                faces.append([r * count + i, (r + 1) * count + i, (r + 1) * count + j, r * count + j])
        points = np.r_[points, [[base[:, 0].mean(), 0, base[:, 1].mean()]]]
        faces += [[len(points) - 1, i, (i + 1) % count] for i in range(count)]
        weights = np.zeros((len(points), len(self.body.joints)))
        ix = b.source.index
        toe, ankle = b.at(f"toe2-1.{side}")[2], b.at(f"foot.{side}")[1]
        bend = ramp(points[:, 2], toe - 0.02 * b.scale, toe + 0.025 * b.scale)
        shin = 0.5 * ramp(points[:, 1], ankle - 0.01, top)
        weights[:, ix[f"toe2-1.{side}"]] = bend
        weights[:, ix[f"lowerleg02.{side}"]] = shin * (1 - bend)
        weights[:, ix[f"foot.{side}"]] = (1 - shin) * (1 - bend)
        return points, faces, weights

    @staticmethod
    def outline(support, ways, center):
        """Points of a convex outline along rays from the center."""
        limit = support - ways @ center
        hits = ways @ ways.T
        distance = np.where(hits > 1e-6, limit[None] / np.where(hits > 1e-6, hits, 1), np.inf).min(1)
        distance = (np.roll(distance, 1) + 2 * distance + np.roll(distance, -1)) / 4
        return center + ways * distance[:, None]

    def shoes(self):
        left, right = self.shoe("L"), self.shoe("R")
        faces = left[1] + [[v + len(left[0]) for v in f] for f in right[1]]
        return Part("Shoes", np.r_[left[0], right[0]], faces, np.r_[left[2], right[2]], {})


def label_faces(body):
    """Name the material of each body face."""
    s, x = body.source, body.points
    eye = np.array([s.is_eye[f].all() for f in s.faces])
    uv = np.array([np.mean(c, 0) for c in s.uvs])
    labels = np.where(eye, "Eyes", "Skin").astype(object)
    center = np.array([x[f].mean(0) for f in s.faces])
    for side in "LR":
        pole = body.at(f"eye.{side}")
        mine = eye & (np.sign(center[:, 0]) == np.sign(pole[0]))
        ball = center[mine] - pole
        angle = np.degrees(np.arccos(np.clip(unit(ball)[:, 2], -1, 1)))
        labels[np.where(mine)[0][angle < 30]] = "Iris"
        labels[np.where(mine)[0][angle < 13]] = "Pupil"
    # The mouth cavity has its own area in the texture map. The lips are the rings of faces around it.
    cavity = ~eye & (uv[:, 0] > 0.75) & (uv[:, 1] < 0.145) & (center[:, 1] > body.at("neck01")[1])
    inside = np.zeros(len(x), bool)
    inside[np.unique(np.concatenate([s.faces[i] for i in np.nonzero(cavity)[0]]))] = True
    lips = body.smooth.grow(inside, 6)
    labels[[lips[f].all() and not e for f, e in zip(s.faces, eye)]] = "Lips"
    normal = np.array([body.normal[f].mean(0) for f in s.faces])
    for side in "LR":
        back = unit(np.cross(body.at(f"finger5-1.{side}") - body.at(f"finger2-1.{side}"),
                             body.at(f"finger3-1.{side}") - body.at(f"wrist.{side}")))
        back = -back if side == "L" else back
        for finger in "12345":
            start, before = body.at(f"finger{finger}-3.{side}"), body.at(f"finger{finger}-2.{side}")
            way = unit(start - before)
            mine = [i for i, f in enumerate(s.faces) if (body.main[f] == f"finger{finger}-3.{side}").all()]
            ahead = (center[mine] - start) @ way
            up = unit(back - way * (back @ way))
            if finger == "1":
                up = unit(back + 0.9 * unit(body.at(f"finger2-1.{side}") - body.at(f"finger5-1.{side}")))
                up = unit(up - way * (up @ way))
            nail = (ahead > 0.42 * ahead.max()) & (normal[mine] @ up > 0.72)
            labels[np.array(mine)[nail]] = "Nails"
    return labels


def assemble(body):
    s, wardrobe = body.source, Wardrobe(body)
    labels = label_faces(body)
    # The trousers and shoes stay on. Remove the skin below them, but keep all skin below the shirt.
    hidden = wardrobe.legs(0.03 * body.scale) | (body.points[:, 1] < wardrobe.ankle + 0.03 * body.scale) & ~body.arm
    hidden |= wardrobe.legs() & (body.points[:, 1] < wardrobe.ankle + 0.05 * body.scale)
    # The skin below the shirt has its own material. The app shows it only when it hides the shirt.
    area = wardrobe.shirt_area()
    cloth = trim([f for f in s.faces if area[f].all()])
    hem = body.points[np.unique(np.array(open_edges(cloth)))]
    below = np.zeros(len(body.points), bool)
    below[np.concatenate(cloth)] = True
    # The front of the collar is open, so a strip of skin is visible there. Elsewhere, the hem touches the skin and a strip would come through the folds.
    strip = (0.06 - 0.065 * ramp(abs(body.points[:, 0]), 0.03 * body.scale, 0.07 * body.scale)) * body.scale
    below[below] = [np.linalg.norm(hem - body.points[v], axis=1).min() > strip[v] for v in np.nonzero(below)[0]]
    for i, f in enumerate(s.faces):
        if labels[i] == "Skin" and below[f].all():
            labels[i] = "SkinUnderShirt"
    keep = [i for i, f in enumerate(s.faces) if not hidden[f].all()]
    used = np.unique(np.concatenate([s.faces[i] for i in keep]))
    renumber = {v: i for i, v in enumerate(used)}
    skin = Part("Skin", body.points[used], [[renumber[v] for v in s.faces[i]] for i in keep], s.weights[used],
                {k: d[used] for k, d in body.deltas.items()}, labels[keep])
    return [skin, wardrobe.shirt(), wardrobe.trousers(), wardrobe.shoes(), wardrobe.hair()]


# USD

def numbers(rows, digits=6):
    return "[" + ",".join("(" + ",".join(f"{c:.{digits}g}" for c in r) + ")" for r in rows) + "]"


def flat(values, digits=6):
    return "[" + ",".join(f"{v:.{digits}g}" if isinstance(v, float) else str(v) for v in np.asarray(values).ravel().tolist()) + "]"


def matrices(rows):
    return "[" + ",".join(f"((1,0,0,0),(0,1,0,0),(0,0,1,0),({x:.8g},{y:.8g},{z:.8g},1))" for x, y, z in rows) + "]"


def merge(parts):
    """RealityKit reads the shapes of only one mesh in a figure, so join the parts and keep their materials."""
    first = np.cumsum([0] + [len(p.points) for p in parts])
    deltas = {n: np.concatenate([p.deltas.get(n, np.zeros_like(p.points)) for p in parts]) for p in parts for n in p.deltas}
    labels = np.concatenate([p.labels if p.labels is not None else np.full(len(p.faces), p.name, object) for p in parts])
    return Part("Figure", np.concatenate([p.points for p in parts]), [[v + k for v in f] for p, k in zip(parts, first) for f in p.faces],
                np.concatenate([p.weights for p in parts]), deltas, labels)


def mesh(part):
    order, values, _ = top_four(part.weights)
    normal = normals(part.points, part.triangles)
    subsets, shapes = "", ""
    for label in sorted(set(part.labels)):
        chosen = [i for i, x in enumerate(part.labels) if x == label]
        subsets += (f'  def GeomSubset "{label}" (prepend apiSchemas=["MaterialBindingAPI"]) {{\n'
                    f'   uniform token elementType="face"\n   uniform token familyName="materialBind"\n'
                    f"   int[] indices={flat(chosen)}\n   rel material:binding = </Body/Materials/{label}>\n  }}\n")
    if part.deltas:
        names = list(part.deltas)
        shapes += "  uniform token[] skel:blendShapes=[" + ",".join(f'"{n}"' for n in names) + "]\n"
        shapes += "  rel skel:blendShapeTargets=[" + ",".join(f"</Body/{part.name}/{n}>" for n in names) + "]\n"
        for name, delta in part.deltas.items():
            moved = np.nonzero(np.linalg.norm(delta, axis=1) > 2e-5)[0]
            change = normals(part.points + delta, part.triangles) - normal
            shapes += (f'  def BlendShape "{name}" {{\n   uniform vector3f[] offsets={numbers(delta[moved])}\n'
                       f"   uniform vector3f[] normalOffsets={numbers(change[moved], 4)}\n   uniform int[] pointIndices={flat(moved)}\n  }}\n")
    low, high = part.points.min(0) - 0.6, part.points.max(0) + 0.6
    return (f' def Mesh "{part.name}" (prepend apiSchemas=["SkelBindingAPI","MaterialBindingAPI"]) {{\n'
            f'  uniform token subdivisionScheme="none"\n  float3[] extent={numbers([low, high])}\n'
            f'  uniform token subsetFamily:materialBind:familyType="partition"\n'
            f"  int[] faceVertexCounts={flat([len(f) for f in part.faces])}\n"
            f"  int[] faceVertexIndices={flat(np.concatenate(part.faces))}\n"
            f'  point3f[] points={numbers(part.points)}\n  normal3f[] normals={numbers(normal, 4)} (interpolation="vertex")\n'
            f"  matrix4d primvars:skel:geomBindTransform=((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1))\n"
            f'  int[] primvars:skel:jointIndices={flat(order)} (elementSize=4; interpolation="vertex")\n'
            f'  float[] primvars:skel:jointWeights={flat(values, 5)} (elementSize=4; interpolation="vertex")\n'
            f"  rel skel:skeleton=</Body/Rig>\n{shapes}{subsets} }}\n")


def paths(source):
    out = []
    for i, parent in enumerate(source.parents):
        out.append((out[parent] + "/" if parent >= 0 else "") + source.names[i].replace(".", "_"))
    return out


def scene(body, part):
    s = body.source
    joints = "[" + ",".join(f'"{p}"' for p in paths(s)) + "]"
    local = np.array([j - (body.joints[p] if p >= 0 else 0) for j, p in zip(body.joints, s.parents)])
    colors = "".join(
        f'  def Material "{name}" {{\n   token outputs:surface.connect = </Body/Materials/{name}/Surface.outputs:surface>\n'
        f'   def Shader "Surface" {{\n    uniform token info:id="UsdPreviewSurface"\n    color3f inputs:diffuseColor={color}\n'
        f"    float inputs:roughness={0.25 if name in ('Eyes', 'Iris', 'Pupil') else 0.7}\n    token outputs:surface\n   }}\n  }}\n"
        for name, color in MATERIALS.items() if name in part.labels)
    shapes = list(part.deltas)
    weights = ""
    if shapes:
        weights = ("   uniform token[] blendShapes=[" + ",".join(f'"{n}"' for n in shapes) + "]\n"
                   f"   float[] blendShapeWeights={flat([0] * len(shapes))}\n")
    count = len(s.names)
    return (f'#usda 1.0\n(\n defaultPrim="Body"\n metersPerUnit=1\n upAxis="Y"\n)\n'
            f'def SkelRoot "Body" (prepend apiSchemas=["SkelBindingAPI"]) {{\n def Scope "Materials" {{\n{colors} }}\n'
            f' def Skeleton "Rig" (prepend apiSchemas=["SkelBindingAPI"]) {{\n  uniform token[] joints={joints}\n'
            f"  uniform matrix4d[] bindTransforms={matrices(body.joints)}\n  uniform matrix4d[] restTransforms={matrices(local)}\n"
            f'  rel skel:animationSource=</Body/Rig/Rest>\n  def SkelAnimation "Rest" {{\n   uniform token[] joints={joints}\n'
            f"   float3[] translations={numbers(local, 8)}\n   quatf[] rotations=[{','.join(['(1,0,0,0)'] * count)}]\n"
            f"   half3[] scales=[{','.join(['(1,1,1)'] * count)}]\n{weights}  }}\n }}\n" + mesh(part) + "}\n")


def record(body, parts):
    s = body.source
    joints = []
    for i, parent in enumerate(s.parents):
        move = body.joints[i] - (body.joints[parent] if parent >= 0 else 0)
        joints.append({"name": s.names[i].replace(".", "_"), "parent": parent,
                       "translation": [round(float(c), 6) for c in move], "rotation": [0, 0, 0, 1]})
    shapes = {n: c | {"joint": c["joint"].replace(".", "_")} for n, c in body.controls.items()}
    return {"chestPress": body.press, "source": f"https://github.com/naver/anny/tree/{REVISION}/src/anny/data", "license": "CC0-1.0",
            "height": round(float(body.height), 4), "triangles": sum(len(p.triangles) for p in parts), "shapes": shapes, "joints": joints}


def build(name, root):
    body = Body(Source(root, FIGURES[name]))
    body.add_shapes()
    parts = assemble(body)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        text, binary = Path(folder) / f"{name}.usda", Path(folder) / f"{name}.usdc"
        text.write_text(scene(body, merge(parts)))
        subprocess.run(["usdcat", text, "-o", binary], check=True)
        target = OUTPUT / f"{name}.usdz"
        target.unlink(missing_ok=True)
        subprocess.run(["usdzip", target, binary.name], check=True, cwd=folder, stdout=subprocess.DEVNULL)
    subprocess.run(["usdchecker", "--arkit", target], check=True)
    data = record(body, parts)
    assert len(data["joints"]) == 104 and data["triangles"] <= 30_000, data["triangles"]
    lines = json.dumps(data, indent=1)
    (OUTPUT / f"{name}.json").write_text(lines + "\n")
    print(name, data["height"], "m", data["triangles"], "triangles", {p.name: len(p.triangles) for p in parts},
          target.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Build the skinned bodies.")
    parser.add_argument("anny", type=Path, help="a checkout of github.com/naver/anny")
    parser.add_argument("figures", nargs="*", default=list(FIGURES))
    options = parser.parse_args()
    for figure in options.figures:
        build(figure, options.anny)
