"""Source checks shared by the architecture smoke and local tooling."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

TOKEN = re.compile(
    r'''(?P<comment>\#[^\n]*)|(?P<quote>"""|'{3}|"|')(?P<body>(?:\\.|(?!(?P=quote))[^\\])*)(?P=quote)''', re.S)
IGNORE = re.compile(r"@warning_ignore(?:_start)?\s*\([^)]*\)")


class Source:
    def __init__(self, text: str):
        self.text = text
        self.literals = {}
        self.comments = {}
        pieces = []
        end = 0
        for match in TOKEN.finditer(text):
            pieces.append(text[end:match.start()])
            if match["comment"]:
                self.comments[match.start()] = match[0][1:].strip()
            else:
                self.literals[match.start()] = match["body"]
            pieces.append(re.sub(r"[^\n]", " ", match[0]))
            end = match.end()
        pieces.append(text[end:])
        self.code = "".join(pieces).replace("\\\n", " \n")

    def line(self, offset: int) -> int:
        return self.text.count("\n", 0, offset) + 1

    def suppressions(self, warnings: set[str]):
        for match in IGNORE.finditer(self.code):
            if not any(match.start() < pos < match.end() and value.lower() in warnings for pos, value in self.literals.items()):
                continue
            row = self.line(match.start())
            last = self.line(match.end())
            reason = any(value and (row <= self.line(pos) <= last or (self.line(pos) == row - 1 and
                         not self.text[self.text.rfind("\n", 0, pos) + 1:pos].strip())) for pos, value in self.comments.items())
            yield row, reason


def typing_report(root: Path, settings: dict) -> dict:
    excluded = [folder for folder, level in settings["rules"].items() if level == 0]
    ceilings = settings["ceilings"]
    problems = []
    limit = ceilings["directory_rules_excluded"]
    if len(excluded) != limit:
        problems.append(f"directory_rules exclude {len(excluded)} folders, expected {limit} (lower the ceiling when converting): {excluded}")
    ignores = []
    for folder in settings["roots"]:
        for path in sorted((root / folder.removeprefix("res://")).rglob("*.gd")):
            if any(part.startswith(".") for part in path.relative_to(root).parts):
                continue
            text = path.read_text(encoding="utf-8")
            if "@warning_ignore" not in text:
                continue
            for line, reason in Source(text).suppressions(set(settings["warnings"])):
                at = f"{path.relative_to(root)}:{line}"
                ignores.append(at)
                if not reason:
                    problems.append(f"{at}: strict warning suppression without a reason on it or above")
    limit = ceilings["unsafe_warning_ignores"]
    if len(ignores) > limit:
        problems.append(f"{len(ignores)} strict warning suppressions, at most {limit}: {', '.join(ignores)}")
    return {"excluded": len(excluded), "ignores": len(ignores), "problems": problems}


if __name__ == "__main__":
    print(json.dumps(typing_report(Path(sys.argv[1]), json.loads(sys.argv[2]))))
