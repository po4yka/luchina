import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "verify-comments.py"
spec = importlib.util.spec_from_file_location("verify_comments", SCRIPT)
lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lint)


class CommentTests(unittest.TestCase):
    def test_literals_and_directives(self):
        cases = {
            "Package.swift": '// swift-tools-version: 6.0\nlet x = #"//"#\nlet y = """\n/* */\n"""',
            "View.swift": r'let text = "url: \(server ?? "https://example.org")"',
            "Core.rs": 'let x = r##"a" // b"##; let y = \'"\';',
            "Route.cpp": 'auto text = R"book(" // text)book";',
            "Bridge.mm": 'id text = @"https://test";',
            "check.sh": '#!/bin/bash\necho "${n#prefix}" "${parts[@]/#/-only-testing:}"',
            "check.py": '#!/usr/bin/env python3\nx = 4 // 2\ny = """\n# text\n"""',
            "settings.toml": 'text = "# string"',
            "check.yml": "run: echo '# text'",
        }
        for name, code in cases.items():
            with self.subTest(name=name):
                self.assertEqual(list(lint.comments(Path(name), code)), [])

    def test_inline_and_block_comments(self):
        for name, code, value in [
            ("A.swift", 'let x = "text"/// doc', "/// doc"),
            ("A.swift", 'let x = "\\(foo(/* why */ 1))"', "/* why */"),
            ("A.swift", 'let pattern = /href="[^>]+/ // why', "// why"),
            ("A.swift", 'let pattern = #/a//b/# // why', "// why"),
            ("A.rs", 'let x = "a' + chr(92) + '\nb"; // after', "// after"),
            ("A.swift", "/* a /* b */ c */", "/* a /* b */ c */"),
            ("A.swift", "// swift-tools-version: 6.0", "// swift-tools-version: 6.0"),
            ("A.rs", "fn f<'a>() {} //! doc", "//! doc"),
            ("A.rs", "/* x\n /* y */ z */", "/* x\n /* y */ z */"),
            ("A.h", "int n;/** doc */", "/** doc */"),
            ("A.py", 's = "#"  # noqa', "# noqa"),
            ("check.sh", "echo test # why", "# why"),
            ("check.yml", "run: |\n  # later", "# later"),
            ("build.toml", 'id = "1" # old', "# old"),
        ]:
            with self.subTest(name=name, code=code):
                self.assertEqual([v for _, v in lint.comments(Path(name), code)], [value])

    def test_ratchet(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}

            def git(*args):
                subprocess.run(["git", *args], cwd=root, env=env, check=True, capture_output=True)

            def check(status, *locations):
                result = subprocess.run([sys.executable, "-B", "scripts/verify-comments.py", "--base", "HEAD"],
                                        cwd=root, env=env, text=True, capture_output=True)
                self.assertEqual(result.returncode, status, result.stderr)
                for location in locations:
                    self.assertIn(location, result.stderr)

            git("init")
            (root / "scripts").mkdir()
            shutil.copyfile(SCRIPT, root / "scripts/verify-comments.py")
            source = root / "a file.swift"
            source.write_text("// one\n// two\n")
            git("add", ".")
            git("-c", "user.name=Test", "-c", "user.email=test@example.org", "-c", "commit.gpgsign=false",
                "commit", "-m", "Original comments")
            source.write_text("let a = 1\n// two\n")
            check(0)
            source.write_text("// two\n// two\n")
            check(1, "a file.swift:2")
            source.write_text("// replacement\n")
            git("add", "a file.swift")
            (root / "other.rs").write_text("// one\n")
            check(1, "a file.swift:1", "other.rs:1")
            source.unlink()
            (root / "other.rs").unlink()
            check(0)
