"""The kinds of ticket, the one pattern of a ticket id, and the one way from a former id to the ticket that holds it now.

Every tool that lists kinds or reads ids asks here (ADR 0522). `first` is the first number a kind gives out: BAKE.1 to
BAKE.22 were draft names of the bake review of 2026-10-28 (FEAT.133) that code and records still say, so they are no ids.
"""
from __future__ import annotations

import re
import sys
from typing import NamedTuple


class Kind(NamedTuple):
    prefix: str
    folder: str
    many: str
    group: str
    number: str = r"\d+"
    first: int = 1


KINDS = {"mapedit": Kind("MAPEDIT", "mapedits", "map edits", "Map edits"),
         "fix": Kind("FIX", "fixes", "fixes", "Fixes"),
         "feature": Kind("FEAT", "features", "features", "Features"),
         "perf": Kind("PERF", "perf", "perf", "Performance"),
         "bake": Kind("BAKE", "bake", "bake", "Bake", r"[1-9]\d{2,}", 101)}
FIRST = {kind.prefix: kind.first for kind in KINDS.values()}
PREFIX = "|".join(FIRST)
ID = "(?:" + "|".join(rf"{kind.prefix}\.{kind.number}" for kind in KINDS.values()) + ")"
TICKET = re.compile(rf"\b{ID}\b")
IN_TRAILER = re.compile(rf"(?<![\w.-]){ID}\b")
IN_BRANCH = re.compile(r"\b(?:(fix|feat|mapedit|perf)[/-]?(\d+)|(bake)[/-]([1-9]\d\d))(?![\d.])", re.I)
RANGE = re.compile(rf"\b({PREFIX})\.(\d+)-(\d+)\b")
BARE = re.compile(rf"\b({PREFIX})(\.\d+)((?:\s*[,/]\s*\d+\b(?!\.\d))+)")
RANGE_MOST = 60


def spelled(text: str) -> str:
    """`text` with "PERF.1-3" and "PERF.1, 2/3" written as whole ids."""
    text = RANGE.sub(lambda m: " ".join(f"{m[1]}.{n}" for n in range(int(m[2]), int(m[3]) + 1))
                     if 0 < int(m[3]) - int(m[2]) <= RANGE_MOST else m[0], text)
    return BARE.sub(lambda m: m[1] + m[2] + "".join(
        f"{sep}{m[1]}.{n}" for sep, n in re.findall(r"(\s*[,/]\s*)(\d+)", m[3])), text)


def of_branch(name: str) -> list[str]:
    return [f"{(m[1] or m[3]).upper()}.{m[2] or m[4]}" for m in IN_BRANCH.finditer(name)]


def former(row: dict) -> list[str]:
    names = [*row.get("renamed_from", []), row.get("legacy_id") or row["id"]]
    return [name for name in dict.fromkeys(names) if name != row["id"]]


class ById(dict):
    """Record by id. A former id finds the record that holds it now; a live id always wins, and one that two records
    claim finds nothing."""

    def __init__(self, rows=()):
        rows = list(rows)
        super().__init__((row["id"], row) for row in rows)
        claims: dict[str, set[str]] = {}
        for row in rows:
            for name in former(row):
                claims.setdefault(name, set()).add(row["id"])
        self.now = {name: next(iter(ids)) for name, ids in claims.items() if len(ids) == 1 and not dict.__contains__(self, name)}

    def current(self, ident: str) -> str:
        return self.now.get(ident, ident)

    def all_current(self, idents) -> list[str]:
        return list(dict.fromkeys(map(self.current, idents)))

    def events(self, events: list[dict]) -> list[dict]:
        """The events with the tickets they name under today's ids."""
        if not self.now:
            return events
        return [{**event, **{key: self.now[event[key]] for key in ("ticket", "about") if event.get(key) in self.now}}
                if event.get("ticket") in self.now or event.get("about") in self.now else event for event in events]

    def __missing__(self, ident: str) -> dict:
        return dict.__getitem__(self, self.now[ident])

    def __contains__(self, ident) -> bool:
        return dict.__contains__(self, ident) or ident in self.now

    def get(self, ident, default=None):
        try:
            return self[ident]
        except KeyError:
            return default


SAID: set[str] = set()


def leave_out(strange: list[str]) -> None:
    """Say once which tickets are of a kind this checkout does not know: a kind added later must not stop the commands of
    a checkout with older tools."""
    news = sorted(set(strange) - SAID)
    if news:
        SAID.update(news)
        print(f"tickets: {len(news)} of a kind this checkout does not know are left out ({', '.join(news[:5])}"
              f"{', ...' if len(news) > 5 else ''}); merge origin/main for the tools that read them", file=sys.stderr)
