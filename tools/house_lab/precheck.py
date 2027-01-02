"""One look at the whole houses before a review: python3 -m tools.house_lab.precheck [ROOM ...] [--world W] [--write] [--no-tests]

Reads only, and exits 1 on any finding. `--write` first builds the plans and then the floors, which are read from the plans, and checks what it wrote."""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import NamedTuple

from tools.house_lab import checks, laid_town, whole_floors, whole_houses, whole_plan, whole_record

ROOT = Path(__file__).resolve().parents[2]
SUITES = ("tests.test_whole_record", "tests.test_room_floors", "tests.test_elven_front", "tests.test_whole_houses")
KNEE, CLOSE = 1.0, 0.06
DETAILS = {
    "hearth": r"\bfireplaces?\b|\bhearths?\b|\bchimneys?\b",
    "shelves": r"\bshel(?:f|ves)\b|\bpantry\b",
    "beams": r"\bbeams?\b|\brafters?\b",
    "windows": r"\bwindows?\b",
    "door": r"\bdoors?\b|\bdoorways?\b",
    "shutters": r"\bshutters?\b",
    "roof_cover": r"\bthatch\w*\b|\bshingles?\b|\bslates?\b",
    "": r"\blofts?\b|\bladders?\b|\bstairs?\b|\bstaircase\b|\bporch\b|\bveranda\b|\bbalcony\b|\btrapdoors?\b|\bpartitions?\b|\bpillars?\b|\bstalls?\b",
}


class Finding(NamedTuple):
    check: str
    room: str
    said: str


def plans_apart(files: dict[Path, str]) -> Iterator[Finding]:
    for name in whole_houses.stale(files):
        yield Finding("plans", name.removesuffix(".json"), "the stored plan is not what this world and these words ask for")


def floors_apart(stored: dict[str, str], asked: dict[str, str]) -> Iterator[Finding]:
    for room in sorted(stored.keys() | asked.keys()):
        if stored.get(room) != asked.get(room):
            yield Finding("floors", room, f"the list says {stored.get(room, 'nothing')}, the finish asks for {asked.get(room, 'nothing')}")


def gap_at(spans: list[tuple[float, float]], along: float) -> tuple[float, float]:
    """The free length of a wall around a point; nothing where the point is closed."""
    if any(low < along < high for low, high in spans):
        return along, along
    return max((high for _, high in spans if high <= along), default=-float("inf")), min((low for low, _ in spans if low >= along), default=float("inf"))


def doorway_apart(plan: dict, framed: dict, ground: list[dict], side: str) -> str:
    """What is wrong with the doorway of a side, in metres: the record tells its place in the room's own frame, which the game stretches over the cells of the room."""
    east, north, width, _ = framed["way"]
    along, axis = (east * plan["size"][0], 0) if side in ("north", "south") else (-north * plan["size"][1], 2)
    wide = width * plan.get("scale", 1.0)
    boxes = [checks.extents(row) for row in (ground[at] for at in framed["rows"]) if row["shape"] == "box"]
    spans = [(box[axis], box[axis + 3]) for box in boxes if box[1] < KNEE < box[4]]
    low, high = gap_at(spans, along)
    if high - low < wide - CLOSE:
        return f"the way stands {along:.2f} m along the wall, where the plan leaves {max(0.0, high - low):.2f} m open of {wide:.2f} m"
    if high == float("inf") or low == -float("inf"):
        return f"the way stands {along:.2f} m along the wall, past its end"
    return "" if abs((low + high) / 2 - along) <= CLOSE else f"the way stands {along:.2f} m along the wall, the opening {(low + high) / 2:.2f} m"


def doorways_of(plan: dict) -> Iterator[tuple[str, dict, list[dict]]]:
    """Every doorway with the pieces of its side: those first seen, and those a player finds later, whose side is laid apart in `doors`."""
    for side, framed in plan["frames"][whole_plan.ROOM].items():
        if framed["way"]:
            yield side, framed, plan["miniature_ground"]
    for part in plan.get("doors", ()):
        yield part["side"], part["frames"][whole_plan.ROOM], part["ground"]


def doorways_apart(plans: dict[str, dict]) -> Iterator[Finding]:
    for room, plan in plans.items():
        for side, framed, ground in doorways_of(plan):
            if said := doorway_apart(plan, framed, ground, side):
                yield Finding("doorways", room, f"{side}: {said}")


def quotes_of(form: dict) -> list[str]:
    rows = [row for field, row in form.items() if field not in whole_record.UNSOURCED] + form["not_shown"]
    return [row["words"] for row in rows if isinstance(row.get("words"), str)]


def details_unmapped(room: str, form: dict, record: dict) -> Iterator[Finding]:
    """Parts of a house the room's words name that no field is built for, no thing in the room stands for and `not_shown` does not explain."""
    said = " ".join(record["text"].split())
    stands = {name for prop in record.get("look", {}).get("baked_props", []) for name in re.split(r"[_@]", prop["prop"])}
    told = [(at.start(), at.end()) for words in quotes_of(form) for at in re.finditer(re.escape(words), said)]
    for field, words in DETAILS.items():
        if field and field in form:
            continue
        for at in re.finditer(words, said, re.IGNORECASE):
            if not {at[0].lower(), at[0].lower().removesuffix("s"), re.sub("ves$", "f", at[0].lower())} & stands and not any(low <= at.start() and at.end() <= high for low, high in told):
                yield Finding("details", room, f'"{said[max(0, at.start() - 30):at.end() + 20]}": nothing is built for it and not_shown does not name it')


def suite_apart(name: str) -> list[Finding]:
    done = subprocess.run([sys.executable, "-m", "unittest", "-v", name], cwd=ROOT, capture_output=True, text=True, check=False)
    wrong = re.findall(r"^(?:FAIL|ERROR): (.+)$", done.stderr, re.MULTILINE)
    for skipped in re.findall(r"^.+ \.\.\. skipped .+$", done.stderr, re.MULTILINE):
        print("not looked at:", skipped)
    return [Finding("tests", name, said) for said in wrong or (["it did not run: " + done.stderr.strip()[-200:]] if done.returncode else [])]


def looked_at(site: whole_houses.Site, files: dict[Path, str], rooms: list[str]) -> list[Finding]:
    forms = whole_plan.forms()
    found = [*plans_apart(files), *floors_apart(json.loads(Path(whole_floors.OUT).read_text(encoding="utf-8")), whole_floors.compute())]
    found += doorways_apart({row["rooms"][0]: whole_houses.plan_of(row) for row in whole_houses.stored()})
    for room, form in forms.items():
        found += details_unmapped(room, form, site.records[room])
    return [one for one in found if not rooms or one.room == whole_houses.OUT.stem or set(one.room.split("-")) & set(rooms)]


def built_and_looked_at(ask: argparse.ArgumentParser, given: argparse.Namespace) -> list[Finding]:
    try:
        site = whole_houses.from_bake()
        if strange := set(given.rooms) - set(whole_plan.forms()):
            ask.error(f"no whole house stands at {', '.join(sorted(strange))}")
        files = site.files()
    except (whole_houses.NoHouse, whole_record.NoPlan) as refused:
        sys.exit(f"plans: {refused}")
    if given.write:
        print("written:", ", ".join(whole_houses.write(files)) or "no new plan")
        whole_floors.write()
    return looked_at(site, files, given.rooms)


def main() -> None:
    ask = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    ask.add_argument("rooms", nargs="*", metavar="ROOM", help="only what is found at these rooms; the tests always run whole")
    ask.add_argument("--world", type=Path, default=laid_town.WORLD)
    ask.add_argument("--write", action="store_true", help="build the plans and the floors first")
    ask.add_argument("--no-tests", action="store_true")
    given = ask.parse_args()
    if given.world.resolve() != laid_town.WORLD.resolve() and not given.no_tests:
        ask.error("the tests look at data/world only: give --no-tests with another --world")
    laid_town.WORLD = given.world
    with ThreadPoolExecutor(len(SUITES)) as pool:
        suites = [] if given.no_tests or given.write else [pool.submit(suite_apart, name) for name in SUITES]
        found = built_and_looked_at(ask, given)
        if given.write and not given.no_tests:
            suites = [pool.submit(suite_apart, name) for name in SUITES]
        found += [one for suite in suites for one in suite.result()]
    for one in found:
        print(f"{one.check}: {one.room}: {one.said}")
    sys.exit(f"{len(found)} findings" if found else None)


if __name__ == "__main__":
    main()
