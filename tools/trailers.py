#!/usr/bin/env python3
"""The one reader of commit trailers (`Fixes:`, `Changelog:`) for the landing tools.

git's own trailer parsing reads only a message's LAST paragraph. Sessions end their commits with a separate attribution
paragraph (`Co-Authored-By:`, `Claude-Session:`), so a `Fixes:` or `Changelog:` paragraph above it was never seen: on
2026-12-03 w7 landed FIX.828 and FIX.826 with trailers that no stage and no CHANGELOG entry read. Here every trailing
paragraph made only of trailer lines counts: walking up from the end, each paragraph whose lines are all `Key: value`
(or a continuation line starting with whitespace) is a trailer paragraph; the first paragraph that is not ends the block.
A key named in the subject or in a prose paragraph above that block is never a trailer.
"""
from __future__ import annotations

import re
import subprocess
from pathlib import Path

LINE = re.compile(r"^([A-Za-z][A-Za-z0-9-]*):[ \t]?(.*)$")


def _is_trailer_paragraph(lines: list[str]) -> bool:
    if not lines or not LINE.match(lines[0]):
        return False
    return all(LINE.match(line) or line[:1] in (" ", "\t") for line in lines)


def values(message: str, key: str, unfold: bool = True) -> list[str]:
    """The values of `key` (any case) in the message's trailing trailer paragraphs, in message order. A value's continuation
    lines are joined with one space when `unfold`, else kept as they stand after a newline."""
    paragraphs = [p.split("\n") for p in re.split(r"\n[ \t]*\n", message.strip("\n")) if p.strip()]
    block: list[list[str]] = []
    for lines in reversed(paragraphs[1:]):          # the first paragraph is the subject (with any wrapped lines)
        if not _is_trailer_paragraph(lines):
            break
        block.insert(0, lines)
    out: list[str] = []
    for lines in block:
        current: list[str] | None = None
        for line in lines:
            match = LINE.match(line)
            if match and line[:1] not in (" ", "\t"):
                if current is not None:
                    out.append(_join(current, unfold))
                current = [match.group(2)] if match.group(1).lower() == key.lower() else None
            elif current is not None:
                current.append(line)
        if current is not None:
            out.append(_join(current, unfold))
    return out


def _join(parts: list[str], unfold: bool) -> str:
    if unfold:
        return " ".join(p.strip() for p in parts if p.strip())
    return "\n".join(parts)


def log(root: Path, rng: str, key: str, *flags: str, unfold: bool = True) -> list[tuple[str, list[str]]]:
    """[(sha, [values of key])] for the commits of `rng` (git log order; `flags` such as --reverse, --no-merges)."""
    done = subprocess.run(["git", "-C", str(root), "log", *flags, "--format=%x01%H%x02%B", rng],
                          capture_output=True, text=True, check=True)
    out = []
    for entry in done.stdout.split("\x01")[1:]:
        sha, message = entry.split("\x02", 1)
        out.append((sha, values(message, key, unfold)))
    return out
