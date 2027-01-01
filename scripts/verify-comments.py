#!/usr/bin/env python3
import argparse
from collections import Counter
from io import StringIO
from pathlib import Path
import re
import subprocess
import sys
import tokenize

ROOT = Path(__file__).resolve().parents[1]
SLASH = {".swift", ".rs", ".m", ".mm", ".c", ".cc", ".cpp", ".h", ".hpp", ".metal", ".js", ".ts"}
HASH = {".sh", ".bash", ".zsh", ".toml", ".yaml", ".yml"}
UPSTREAM = ("Core/vendor/", ".agents/skills/swiftui-expert-skill/", ".agents/skills/fitness-functions/")
QUOTED = r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\\n])*' '''
HASH_TOKENS = re.compile(r'''(?P<comment>(?<!\S)\#[^\n]*)|''' + QUOTED, re.X | re.S)
DELIMITERS = re.compile(r"/\*|\*/")
SLASH_MARKS = r"(?P<line>//[^\n]*)|(?P<block>/\*)|"
SWIFT_REGEX = r'(?P<regex>(?P<marks>\#+)/.*?/(?P=marks)|(?<=[(:,=])[ \t]*/(?![*/\s])(?:\\.|[^/\\\n])*/)|'
SWIFT = re.compile(SLASH_MARKS + SWIFT_REGEX + r'(?P<string>\#*)(?P<quote>"""|")|[()]')
NATIVE = re.compile(SLASH_MARKS + r'R"(?P<cpp>[^\s()]{0,16})\(|r(?P<rust>\#+)"|' + QUOTED, re.X | re.S)


def block_end(source, start, nested):
    depth = 1
    for part in DELIMITERS.finditer(source, start):
        if part[0] == "*/":
            depth -= 1
            if not depth:
                return part.end()
        elif nested:
            depth += 1
    return len(source)


def swift_string(source, start, quote, hashes):
    delimiter = re.compile(re.escape(quote + hashes) + "|" + re.escape("\\" + hashes) + r"(.)", re.S)
    while match := delimiter.search(source, start):
        start = match.end()
        if match[1] is None:
            return start
        if match[1] == "(":
            start = yield from swift_tokens(source, start, depth=1)
    return len(source)


def swift_tokens(source, start=0, depth=0):
    while match := SWIFT.search(source, start):
        start = match.end()
        if match["regex"]:
            continue
        if match["quote"]:
            start = yield from swift_string(source, start, match["quote"], match["string"])
        elif match["line"] or match["block"]:
            if match["block"]:
                start = block_end(source, start, True)
            yield match.start(), source[match.start():start]
        elif depth:
            depth += 1 if match[0] == "(" else -1
            if not depth:
                return start
    return len(source)


def native_tokens(source, rust):
    start = 0
    while match := NATIVE.search(source, start):
        start = match.end()
        if match["line"] or match["block"]:
            if match["block"]:
                start = block_end(source, start, rust)
            yield match.start(), source[match.start():start]
        elif match["cpp"] is not None or match["rust"]:
            end = '"' + match["rust"] if match["rust"] else ')' + match["cpp"] + '"'
            close = source.find(end, start)
            if close >= 0:
                start = close + len(end)


def comments(path, source):
    if path.suffix in SLASH:
        tokens = swift_tokens(source) if path.suffix == ".swift" else native_tokens(source, path.suffix == ".rs")
        for start, value in tokens:
            if (not start and path.name == "Package.swift"
                    and re.fullmatch(r"// swift-tools-version:\s*\d+\.\d+(\.\d+)?", value)):
                continue
            yield 1 + source.count("\n", 0, start), value
    elif path.suffix == ".py":
        for token in tokenize.generate_tokens(StringIO(source).readline):
            if token.type == tokenize.COMMENT:
                if token.start == (1, 0) and token.string.startswith("#!/"):
                    continue
                yield token.start[0], token.string
    else:
        for match in HASH_TOKENS.finditer(source):
            if match["comment"]:
                if not match.start() and path.suffix in {".sh", ".bash", ".zsh"} and source.startswith("#!/"):
                    continue
                yield 1 + source.count("\n", 0, match.start()), match[0]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT).decode()


def main():
    parser = argparse.ArgumentParser(description="Reject each new code comment. Use /delete-comment to review it.")
    parser.add_argument("--base", default="HEAD", help="Git tree before the change")
    parser.add_argument("--list", action="store_true", help="List all comment tokens without comparing revisions")
    args = parser.parse_args()
    paths = git("ls-files", "-coz", "--exclude-standard").split("\0")
    if not args.list:
        base = git("rev-parse", "--verify", "--end-of-options", args.base + "^{tree}").strip()
        tracked = set(git("ls-tree", "-rz", "--name-only", base).split("\0"))
    failures = 0
    for name in sorted(set(paths)):
        path = ROOT / name
        if name.startswith(UPSTREAM) or path.suffix not in SLASH | HASH | {".py"}:
            continue
        if path.is_symlink() or not path.is_file():
            continue
        found = list(comments(path, path.read_text(encoding="utf-8")))
        if not found:
            continue
        allowed = Counter()
        if not args.list and name in tracked:
            allowed.update(value for _, value in comments(path, git("show", f"{base}:{name}")))
        for line, value in found:
            if allowed[value]:
                allowed[value] -= 1
            elif args.list:
                print(f"{name}:{line}: {value}")
            else:
                print(f"{name}:{line}: new comment. Remove it or move the decision to docs/adr/.", file=sys.stderr)
                failures += 1
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
