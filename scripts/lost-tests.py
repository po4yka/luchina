#!/usr/bin/env python3
"""Print the selected interface tests that did not finish. Read the addresses of the finished tests from standard input."""

import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]


def interface_tests():
    for path in (root / "LuchinaUITests").glob("*.swift"):
        swift = path.read_text()
        types = r"(?:class|extension) (\w+)(?:: XCTestCase)? \{(.*?)^\}"
        found = []
        for name, body in re.findall(types, swift, re.S | re.M):
            for test in re.findall(r"func (test\w+)\(", body):
                found.append(test)
                yield f"LuchinaUITests/{name}/{test}"
        if found != re.findall(r"func (test\w+)\(", swift):
            raise ValueError(f"Cannot assign all test methods in {path}")


def lost_tests(filters, finished):
    def matches(test, option):
        names = [line.split(":", 1)[1] for line in filters if line.startswith(option + ":")]
        return any(test == name or test.startswith(name + "/") for name in names)

    selected = {test for test in interface_tests() if matches(test, "-only-testing") and not matches(test, "-skip-testing")}
    return sorted(selected - {line.strip().split("/Luchina/", 1)[-1] for line in finished})


if __name__ == "__main__":
    print("\n".join(lost_tests(sys.argv[1:], sys.stdin)))
