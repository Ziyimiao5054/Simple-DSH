#!/usr/bin/env python3
"""Prints one version's section of docs/changelog.md, for the Release body.

    tooling/release_notes.py 1.0.0

The section runs from the `## 1.0.0 · date` heading to the next `## ` heading
(the version title itself is left out). Exits 1 when there is no such section,
so a tag whose changelog entry was forgotten fails the release instead of
publishing empty notes.
"""

from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
VERSION_RE = re.compile(r"^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$")


def section(text: str, version: str) -> str:
    pattern = rf"^## {re.escape(version)}(?=[\s·]|$)[^\n]*\n(.*?)(?=^## |\Z)"
    match = re.search(pattern, text, re.MULTILINE | re.DOTALL)
    if match is None:
        raise KeyError(version)
    return match.group(1).strip() + "\n"


def main(argv: list[str]) -> int:
    if len(argv) != 2 or not VERSION_RE.match(argv[1]):
        print("usage: tooling/release_notes.py X.Y.Z[-pre]", file=sys.stderr)
        return 2
    text = (ROOT / "docs" / "changelog.md").read_text(encoding="utf-8")
    try:
        body = section(text, argv[1])
    except KeyError:
        print(f"release_notes: docs/changelog.md has no section for {argv[1]}", file=sys.stderr)
        return 1
    sys.stdout.write(body)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
