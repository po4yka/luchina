"""Keep the review record of the fridge tool with the text and the limits that it covers."""

import hashlib
import json
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[2]
FILES = ["Luchina/Resources/Fridge.xcstrings", "Core/src/fridge.rs"]


class FridgeReviewTests(unittest.TestCase):
    def test_the_record_covers_the_current_text(self):
        digest = hashlib.sha256(b"".join((ROOT / name).read_bytes() for name in FILES)).hexdigest()
        record = json.loads((ROOT / "docs/fridge-review.json").read_text(encoding="utf-8"))
        self.assertEqual(record["content"], digest, "The text or the limits changed. Repeat the review")
        self.assertGreaterEqual(len({review["vendor"] for review in record["reviews"]}), 2)


if __name__ == "__main__":
    unittest.main()
