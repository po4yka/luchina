"""Check that the app and the generator of the body models agree without a build of the models."""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class BodyTexturesTests(unittest.TestCase):
    def test_the_app_uses_the_skin_color_of_the_picture(self):
        """The app divides the skin tone by the color of open skin in the picture. A different value colors all people."""
        app = (ROOT / "Luchina/Features/Visualizations/SceneRenderer.swift").read_text()
        generator = (ROOT / "scripts/body_textures.py").read_text()
        colors = [[float(value) for value in re.search(pattern, text).group(1).split(",")] for pattern, text in (
            (r"openSkin: \[CGFloat\] = \[([\d., ]+)\]", app), (r"OPEN = np\.array\(\[([\d., ]+)\]\)", generator))]
        self.assertEqual(len(colors[0]), 3)
        self.assertEqual(colors[0], colors[1])

    def test_the_painted_hair_and_skin_have_the_colors_of_the_app(self):
        """The hair on the skin and the brows are painted for one hair color and one skin color of the app."""
        app = (ROOT / "Luchina/Features/Visualizations/SceneMaterials.swift").read_text()
        body = (ROOT / "Luchina/Features/Visualizations/SceneRenderer.swift").read_text()
        painted = dict(re.findall(r'"(\w+)": 0x([0-9A-F]{6})', re.search(r"TINTS = \{.*\}", (ROOT / "scripts/body_textures.py").read_text()).group()))
        self.assertEqual(len(painted), 5)
        for name, color in painted.items():
            self.assertIn(f"case .{name}: 0x{color}", app)
        people = dict(re.findall(r'"(\w+)": \{"figure"[^\n]*"hair": "(\w+)"', (ROOT / "scripts/build-bodies.py").read_text()))
        patient, second, other = re.search(r'look == \.patient \? \.(\w+) : look\.file == "second" \? \.(\w+) : \.(\w+)', body).groups()
        self.assertEqual(people, {"adult": patient, "older": patient, "second": second, "helper": other, "child": other, "infant": other})


if __name__ == "__main__":
    unittest.main()
