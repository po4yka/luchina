import re
import unittest
from pathlib import Path

APP = Path(__file__).resolve().parents[2] / "Luchina"


class LocationCountryTests(unittest.TestCase):
    def test_no_code_turns_a_position_into_a_country(self):
        # The user selects the current country. A position must never change it, and geocoding needs the network.
        geocoding = re.compile(r"Geocod|isoCountryCode|MKLocalSearch")
        found = [path.name for path in APP.rglob("*.swift") if geocoding.search(path.read_text(encoding="utf-8"))]
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
