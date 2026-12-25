"""Exercise the public verifier on isolated copies of the actual catalog."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class SkillIntegrityTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        for path in (".agents/skills", ".claude/skills"):
            shutil.copytree(ROOT / path, self.root / path, symlinks=True)
        for path in (
            "skills-lock.json",
            "AGENTS.md",
            "CLAUDE.md",
            "docs/skills.md",
            "LICENSE",
            ".agents/rust-skills.LICENSE",
            "scripts/verify-skills.py",
        ):
            dest = self.root / path
            dest.parent.mkdir(exist_ok=True)
            shutil.copyfile(ROOT / path, dest)
        self.lock = self.root / "skills-lock.json"
        self.skills = self.root / ".agents/skills"
        self.local = self.skills / "offline-first/SKILL.md"
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}

    def verify(self, *args, failures=()):
        cmd = [sys.executable, "-B", "scripts/verify-skills.py", *args]
        result = subprocess.run(
            cmd, cwd=self.root, env=self.env, capture_output=True, text=True
        )
        self.assertEqual(result.returncode, int(bool(failures)), result.stderr)
        for issue in failures:
            self.assertIn(issue, result.stderr)

    def test_read_only_and_content_drift(self):
        original = self.lock.read_bytes()
        self.verify()
        self.local.write_text(self.local.read_text() + "Changed.\n")
        (self.skills / "axe/extra.txt").touch()
        (self.skills / "swiftui-pro/assets/swiftui-pro-icon.png").unlink()
        (self.root / ".agents/rust-skills.LICENSE").write_text("changed")
        self.verify(
            failures=(
                "offline-first: tree hash",
                "extra.txt",
                "missing resource",
                "rust-skills.LICENSE",
            )
        )
        self.assertEqual(original, self.lock.read_bytes())

    def test_invalid_discovery(self):
        link = self.root / ".claude/skills/axe"
        link.unlink()
        link.symlink_to("../../.agents/skills/swiftui-pro")
        (self.skills / "unregistered").mkdir()
        (self.skills / "ios-privacy/link").symlink_to(self.local)
        (self.root / "CLAUDE.md").write_text("")
        self.verify(
            failures=(
                "axe: incorrect Claude link",
                "unexpected unregistered",
                "unexpected link",
                "missing @AGENTS.md",
            )
        )

    def test_bad_metadata_and_routes(self):
        data = json.loads(self.lock.read_bytes())
        data["skills"]["axe"]["source"]["revision"] = "main"
        data["skills"]["swiftui-pro"]["license"] = "unknown"
        data["skills"]["cargo-workflows"]["source"]["revision"] = "a" * 40
        self.lock.write_text(json.dumps(data))
        self.local.write_text(
            self.local.read_text().replace("name: offline-first", "name: other")
        )
        guide = self.root / "AGENTS.md"
        guide.write_text(guide.read_text().replace("`ios-build-test`", ""))
        self.verify(
            failures=(
                "invalid repository",
                "expected MIT",
                "same revision",
                "frontmatter",
                "missing route",
                "docs/skills.md",
            )
        )

    def test_duplicate_lock_key(self):
        self.lock.write_text('{"schema_version":1,' + self.lock.read_text()[1:])
        self.verify(failures=("duplicate key",))

    def test_refresh_cannot_accept_broken_references_or_other_changes(self):
        initial = self.lock.read_bytes()
        self.local.write_text(self.local.read_text() + "See `references/missing.md`.\n")
        (self.skills / "axe/extra.txt").touch()
        self.verify(
            "--refresh", "offline-first", failures=("missing resource", "extra.txt")
        )
        self.assertEqual(initial, self.lock.read_bytes())

    def test_refresh_requires_version_increase_and_only_updates_one_entry(self):
        def git(*args):
            return subprocess.check_output(
                ["git", *args], cwd=self.root, env=self.env, text=True
            ).strip()

        git("init", "-q")
        git("add", "skills-lock.json")
        base = git("write-tree")
        args = ("--base", base, "--refresh", "offline-first")
        self.local.write_text(self.local.read_text() + "Check the retry path.\n")
        original = json.loads(self.lock.read_bytes())
        self.verify(*args, failures=("increase version",))
        data = json.loads(self.lock.read_bytes())
        self.assertEqual(original, data)
        skill = data["skills"]["offline-first"]
        old = skill["version"]
        major, minor, patch = old.split(".")
        new = f"{major}.{minor}.{int(patch) + 1}"
        skill["version"] = new
        self.lock.write_text(json.dumps(data))
        self.verify(*args, failures=("docs/skills.md",))
        doc = self.root / "docs/skills.md"
        doc.write_text(
            doc.read_text().replace(
                f"`offline-first` | {old}", f"`offline-first` | {new}"
            )
        )
        self.verify(*args)
        self.verify("--base", base)
        result = json.loads(self.lock.read_bytes())["skills"]
        self.assertEqual(
            [k for k in result if result[k] != original["skills"][k]], ["offline-first"]
        )
