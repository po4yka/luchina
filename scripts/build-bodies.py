#!/usr/bin/env python3
"""Build the skinned adults and child in Luchina/Resources/Bodies.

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

from body_textures import Hair, Layout, cloth, ramp, read_mask, skin, unit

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
# People of one figure share its skeleton. Only the face, the hair, the soft shape of the body and the pictures differ.
# `face` is the MakeHuman mix of the head, `units` are Face Units expressions and `shape` are detail targets of MakeHuman.
CALM = {"mouthSmile": 0.60, "cheekSquint": 0.25, "browOuterUp": 0.15}
CLEAR = {"eyes/eye-bag-decr": 0.5, "mouth/mouth-angles-up": 0.6}
PEOPLE = {
    "adult": {"figure": "adult", "style": "grey", "hair": "grayHair", "skin": "skin", "iris": "gray", "units": CALM,
              "face": {"age": 0.92, "sex": {"male": 1, "female": 0}, "race": {"caucasian": 1}},
              "shape": CLEAR | {"head/head-square": 0.5, "head/head-fat-incr": 0.35, "chin/chin-width-incr": 0.6, "cheek/cheek-volume-incr": 0.4,
                                "eyes/eye-scale-incr": 0.4, "eyes/eye-corner2-up": 1.0, "eyes/eye-eyefold-angle-up": 1.0,
                                "nose/nose-width3-incr": 0.6, "nose/nose-point-width-incr": 0.5, "mouth/mouth-scale-horiz-incr": 0.35}},
    "helper": {"figure": "adult", "style": "bun", "hair": "chestnut", "skin": "helperSkin", "iris": "green", "units": CALM,
               "face": {"age": 0.667, "sex": {"male": 0, "female": 1}, "race": {"caucasian": 0.9, "asian": 0.1}},
               "shape": CLEAR | {"eyes/eye-scale-incr": 0.5, "eyes/eye-corner2-up": 0.3, "head/head-oval": 0.6, "chin/chin-width-decr": 0.5,
                                 "chin/chin-triangle": 0.3, "cheek/cheek-bones-incr": 0.3, "cheek/cheek-volume-incr": 0.2,
                                 "nose/nose-scale-vert-decr": 0.5, "nose/nose-scale-horiz-decr": 0.4, "nose/nose-point-up": 0.5,
                                 "nose/nose-width3-decr": 0.4, "mouth/mouth-upperlip-volume-incr": 0.5, "mouth/mouth-lowerlip-volume-incr": 0.5,
                                 "mouth/mouth-cupidsbow-incr": 0.4}},
    "second": {"figure": "adult", "style": "tousled", "hair": "darkHair", "skin": "helperSkin", "iris": "brown", "units": CALM,
               "face": {"age": 0.667, "sex": {"male": 1, "female": 0}, "race": {"caucasian": 0.9, "african": 0.1}},
               "shape": CLEAR | {"eyes/eye-scale-incr": 0.35, "head/head-invertedtriangular": 0.5, "head/head-fat-decr": 0.5,
                                 "chin/chin-height-incr": 0.5, "chin/chin-prominent-incr": 0.5, "cheek/cheek-bones-incr": 0.4,
                                 "nose/nose-scale-vert-incr": 0.35, "nose/nose-width1-decr": 0.4, "nose/nose-width2-decr": 0.5,
                                 "nose/nose-width3-decr": 0.5, "nose/nose-hump-incr": 0.35,
                                 "mouth/mouth-scale-horiz-decr": 0.2, "mouth/mouth-lowerlip-height-incr": 0.4}},
    "child": {"figure": "child", "style": "child", "hair": "chestnut", "skin": "skin", "iris": "brown", "units": CALM, "face": {},
              "shape": CLEAR | {"head/head-round": 0.3, "eyes/eye-scale-incr": 0.4}},
}
SOLE = 0.018
# The color and the pictures of each material. The app sets its own tones on the pictures.
MATERIALS = {
    "Skin": ((0.90, 0.68, 0.55), "skin"), "SkinUnderShirt": ((0.90, 0.68, 0.55), "skin"), "Eyes": ((1, 1, 1), "skin"),
    "Hair": ((0.23, 0.14, 0.10), "hair"), "Shirt": ((0.16, 0.36, 0.60), "cloth"), "Trousers": ((0.16, 0.19, 0.25), "cloth"),
    "Shoes": ((0.20, 0.24, 0.30), None), "Soles": ((0.93, 0.93, 0.92), None),
}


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


class Source:
    """The neutral MakeHuman mesh, blended to an age and height, with the joints of the default rig."""

    def __init__(self, root, figure, units=None, shape=None):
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
        for name, weight in (shape or {}).items():
            folder, target = name.split("/")
            pair = [f"{side}-{target}" for side in "lr"] if folder in ("eyes", "cheek") else [target]
            for one in pair:
                for line in gzip.decompress((data / f"targets/{folder}/{one}.target.gz").read_bytes()).decode().splitlines():
                    p = line.split()
                    if len(p) == 4 and p[0][0] != "#":
                        vertices[int(p[0])] += weight * np.array(p[1:], float)
        vertices *= 0.1
        def unit_shape(name):
            out = np.zeros_like(vertices)
            for line in (data.parent / f"faceunits01/targets/faceunits/{name}.target").read_text().splitlines():
                p = line.split()
                if len(p) == 4 and p[0][0] != "#":
                    out[int(p[0])] += 0.1 * np.array(p[1:], float)
            return out
        blink, lift = np.zeros_like(vertices), np.zeros_like(vertices)
        for side in ("Left", "Right"):
            blink += unit_shape(f"eyeBlink{side}")
            for name, weight in (units or {}).items():
                shape = weight * unit_shape(name + side)
                vertices += shape
                lift += shape * (name == "cheekSquint")
        # Closed eyes must close from the raised lower lids.
        blink -= lift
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
        mix = figure.get("sex", {"male": 0.5, "female": 0.5})
        for sex, height in figure["height"].items():
            for age, share in ((AGES[young], 1 - (x - young)), (AGES[young + 1], x - young)):
                body = f"{sex}-{age}-averagemuscle-averageweight"
                out[f"universal-{body}"] = mix[sex] * share
                out[f"height/{body}-minheight"] = mix[sex] * share * (1 - height)
                out[f"height/{body}-maxheight"] = mix[sex] * share * height
                for race, part in figure.get("race", dict.fromkeys(("african", "asian", "caucasian"), 1 / 3)).items():
                    out[f"{race}-{sex}-{age}"] = mix[sex] * share * part
                for proportion in ("idealproportions", "uncommonproportions"):
                    out[f"proportions/{body}-{proportion}"] = mix[sex] * 0.5 * share
        return out


class Part:
    """One mesh. The deltas are the shapes that change it."""

    def __init__(self, name, points, faces, uvs, weights, deltas, labels=None):
        self.name, self.points, self.faces, self.uvs, self.weights = name, points, faces, uvs, weights
        self.deltas = {k: d for k, d in deltas.items() if np.abs(d).max() > 1e-4}
        self.labels = labels
        self.triangles = triangles(faces)


class Body:
    def __init__(self, source, style=None, other=None):
        s = self.source = source
        self.blink, self.eyes, self.style = s.blink, {}, style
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
        head = np.array([m in ("head", "neck03", "neck02") for m in self.main]) & ~s.is_eye
        self.head_middle = (self.points[head, 2].max() + self.points[head, 2].min()) / 2
        self.flatten_chest()
        self.soften_shoulders()
        if other is not None:
            self.reshape_head(other)
        if style == "bun":
            self.take_figure(other)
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

    def reshape_head(self, other):
        """Take the head of another mix. Hands and rescue breaths touch the face of the patient, so the surface of the mouth, nose,
        chin and forehead stays there within 2 mm. It can slide along itself, which moves the corners of the mouth. The mouth of a
        helper keeps its depth, because it touches the mouth of the patient. The rest of the face of a helper is free."""
        s, k, patient = self.source, self.scale, self.style in ("grey", "child")
        head = np.array([m in ("head", "neck03", "neck02") or m.startswith("eye") for m in self.main]) | s.is_eye
        eyes = (self.at("eye.L") + self.at("eye.R")) / 2
        front = head & (self.points[:, 2] > eyes[2])
        away = np.linalg.norm((self.points - eyes - [0, -0.068 * k, 0.02 * k]) / [1.0, 1.3, 1.6], axis=1)
        touched = front & (away < 0.03 * k)
        size = np.ptp(self.points[head, 1]) / np.ptp(other.points[head, 1])
        shift = self.points[touched].mean(0) - size * other.points[touched].mean(0)
        amount = ramp(self.points[:, 1], self.at("head")[1] - 0.06 * k, self.at("head")[1] + 0.01 * k) * head
        delta = (size * other.points + shift - self.points) * amount[:, None]
        slide = 0.006
        if patient:
            # Only the corners of the mouth can slide far. The nose is narrow, so a slide there moves its surface.
            lips = np.linalg.norm((self.points - eyes - [0, -0.072 * k, 0.03 * k]) / [1.6, 0.7, 2.0], axis=1)
            slide = 0.0016 + 0.0044 * (1 - ramp(lips, 0.018 * k, 0.030 * k))
            brow = np.linalg.norm((self.points - eyes - [0, 0.078 * k, 0.03 * k]) / [1.4, 1.5, 1.6], axis=1)
            free = np.minimum(np.where(front, ramp(away, 0.040 * k, 0.066 * k), 1), ramp(brow, 0.040 * k, 0.065 * k))
        else:
            mouth = np.linalg.norm((self.points - eyes - [0, -0.072 * k, 0.03 * k]) / [1.4, 0.8, 1.6], axis=1)
            free = np.where(front, ramp(mouth, 0.012 * k, 0.034 * k), 1)
        normal = normals(self.points, self.tri)

        def limited(d):
            out = (d * normal).sum(1, keepdims=True) * normal
            along = d - out
            for part, limit in ((out, 0.0014 + 0.03 * free), (along, slide + 0.03 * free)):
                part *= np.minimum(1, limit / np.maximum(np.linalg.norm(part, axis=1), 1e-9))[:, None]
            return out + along
        # Near the limit the change must fade out. A sudden end there makes a step in the profile.
        near = (head & (free < 1) & ~s.is_eye)[:, None]
        for _ in range(6):
            delta = limited(delta)
            delta = np.where(near, 0.6 * delta + 0.4 * self.smooth(delta), delta)
        delta = limited(delta)
        self.eyes = {f"eye.{side}": size * other.at(f"eye.{side}") + shift for side in "LR"}
        self.blink = size * other.source.blink * head[:, None]
        self.points = self.points + delta

    def take_figure(self, other):
        """The trunk and arms of a woman on the shared joints, under loose clothes, with a modest bust. The hands, knees, feet and
        head keep the shared shape."""
        s, k = self.source, self.scale
        x = self.points
        free = np.array([m.startswith(("root", "pelvis", "spine", "clavicle", "shoulder", "upperarm", "lowerarm", "upperleg")) for m in self.main])
        free = (free & ~s.is_eye).astype(float)
        for side in "LR":
            hip, knee, elbow, wrist = (self.at(f"{n}.{side}") for n in ("upperleg01", "lowerleg01", "lowerarm01", "wrist"))
            mine = x[:, 0] * hip[0] > 0
            leg = mine & np.array([m.startswith("upperleg") for m in self.main])
            free[leg] *= 1 - ramp(((x[leg] - hip) @ (knee - hip)) / ((knee - hip) @ (knee - hip)), 0.0, 0.28)
            arm = mine & np.array([m.startswith("lowerarm") for m in self.main])
            free[arm] *= 1 - ramp(((x[arm] - elbow) @ (wrist - elbow)) / ((wrist - elbow) @ (wrist - elbow)), 0.4, 0.85)
        # The hands rest on the thighs, so only the hips change. A sudden end of the change tears the shirt when the arm rises.
        for _ in range(12):
            free = np.minimum(free, self.smooth(free[:, None])[:, 0])
        free *= 1 - ramp(x[:, 1], self.at("neck01")[1] - 0.07 * k, self.at("neck01")[1] - 0.02 * k) * (abs(x[:, 0]) < 0.11 * k)
        for _ in range(4):
            free = self.smooth(free[:, None])[:, 0]
        # The height of each point stays, because the hems of the clothes depend on it.
        rest = other.points + s.weights @ (self.joints - other.joints)
        rest[:, 1] = x[:, 1]
        out = x + free[:, None] * (rest - x)
        # Slimmer arms and shoulders. The joints are the ones of the shared figure, which are wide for a woman.
        for side in "LR":
            shoulder, elbow, wrist = (self.at(f"{n}.{side}") for n in ("upperarm01", "lowerarm01", "wrist"))
            for a, b, bones in ((shoulder, elbow, ("upperarm", "shoulder", "clavicle")), (elbow, wrist, ("lowerarm",))):
                share = s.weights[:, [i for i, n in enumerate(s.names) if n.startswith(bones) and n.endswith(side)]].sum(1)
                along = ((out - a) @ (b - a) / ((b - a) @ (b - a))).clip(0, 1)
                pull = 0.17 * share * free
                out[:, [0, 2]] += (pull[:, None] * (a + along[:, None] * (b - a) - out))[:, [0, 2]]
        front, chest = ramp(x[:, 2], 0, 0.05 * k) * free, self.at("neck01")[1] - 0.225 * k
        # A flat belly: the middle of the front goes in a slight curve from the ribs to the hips.
        low, high = self.at("upperleg01.L")[1], chest - 0.075 * k
        levels = np.linspace(low, high, 12)
        middle = (abs(x[:, 0]) < 0.05 * k) & (x[:, 2] > 0) & (free > 0.5)
        line = np.array([out[middle & (abs(x[:, 1] - y) < 0.02 * k), 2].max() for y in levels])
        flat = np.linspace(line[0], line[-1], 12) - 0.010 * k * np.sin(np.linspace(0, np.pi, 12))
        out[:, 2] -= front * np.interp(x[:, 1], levels, np.maximum(line - flat, 0), 0, 0)
        for side in (-1, 1):
            bump = np.exp(-(((x[:, 0] - side * 0.070 * k) / (0.050 * k)) ** 2) - (((x[:, 1] - chest) / (0.055 * k)) ** 2))
            out[:, 2] += 0.030 * k * bump * front
        self.points = out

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
        """The joint of the shared skeleton. The eyes of a person can be a few millimeters from it."""
        return self.eyes[name] if name in self.eyes else self.joints[self.source.index[name]]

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
        self.deltas["EyesClosed"] = self.blink * ~self.source.is_eye[:, None]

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

    def __init__(self, body, layout):
        self.body, self.layout = body, layout
        b = body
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
        self.hems = {}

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

    def shell(self, name, mask, gap):
        """Copy the masked faces outside the body and turn the open edges back to the skin."""
        b = self.body
        faces = trim([f for f in b.faces if mask[f].all()])
        place = {tuple(f): uv for f, uv in zip(b.faces, self.layout.cloth)}
        uvs = [place[tuple(f)] for f in faces]
        used = np.unique(np.concatenate(faces))
        renumber = {v: i for i, v in enumerate(used)}
        faces = [[renumber[v] for v in f] for f in faces]
        border = open_edges(faces)
        line = np.zeros(len(used), bool)
        line[np.array(border).ravel()] = True
        base, normal = self.points[used], b.normal[used]
        x = self.covered[used].copy()
        # Straighten each hem along its own line.
        near = [[] for _ in used]
        for p, q in border:
            near[p].append(q)
            near[q].append(p)
        for _ in range(60):
            y = x.copy()
            for i in np.nonzero(line)[0]:
                y[i] = 0.5 * x[i] + 0.5 * x[near[i]].mean(0)
            # Level the height of the hem. Keep its outline, which would shrink.
            x += (y - x) * [0.1, 1, 0.1]
        hem = x.copy()
        # Let the cloth settle: relax it, then push it out of the body.
        gap, relax = np.broadcast_to(gap, len(b.points))[used], Smoother(faces, len(used))
        x += normals(x, triangles(faces)) * gap[:, None]
        for _ in range(40):
            x += np.where(line, 0, 0.5)[:, None] * (relax(x) - x)
            short = gap * 0.8 - ((x - base) * normal).sum(1)
            x += normal * short.clip(0)[:, None]
        for _ in range(3):
            x += np.where(line, 0, 0.5)[:, None] * (relax(x) - x)
        if name == "Shirt" and b.style != "bun":
            self.hang(x, used)
        if name == "Shirt" and b.style != "bun":
            # Hands rest on the breastbone, so the cloth is close to the skin there.
            away = np.linalg.norm(base - b.press["center"], axis=1) / b.scale
            tight = (1 - ramp(away, 0.10, 0.17))[:, None] * (normal[:, 2:] > 0)
            x += tight * (base + normal * 0.0045 - x)
        # A stitched edge stands out a little, so the cloth has a thickness.
        x[line] += normal[line] * 0.0022 * b.scale
        # Close the space between the hem and the skin.
        ring = {v: len(used) + i for i, v in enumerate(np.nonzero(line)[0])}
        inner = np.array([base[v] - normal[v] * 0.002 for v in ring])
        corner = {(f[i - 1], f[i]): (uv[i - 1], uv[i]) for f, uv in zip(faces, uvs) for i in range(len(f))}
        # The fold at the hem has a narrow place in the picture, so that its normals are defined.
        uvs += [np.array([corner[p, q][1], corner[p, q][0], corner[p, q][0] + 0.002, corner[p, q][1] + 0.002]) for p, q in border]
        faces += [[q, p, ring[p], ring[q]] for p, q in border]
        origin = np.r_[used, used[list(ring)]]
        self.hems[name] = np.array([hem[p] + share * (hem[q] - hem[p]) for p, q in border for share in np.linspace(0, 0.9, 10)])
        return Part(name, np.r_[x, inner], faces, uvs, b.source.weights[origin], {k: d[origin] for k, d in b.deltas.items()})

    def hang(self, x, used):
        """Let the shirt fall straight from the chest. It does not follow the waist. The shirt of a woman has a waist."""
        b, trunk = self.body, ~self.body.arm[used]
        chest = b.at("spine02")[1] - 0.01 * b.scale
        middle = x[trunk, 2].mean()
        flat = (x - [0, 0, middle])[:, [0, 2]]
        reach, angle = np.linalg.norm(flat, axis=1), np.arctan2(flat[:, 0], flat[:, 1])
        band = trunk & (abs(x[:, 1] - chest) < 0.035 * b.scale)
        # The outline of the chest, as the farthest point in each direction.
        ways = np.linspace(-np.pi, np.pi, 25)
        out = np.array([np.where(abs((angle[band] - w + np.pi) % (2 * np.pi) - np.pi) < 0.2, reach[band], 0).max() for w in ways])
        for _ in range(2):
            out[1:-1] = (out[:-2] + 2 * out[1:-1] + out[2:]) / 4
        wanted = 1.05 * np.interp(angle, ways, out)
        amount = trunk * ramp(chest - x[:, 1], 0, 0.08 * b.scale)
        grow = 1 + amount * (np.maximum(wanted / np.maximum(reach, 1e-6), 1) - 1)
        x[:, 0] *= grow
        x[:, 2] = middle + (x[:, 2] - middle) * grow

    def shirt_area(self):
        x = self.points
        mask = (x[:, 1] < self.neck) & (x[:, 1] > self.waist - 0.075 * self.body.scale) & ~self.body.source.is_eye
        return mask & (~self.body.arm | (self.sleeve < 0.62))

    def shirt(self):
        b = self.body
        # Loose at the waist and at the end of each sleeve. The shoulders and the breastbone stay close, because hands rest there.
        waist = 1 - ramp(b.points[:, 1], self.waist, self.waist + 0.20 * b.scale)
        gap = 0.010 + 0.004 * waist * ~b.arm + 0.012 * ramp(self.sleeve, 0.30, 0.60) * b.arm
        return self.shell("Shirt", self.shirt_area(), gap * b.scale)

    def legs(self, inset=0.0):
        x = self.points
        return ~self.body.arm & (x[:, 1] < self.waist - inset) & (x[:, 1] > self.ankle - 0.008 + inset)

    def trousers(self):
        b = self.body
        # The legs are wider at the ankle, over the top of the shoes. The thighs stay close, because hands rest on them.
        knee = b.at("lowerleg01.L")[1]
        gap = 0.006 + 0.006 * ramp(b.points[:, 1], self.waist, knee) + 0.018 * ramp(b.points[:, 1], knee, self.ankle)
        return self.shell("Trousers", self.legs(), gap * b.scale)

    def hair(self, style):
        points, faces, uvs = Hair(self.body, style).mesh()
        weights = np.zeros((len(points), len(self.body.joints)))
        weights[:, self.body.source.index["head"]] = 1
        return Part("Hair", points, faces, uvs, weights, {})

    def shoe(self, side):
        """Stack smooth outlines of the foot from the sole to the ankle."""
        b = self.body
        chosen = np.array([m.endswith("." + side) and m.startswith(("foot", "toe", "lowerleg")) for m in b.main])
        top = self.ankle + 0.050 * b.scale
        chosen &= b.points[:, 1] < top + 0.03 * b.scale
        foot, count = b.points[chosen], 56
        angles = np.arange(count) * 2 * np.pi / count
        ways = np.stack([np.cos(angles), np.sin(angles)], 1)
        spine, spine_height = np.array([self.body.at(f"foot.{side}")[0], self.body.at(f"foot.{side}")[2]]), self.body.at(f"foot.{side}")[1]
        levels = np.r_[SOLE + np.array([0.004, 0.014, 0.026, 0.036, 0.046, 0.056, 0.068, 0.082]) * b.scale]
        levels = np.r_[levels[levels < top - 0.02], np.linspace(top - 0.02, top, 3)]
        rings, gap = [], 0.006 * b.scale
        middle = spine + [0, 0.45 * (foot[:, 2].max() - spine[1])]
        for y in levels:
            slab = foot[foot[:, 1] >= y - 0.004][:, [0, 2]]
            slab = foot[(foot[:, 1] >= y - 0.004) & (foot[:, 1] < y + 0.03)][:, [0, 2]] if y > top - 0.03 else slab
            support = (slab @ ways.T).max(0) + gap
            rings.append(self.outline(support, ways, spine + (middle - spine) * (1 - ramp(y, SOLE + 0.02 * b.scale, spine_height))))
        rings = np.array(rings)
        for _ in range(5):
            rings[1:-1] = (rings[:-2] + 2 * rings[1:-1] + rings[2:]) / 4
        for _ in range(3):
            rings = (np.roll(rings, 1, 1) + 2 * rings + np.roll(rings, -1, 1)) / 4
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
        labels = ["Soles"] * (4 * count) + ["Shoes"] * (len(faces) - 4 * count)
        # A padded collar around the opening.
        collar = points[-count:]
        lip = collar + (collar - collar.mean(0)) * [0.10, 0, 0.10] + [0, 0.006 * b.scale, 0]
        start = len(points) - count
        points = np.r_[points, lip]
        for i in range(count):
            j = (i + 1) % count
            faces.append([start + i, len(points) - count + i, len(points) - count + j, start + j])
            labels.append("Shoes")
        points = np.r_[points, [[base[:, 0].mean(), 0, base[:, 1].mean()]]]
        faces += [[len(points) - 1, i, (i + 1) % count] for i in range(count)]
        labels += ["Soles"] * count
        for lace, bands, label in [self.toe_cap(layers, count), *self.laces(points, triangles(faces), spine, b.at(f"toe2-1.{side}")[2])]:
            faces += [[v + len(points) for v in f] for f in bands]
            labels += [label] * len(bands)
            points = np.r_[points, lace]
        weights = np.zeros((len(points), len(self.body.joints)))
        ix = b.source.index
        toe, ankle = b.at(f"toe2-1.{side}")[2], b.at(f"foot.{side}")[1]
        bend = ramp(points[:, 2], toe - 0.02 * b.scale, toe + 0.025 * b.scale)
        shin = 0.5 * ramp(points[:, 1], ankle - 0.01, top)
        weights[:, ix[f"toe2-1.{side}"]] = bend
        weights[:, ix[f"lowerleg02.{side}"]] = shin * (1 - bend)
        weights[:, ix[f"foot.{side}"]] = (1 - shin) * (1 - bend)
        return points, faces, weights, labels

    def toe_cap(self, layers, count):
        """A rubber cap with a round edge over the toes."""
        k = self.body.scale
        heights, rings = np.array([y for y, _ in layers[2:-1]]), np.array([ring for _, ring in layers[2:-1]])
        front = rings[0][:, 1].max()
        share = ramp(rings[0][:, 1], front - 0.062 * k, front - 0.012 * k)
        columns = np.nonzero(share > 0.001)[0]
        # The columns are around the foot, so they do not wrap at the toes.
        columns = columns[np.argsort(-rings[0][columns, 0])]
        rows = []
        for step in (0, 0.2, 0.4, 0.6, 0.8, 0.96, 1.0, 1.0):
            row = []
            for c in columns:
                y = SOLE - 0.002 + step * (0.004 + 0.021 * share[c]) * k
                p = np.array([np.interp(y, heights, rings[:, c, a]) for a in (0, 1)])
                out = unit(rings[0][c] - rings[0].mean(0)) * (-0.001 if len(rows) == 7 else 0.0018) * k
                row.append([p[0] + out[0], y + (0.0014 * k if len(rows) < 7 else 0), p[1] + out[1]])
            rows.append(row)
        rows = np.array(rows)
        n, m = rows.shape[:2]
        faces = [[i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j] for i in range(n - 1) for j in range(m - 1)]
        normal = normals(rows.reshape(-1, 3), triangles(faces))[m // 2]
        return rows.reshape(-1, 3), faces if normal[2] > 0 else [f[::-1] for f in faces], "Soles"

    def laces(self, points, tri, ankle, toe):
        """A tongue and crossed round laces across the top of the shoe."""
        k = self.body.scale
        p, q, r = (points[tri[:, i]] for i in range(3))
        area = (q[:, 0] - p[:, 0]) * (r[:, 2] - p[:, 2]) - (r[:, 0] - p[:, 0]) * (q[:, 2] - p[:, 2])
        area = np.where(abs(area) < 1e-12, np.inf, area)

        def top(x, z):
            v = ((x - p[:, 0]) * (r[:, 2] - p[:, 2]) - (r[:, 0] - p[:, 0]) * (z - p[:, 2])) / area
            w = ((q[:, 0] - p[:, 0]) * (z - p[:, 2]) - (x - p[:, 0]) * (q[:, 2] - p[:, 2])) / area
            hit = (v >= 0) & (w >= 0) & (v + w <= 1) & np.isfinite(area)
            return (p + v[:, None] * (q - p) + w[:, None] * (r - p))[hit, 1].max()
        sole_middle = points[points[:, 1] < SOLE][:, 0].mean()

        def place(share, across, lift):
            z = ankle[1] + share * (toe - ankle[1])
            x = ankle[0] + 0.25 * share * (sole_middle - ankle[0]) + across
            return [x, top(x, z) + lift, z]

        def strip(rows, faces_label):
            """Join rows of points of the same length into quads."""
            rows = np.array(rows)
            n, m = rows.shape[0], rows.shape[1]
            faces = [[i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1] for i in range(n - 1) for j in range(m - 1)]
            return rows.reshape(-1, 3), faces, faces_label
        # The tongue lies under the laces and reaches up to the ankle.
        tongue = [[place(share, across * (0.022 * k), 0.0022 * k * (1 - across**2) + 0.0006 * k) for across in np.linspace(-1, 1, 9)]
                  for share in np.linspace(0.22, 0.86, 10)]
        out = [strip(tongue, "Shoes")]
        marks = [0.34, 0.50, 0.66, 0.82]
        for low, high in zip(marks, marks[1:] + [None]):
            pairs = [(low, -1, high, 1), (low, 1, high, -1)] if high else [(low, -1, low, 1)]
            for a, sa, b_, sb in pairs:
                line = []
                for t in np.linspace(0, 1, 9):
                    share, across = a + t * (b_ - a), (sa + t * (sb - sa)) * 0.019 * k
                    line.append(np.array(place(share, across, 0.0046 * k)))
                line = np.array(line)
                way = unit(np.gradient(line, axis=0))
                side = unit(np.cross(way, [0, 1, 0]))
                up = unit(np.cross(side, way))
                turns = np.linspace(0, 2 * np.pi, 7)
                tube = [[line[i] + 0.0024 * k * (np.cos(g) * side[i] + np.sin(g) * up[i]) for g in turns] for i in range(len(line))]
                out.append(strip(tube, "Soles"))
        for share in marks:
            for across in (-0.0205, 0.0205):
                # A round eyelet at each end of a lace.
                turns = np.linspace(0, 2 * np.pi, 9)
                rings = [[place(share + size * np.sin(g) * k / (toe - ankle[1]), across * k + size * np.cos(g) * k, lift * k) for g in turns]
                         for size, lift in ((0.0050, -0.0005), (0.0044, 0.0016), (0.0030, 0.0018), (0.0002, 0.0010))]
                out.append(strip(rings, "Soles"))
        return out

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
        return Part("Shoes", np.r_[left[0], right[0]], faces, [np.zeros((len(f), 2)) for f in faces], np.r_[left[2], right[2]], {},
                    np.array(left[3] + right[3], object))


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
            # Behind a knee, in front of an elbow and at the front of a hip.
            face = 0.35 + 0.65 * ramp(offset[:, 2] * (-1 if name == "KneeFlex" else 1), -0.02 * k, 0.04 * k)
            window = np.exp(-((along / (reach * k)) ** 4)) * (1 - ramp(across, 0.10 * k, 0.14 * k)) * face
            window *= part.points[:, 0] * center[0] > 0
            phase = along / (wave * k) * 2 * np.pi + 2.2 * np.sin(np.arctan2(offset[:, 2], offset[:, 0]) * 2 + (side == "L"))
            d = part.deltas.get(f"{name}{side}", np.zeros_like(part.points))
            part.deltas[f"{name}{side}"] = d + normal * (0.0045 * k * window * np.maximum(np.sin(phase), -0.35))[:, None]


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
    # A center point is between its edge points and keeps their curve.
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


def rounded(body, part):
    """Add triangles where the outline needs them: the shoulders, the sleeves and the arms down to the hands, and the knees."""
    hands = np.array([m.startswith(("wrist", "finger", "metacarpal")) for m in body.main])
    center = np.array([part.points[f].mean(0) for f in part.faces])
    near = np.zeros(len(part.faces), bool)
    for side in "LR":
        shoulder, elbow, wrist, knee = (body.at(f"{n}.{side}") for n in ("upperarm01", "lowerarm01", "wrist", "lowerleg01"))
        if part.name in ("Skin", "Shirt"):
            for a, b in ((shoulder, elbow), (elbow, wrist)):
                t = np.clip((center - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                near |= np.linalg.norm(center - a - t[:, None] * (b - a), axis=1) < 0.075 * body.scale
        if part.name == "Shirt":
            near |= np.linalg.norm(center - shoulder, axis=1) < 0.11 * body.scale
        if part.name == "Trousers":
            near |= np.linalg.norm(center - knee, axis=1) < 0.09 * body.scale
    if part.name == "Skin":
        # The hands have enough triangles.
        near &= (part.labels != "SkinUnderShirt") & np.array([not hands[part.origin[f]].all() for f in part.faces])
    # A vertex keeps four bones. A middle point of two vertices with other bones would lose some of them and tear the cloth
    # at the collar when the arm rises.
    mean = np.array([part.weights[f].mean(0) for f in part.faces])
    near &= np.sort(mean, 1)[:, -4:].sum(1) > 0.985 * mean.sum(1)
    return refine(part, near)


def assemble(body, layout, style):
    s, wardrobe = body.source, Wardrobe(body, layout)
    labels = np.where([s.is_eye[f].all() for f in s.faces], "Eyes", "Skin").astype(object)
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
    bare = Part("Skin", body.points[used], [[renumber[v] for v in s.faces[i]] for i in keep],
                [layout.uvs[i] for i in keep], s.weights[used],
                {k: d[used] for k, d in body.deltas.items()}, labels[keep])
    bare.origin = used
    shirt, trousers = wardrobe.shirt(), wardrobe.trousers()
    bare, shirt, trousers = (rounded(body, p) for p in (bare, shirt, trousers))
    for piece in (shirt, trousers):
        wrinkle(body, piece)
    return [bare, shirt, trousers, wardrobe.shoes(), wardrobe.hair(style)], wardrobe.hems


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
                [uv for p in parts for uv in p.uvs], np.concatenate([p.weights for p in parts]), deltas, labels)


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
    places, place = np.unique(np.concatenate(part.uvs).round(5), axis=0, return_inverse=True)
    return (f' def Mesh "{part.name}" (prepend apiSchemas=["SkelBindingAPI","MaterialBindingAPI"]) {{\n'
            f'  uniform token subdivisionScheme="none"\n  float3[] extent={numbers([low, high])}\n'
            f'  uniform token subsetFamily:materialBind:familyType="partition"\n'
            f"  int[] faceVertexCounts={flat([len(f) for f in part.faces])}\n"
            f"  int[] faceVertexIndices={flat(np.concatenate(part.faces))}\n"
            f'  point3f[] points={numbers(part.points)}\n  normal3f[] normals={numbers(normal, 4)} (interpolation="vertex")\n'
            f'  texCoord2f[] primvars:st={numbers(places)} (interpolation="faceVarying")\n  int[] primvars:st:indices={flat(place)}\n'
            f"  matrix4d primvars:skel:geomBindTransform=((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1))\n"
            f'  int[] primvars:skel:jointIndices={flat(order)} (elementSize=4; interpolation="vertex")\n'
            f'  float[] primvars:skel:jointWeights={flat(values, 5)} (elementSize=4; interpolation="vertex")\n'
            f"  rel skel:skeleton=</Body/Rig>\n{shapes}{subsets} }}\n")


def paths(source):
    out = []
    for i, parent in enumerate(source.parents):
        out.append((out[parent] + "/" if parent >= 0 else "") + source.names[i].replace(".", "_"))
    return out


def material(name, color, picture):
    home = f"/Body/Materials/{name}"

    def texture(label, file, more):
        return (f'   def Shader "{label}" {{\n    uniform token info:id="UsdUVTexture"\n    asset inputs:file=@{file}@\n'
                f"    float2 inputs:st.connect=<{home}/Place.outputs:result>\n    token inputs:wrapS=\"repeat\"\n    token inputs:wrapT=\"clamp\"\n"
                f"{more}    float3 outputs:rgb\n   }}\n")
    if picture:
        surface = f"    color3f inputs:diffuseColor.connect=<{home}/Color.outputs:rgb>\n    normal3f inputs:normal.connect=<{home}/Bumps.outputs:rgb>\n"
        shaders = ('   def Shader "Place" {\n    uniform token info:id="UsdPrimvarReader_float2"\n    string inputs:varname="st"\n    float2 outputs:result\n   }\n'
                   + texture("Color", f"{picture}.jpg", f'    token inputs:sourceColorSpace="sRGB"\n    float4 inputs:scale=({color[0]},{color[1]},{color[2]},1)\n')
                   + texture("Bumps", f"{picture}_bumps.jpg", '    token inputs:sourceColorSpace="raw"\n    float4 inputs:scale=(2,2,2,1)\n    float4 inputs:bias=(-1,-1,-1,0)\n'))
    else:
        surface, shaders = f"    color3f inputs:diffuseColor={color}\n", ""
    return (f'  def Material "{name}" {{\n   token outputs:surface.connect=<{home}/Surface.outputs:surface>\n'
            f'   def Shader "Surface" {{\n    uniform token info:id="UsdPreviewSurface"\n{surface}'
            f"    float inputs:roughness={0.25 if name == 'Eyes' else 0.7}\n    token outputs:surface\n   }}\n{shaders}  }}\n")


def scene(body, part):
    s = body.source
    joints = "[" + ",".join(f'"{p}"' for p in paths(s)) + "]"
    local = np.array([j - (body.joints[p] if p >= 0 else 0) for j, p in zip(body.joints, s.parents)])
    colors = "".join(material(name, *MATERIALS[name]) for name in MATERIALS if name in part.labels)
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
    person = PEOPLE[name]
    figure = FIGURES[person["figure"]]
    face = Body(Source(root, figure | person["face"], person["units"], person["shape"]))
    body = Body(Source(root, figure), person["style"], face)
    body.add_shapes()
    layout = Layout(body)
    parts, hems = assemble(body, layout, person["style"])
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        text, binary = Path(folder) / f"{name}.usda", Path(folder) / f"{name}.usdc"
        text.write_text(scene(body, merge(parts)))
        pictures = Path(folder)
        textures = root / "src/anny/data/mpfb2/textures"
        masks = {"lips": read_mask(textures / "mpfb_lips.jpg", pictures), "nails": read_mask(textures / "mpfb_fingernails.jpg", pictures)}
        skin(body, layout, masks, pictures, person)
        cloth(body, layout, hems, pictures)
        Hair(body, person["style"]).paint(pictures)
        subprocess.run(["usdcat", text, "-o", binary], check=True)
        target = OUTPUT / f"{name}.usdz"
        target.unlink(missing_ok=True)
        subprocess.run(["usdzip", target, binary.name, *sorted(f.name for f in pictures.glob("*.jpg"))], check=True, cwd=folder, stdout=subprocess.DEVNULL)
    subprocess.run(["usdchecker", "--arkit", target], check=True)
    data = record(body, parts)
    assert len(data["joints"]) == 104 and data["triangles"] <= 52_000, data["triangles"]
    # One record for each skeleton. The other persons of a figure share it.
    if name == person["figure"]:
        (OUTPUT / f"{name}.json").write_text(json.dumps(data, indent=1) + "\n")
    print(name, data["height"], "m", data["triangles"], "triangles", {p.name: len(p.triangles) for p in parts},
          target.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Build the skinned bodies.")
    parser.add_argument("anny", type=Path, help="a checkout of github.com/naver/anny")
    parser.add_argument("people", nargs="*", default=list(PEOPLE))
    options = parser.parse_args()
    for person in options.people:
        build(person, options.anny)
