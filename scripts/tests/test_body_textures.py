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


if __name__ == "__main__":
    unittest.main()
