#!/usr/bin/env python3
from __future__ import annotations

import argparse
import contextlib
import datetime
import fcntl
import json
import os
import re
import subprocess
import sys
import tempfile
import traceback
from dataclasses import asdict, dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from bake.shared import paths  # noqa: E402
from bake.shared.overlay_defaults import DEFAULTS, FOUND, HAND  # noqa: E402

ABOUT = """Does a hand layer stand two rooms in one place, or lose a place a hand gave? The one question every tool asks before
it writes, joins or hands over places (FIX.2523, docs/manual/map-edits.md "One room, one place").

    tools/hand_conflicts.py check [--layer=FILE] [--base=REV]   the checkout's layers, or FILE as the hand layer; with --base only
                                                                what the layers of REV did not hold already
    tools/hand_conflicts.py changed --base=REV                  the same, asked only where a file that places rooms changed since REV
    tools/hand_conflicts.py record --by=CHECK clash:KEY,KEY lost:KEY   a late check's hits into the list of hits, on main or a package's branch
    tools/hand_conflicts.py hits [--line]                       the list and its count; --line: one line naming them, nothing when there are none

A changed spec that is not applied is asked as if it were: on a scratch copy of the hand layer.
Exit 0 none, 1 conflicts, 2 the question could not be answered (found.json is older than the layers), 3 the check itself crashed."""
RES = "res://"
BUILDING_FIELDS = ("house_model", "house_in_place", "building")
PLACE_FIELDS = ("position", "local", "size")
WORLD = ""
KNOWN_LOST = "data/lost_places_known.json"
LAYOUT_SOURCES = (*DEFAULTS, "data/overlays/space_ids.json", KNOWN_LOST)
MAP_FOLDER = "data/map/"
SPEC_FILE = re.compile(r"tools/place_by_hand/[^/]+\.json")
SPEC = re.compile(r"\(tools/place_by_hand\.py, ([^)]+)\)")
NOT_ANSWERED = 2
CRASHED = 3
ADVICE = "place rooms with tools/place_by_hand.py (a spec, or `move`), which refuses this when it writes"


class NotAnswered(RuntimeError):
    pass


@dataclass(frozen=True)
class Conflict:
    kind: str
    rooms: tuple[str, ...]
    why: str
    placed_by: tuple[str, ...]
    words: str
    ids: tuple[str, ...] = ()

    def same(self) -> tuple:
        return self.kind, self.rooms, self.why


def laid_out(project: str, map_path: str, sources: dict[str, str]):
    from bake.layout_py import layout_land, layout_load, layout_spaces, map_layout, overlay_load, relief_scale, space_elevation, space_rules_load
    layers = [(name, sources.get(name.removeprefix(RES), name)) for name in overlay_load.shipped()]
    try:
        state = layout_load.load(map_path, project, {}, layers=layers)
    except space_rules_load.NotStored as why:
        raise NotAnswered(str(why)) from why
    layout = state.layout
    map_layout.put(layout, "_catalogue_ref", state.catalogue)
    settled = layout_spaces.settle_spaces(layout, state.extra["spaces"], state.rules, state.extra["positions"])
    layout_spaces.lay_out_spaces(layout, settled["holder"], state.rules, settled, state.overlay, state.space_types)
    relief_scale.apply(layout, state.overlay)
    layout_land.apply_elevation(layout, space_elevation.solve(state.catalogue, state.overlay, layout))
    return state


def hand_placed(layout, room: str) -> bool:
    from bake.layout_py import map_layout, room_positions
    if map_layout.hand_local(layout, room):
        return True
    line = map_layout.hand_position(layout, room)
    if line and not line["keep"]:
        return True
    return bool(room_positions.hand_size_line(layout, room, map_layout.space_of(layout, room)))


def lift_of(layout, room: str) -> float:
    from bake.layout_py import ground_choice, layout_land, map_layout
    space = map_layout.space_of(layout, room)
    if space == WORLD or (map_layout.realised(layout, room) and layout_land.land_rooms(layout, space)):
        return 0.0
    return ground_choice.raise_of(layout, room)


def clashing(layout) -> list[tuple[str, str]]:
    from bake.layout_py import land_read, map_layout, rect_index
    found = set()
    for room in sorted(layout.rooms, key=int):
        if not hand_placed(layout, room):
            continue
        frame = map_layout.space_of(layout, room)
        rect, storey = rect_index.authored_rect(layout, room), rect_index.authored_cell(layout, room)[2]
        for other in map_layout.taken_by(layout, rect, frame, storey, (room,)):
            if map_layout.space_of(layout, other) == frame and rect_index.same_band(lift_of(layout, room), lift_of(layout, other)) \
                    and not land_read.shares_by_design(layout, room, other, rect, rect_index.authored_rect(layout, other)):
                found.add(tuple(sorted((room, other), key=int)))
    return sorted(found, key=lambda pair: (int(pair[0]), int(pair[1])))


def dead_lines(data: dict, layout) -> list[dict]:
    from bake.layout_py import map_layout, room_positions, space_schema
    from bake.layout_py.space_ids import is_rejected
    turned_down = {str(space) for space, entry in data["spaces"].items() if is_rejected(entry)}
    found = []
    for stale in layout.places.stale:
        line = dict(stale, field=str(stale.get("field", "position")))
        if line["reason"] == "frame_undefined" and line["frame"] in turned_down:
            line["reason"] = "frame_rejected"
        found.append(line)
    for room, entry in data["rooms"].items():
        if not isinstance(entry, dict) or not isinstance(entry.get("size"), dict) or map_layout.resolve_key(layout, room) != room:
            continue
        frame = space_schema.size_frame(entry)
        frame = str(layout.superseded.get(frame, frame))
        if frame == str(map_layout.space_of(layout, room)):
            continue
        reason = "room_not_in_frame"
        if frame and (frame in turned_down or frame in layout.rejected):
            reason = "frame_rejected"
        elif frame and not map_layout.space(layout, frame):
            reason = "frame_undefined"
        if not room_positions.seed_answered(entry, "size", reason):
            found.append({"room": room, "field": "size", "frame": frame, "reason": reason})
    return sorted(found, key=lambda line: (line["field"], int(line["room"])))


def lost(data: dict, layout) -> dict[str, dict]:
    from bake.layout_py import map_layout
    seen, found = set(), {}
    for line in dead_lines(data, layout):
        room = str(line["room"])
        if room in layout.rooms and room not in seen and line["reason"] != "moved_by_map":
            seen.add(room)
            found[room] = line
    for line in layout.places.stale + layout.places.base_moved:
        room, frame = str(line["room"]), str(line["frame"])
        if room in seen or room not in layout.rooms:
            continue
        seen.add(room)
        if frame == map_layout.space_of(layout, room) or (frame != WORLD and not map_layout.space(layout, frame)):
            found[room] = line
    return found


def who_placed(entry: dict) -> str:
    for field in ("local", "position", "size"):
        line = entry.get(field)
        if not isinstance(line, dict):
            continue
        spec = SPEC.search(str(line.get("evidence", "")))
        if spec:
            return "spec " + spec.group(1)
        origin = str(line.get("origin", ""))
        return "geo " + origin if origin in ("macro", "relax") else "a line with no spec"
    return "the map"


def numbers(values) -> str:
    return ", ".join("%g" % round(float(value), 4) for value in values)


class Said:
    def __init__(self, state):
        from bake.shared import keys
        self.layout, self.rooms = state.layout, state.overlay.props["data"]["rooms"]
        self.key = lambda room: keys.room_key(room, str(self.layout.rooms[room]["server_id"] or ""))

    def placed_by(self, room: str) -> str:
        return who_placed(self.rooms.get(room) or {})

    def named(self, room: str) -> str:
        return "%s (%s, %s, placed by %s)" % (self.layout.rooms[room].get("name", ""), room, self.key(room), self.placed_by(room))

    def clash(self, pair: tuple[str, str]) -> Conflict:
        from bake.layout_py import godot_math, map_layout, rect_index
        first, second = (rect_index.authored_rect(self.layout, room) for room in pair)
        shared = godot_math.rect_intersection(first, second)
        frame = map_layout.space_of(self.layout, pair[0])
        words = "%s and %s stand in one place: cells %s, storey %d in %s, sharing %s from %s" % (
            self.named(pair[0]), self.named(pair[1]), " and ".join("%d, %d" % tuple(rect_index.authored_cell(self.layout, room)[:2]) for room in pair),
            rect_index.authored_cell(self.layout, pair[0])[2], frame or "the world", " by ".join("%g" % round(side, 4) for side in shared[2:]), numbers(shared[:2]))
        return Conflict("clash", tuple(self.key(room) for room in pair), "", tuple(self.placed_by(room) for room in pair), words, tuple(pair))

    def lost(self, room: str, line: dict) -> Conflict:
        from bake.layout_py import map_layout
        here = map_layout.space_of(self.layout, room) or "the world"
        made_in = line["frame"] or "the world"
        why = {"moved_by_map": "the cell it was placed from moved from %s to %s in %s" % (line.get("was"), line.get("now"), here),
               "frame_rejected": "its %s was made in %s, which is turned down" % (line.get("field", "position"), made_in),
               "frame_undefined": "its %s was made in %s, which nothing makes now" % (line.get("field", "position"), made_in),
               "room_not_in_frame": "its %s was made in %s, it is in %s now" % (line.get("field", "position"), made_in, here)}[line["reason"]]
        return Conflict("lost", (self.key(room),), line["reason"], (self.placed_by(room),), "%s lost its hand place: %s" % (self.named(room), why), (room,))


def known_lost(project: str) -> set[str]:
    path = Path(project, KNOWN_LOST)
    return set(json.loads(path.read_text(encoding="utf-8")).get("rooms", {})) if path.exists() else set()


def overlaid(project: str, map_path: str, sources: dict[str, str], specs: list[str], folder: str) -> list[Conflict]:
    import place_by_hand

    def gameless(ids, layer: str) -> dict:
        state = laid_out(project, map_path, {**sources, HAND: layer})
        dead = dead_lines(state.overlay.props["data"], state.layout)
        return {"rooms": {room: {"dead": [line for line in dead if str(line["room"]) == room]} for room in ids}}

    sources[HAND], faults = place_by_hand.overlaid(specs, sources.get(HAND) or str(Path(project, HAND)), folder, map_path, gameless)
    return [Conflict("spec", (Path(spec).name,), why, (), "%s cannot be applied: %s" % (Path(spec).name, why)) for spec, why in faults]


def answer(project: str = str(ROOT), map_path: str | None = None, sources: dict[str, str] | None = None, specs: list[str] | None = None) -> list[Conflict]:
    map_path, sources = map_path or paths.map_path(), dict(sources or {})
    with tempfile.TemporaryDirectory(prefix="hand_conflicts_") as folder:
        unapplied = overlaid(project, map_path, sources, specs, folder) if specs else []
        state = laid_out(project, map_path, sources)
    layout, said, known = state.layout, Said(state), known_lost(project)
    found = [said.clash(pair) for pair in clashing(layout)]
    for room, line in sorted(lost(state.overlay.props["data"], layout).items(), key=lambda item: int(item[0])):
        if said.key(room) not in known and room not in known:
            found.append(said.lost(room, line))
    return unapplied + found


def ask(layers: dict[str, dict | str] | None = None, specs: list[str] | None = None) -> list[Conflict]:
    with tempfile.TemporaryDirectory(prefix="hand_conflicts_") as folder:
        command = [sys.executable, str(Path(__file__).resolve()), "answer"]
        for index, (rel, layer) in enumerate(sorted((layers or {}).items())):
            path = Path(folder, "%d-%s" % (index, Path(rel).name))
            path.write_text(layer if isinstance(layer, str) else json.dumps(layer), encoding="utf-8")
            command.append("--source=%s=%s" % (rel, path))
        command += ["--spec=%s" % (ROOT / spec) for spec in specs or []]
        done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, env=dict(os.environ, PYTHONHASHSEED="0"))
    if done.returncode == NOT_ANSWERED:
        raise NotAnswered(done.stderr.strip())
    if done.returncode:
        raise RuntimeError("tools/hand_conflicts.py did not finish: %s" % done.stderr.strip()[-2000:])
    return [Conflict(row["kind"], tuple(row["rooms"]), row["why"], tuple(row["placed_by"]), row["words"], tuple(row["ids"])) for row in json.loads(done.stdout.splitlines()[-1])]


def made(before: dict[str, dict | str] | None, after: dict[str, dict | str] | None, own: set[str] = frozenset()) -> list[Conflict]:
    now = ask(after)
    if before is None or all(own.intersection(conflict.ids) for conflict in now):
        return now
    held = {conflict.same() for conflict in ask(before)}
    return [conflict for conflict in now if conflict.same() not in held or own.intersection(conflict.ids)]


def lines(conflicts: list[Conflict]) -> list[str]:
    return ["%s: %s" % (conflict.kind, conflict.words) for conflict in conflicts]


def joined(rel: str, base: str, ours: str, theirs: str, merged: str) -> list[str]:
    found = made({rel: ours}, {rel: merged})
    sides = [json.loads(text or "{}").get("rooms", {}) for text in (base, ours, theirs)]

    def side(key: str) -> str:
        was, mine, other = (rooms.get(key) for rooms in sides)
        changed = [name for name, entry in (("ours", mine), ("theirs", other)) if entry != was]
        return "%s: %s" % (key, "line changed by " + " and ".join(changed) if changed else "line changed by neither")

    return ["%s [%s]" % (line, "; ".join(side(key) for key in conflict.rooms)) for conflict, line in zip(found, lines(found), strict=True)]


def read_layer(rel: str, given: dict[str, dict | str]) -> dict:
    layer = given.get(rel)
    if layer is None:
        layer = (ROOT / rel).read_text(encoding="utf-8")
    return json.loads(layer or "{}") if isinstance(layer, str) else layer


def buildings(layers: list[dict]) -> dict[str, str]:
    found: dict[str, list] = {}
    for layer in layers:
        rooms = layer.get("rooms", {})
        for key, entry in rooms.items():
            model = {field: entry[field] for field in BUILDING_FIELDS if isinstance(entry, dict) and entry.get(field)}
            if model:
                found.setdefault(key, []).append(model)
        for entry in layer.get("spaces", {}).values():
            if isinstance(entry, dict) and entry.get("front") and (entry.get("model") or entry.get("house_model")):
                found.setdefault(str(entry["front"]).rsplit(" ", 1)[0], []).append({"front": entry["front"], "portals": entry.get("portals"), "model": entry.get("model")})
    for layer in layers:
        for key, entry in layer.get("rooms", {}).items():
            if key in found and isinstance(entry, dict):
                found[key] += [{field: entry[field].get("at") or entry[field].get("cells")} for field in PLACE_FIELDS if isinstance(entry.get(field), dict)]
    return {key: json.dumps(said, sort_keys=True) for key, said in found.items()}


def left_standing(before: dict[str, dict | str], after: dict[str, dict | str], rooms: dict[str, dict] | None = None) -> list[str]:
    was, now = (buildings([read_layer(rel, given) for rel in DEFAULTS if rel != FOUND]) for given in (before, after))
    gone = {key for key, said in was.items() if now.get(key) != said}
    held = {key: [str(prop.get("prop", "thing")) for prop in entry["hand"] if isinstance(prop, dict) and "at" in prop]
            for key, entry in read_layer(HAND, after).get("rooms", {}).items() if isinstance(entry, dict) and isinstance(entry.get("hand"), list)}
    if not gone or not any(held.values()):
        return []
    from bake.shared import keys, mapxml
    rooms = mapxml.read_map(paths.map_path()) if rooms is None else rooms
    cells = {keys.room_key(room, str(row.get("server") or "")): (int(row["x"]), int(row["y"]), int(row["z"]), "%s (%s)" % (row["name"], room)) for room, row in rooms.items()}
    found = []
    for key in sorted(gone & set(cells)):
        x, y, z, house = cells[key]
        for other, props in sorted(held.items()):
            at = cells.get(other)
            if props and at and max(abs(at[0] - x), abs(at[1] - y), abs(at[2] - z)) <= 1:
                found.append("the building of %s was taken away or moved, and its flat ground with it: look after the bake whether what stands by hand at %s still stands on the land: %s" % (
                    house, at[3], ", ".join("%d %s" % (props.count(one), one) for one in sorted(set(props)))))
    return found


def refuse(before: dict, after: dict, what: str) -> None:
    try:
        found = made(before, after)
    except NotAnswered as why:
        sys.exit("%s: refused, nothing is written: whether a room stands on another cannot be answered: %s" % (what, why))
    if found:
        sys.exit("%s: refused, nothing is written: %d conflicts:\n  %s" % (what, len(found), "\n  ".join(lines(found))))
    for line in left_standing(before, after):
        print("%s: WARNING: %s" % (what, line), file=sys.stderr)


def sources_at(rev: str, rels: list[str]) -> dict[str, str]:
    found = {}
    for rel in rels:
        done = subprocess.run(["git", "show", "%s:%s" % (rev, rel)], cwd=ROOT, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        if done.returncode == 0:
            found[rel] = done.stdout
    return found


def asked_of(rel: str) -> bool:
    return rel in LAYOUT_SOURCES or rel.startswith(MAP_FOLDER) or bool(SPEC_FILE.fullmatch(rel))


def specs_of(rev: str, rels: list[str]) -> list[str]:
    if not any(SPEC_FILE.fullmatch(rel) for rel in rels):
        return []
    import place_by_hand
    return [path for path in place_by_hand.changed_specs(rev, None, str(ROOT)) if path in rels]


def since(rev: str, changed: list[str]) -> tuple[list[Conflict], list[Conflict]]:
    specs = specs_of(rev, changed)
    asked = [rel for rel in changed if asked_of(rel) and not SPEC_FILE.fullmatch(rel)]
    now = ask(specs=specs) if asked or specs else []
    if not now or not set(asked) <= set(DEFAULTS):
        return now, []
    held = {conflict.same() for conflict in ask(sources_at(rev, asked))}
    return [one for one in now if one.same() not in held], [one for one in now if one.same() in held]


def hits_path() -> Path:
    return Path(os.environ.get("PLACING_HITS") or os.path.join(paths.storage(), "placing-hits", "hits.json"))


def read_hits() -> list[dict]:
    path = hits_path()
    return json.loads(path.read_text(encoding="utf-8"))["hits"] if path.exists() else []


def git_line(*arguments: str) -> str:
    done = subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=60)
    return done.stdout.strip() if done.returncode == 0 else ""


def written_in(key: str) -> str:
    with contextlib.suppress(subprocess.TimeoutExpired):
        said = git_line("blame", "-s", "-L", '/^[[:space:]][[:space:]]"%s": {/,/^[[:space:]][[:space:]]}/' % key, "--", HAND).splitlines()
        commits = [line.split()[0].lstrip("^") for line in said if re.search(r'"(?:position|local|size)": ', line)]
        return commits[0] if commits else ""
    return ""


def late_branch() -> str:
    branch = git_line("rev-parse", "--abbrev-ref", "HEAD")
    return branch if branch == "main" or branch.startswith("land/") else ""


@contextlib.contextmanager
def hits_locked(path: Path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "a", encoding="utf-8") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def same_placing(hit: dict, kind: str, by_commit: dict[str, str], branch: str) -> bool:
    if hit["kind"] != kind or set(hit["rooms"]) != set(by_commit):
        return False
    return (branch != "main" and hit.get("branch") == branch) or dict(zip(hit["rooms"], hit["written_in"], strict=True)) == by_commit


def record(conflicts: list[Conflict], by: str) -> list[dict]:
    branch = late_branch()
    if not branch:
        return read_hits()
    path = hits_path()
    with hits_locked(path):
        hits = read_hits()
        for conflict in conflicts:
            by_commit = {room: written_in(room) for room in conflict.rooms}
            if any(same_placing(hit, conflict.kind, by_commit, branch) for hit in hits):
                continue
            hits.append({"date": datetime.date.today().isoformat(), "commit": git_line("rev-parse", "--short=10", "HEAD"), "branch": branch, "found_by": by,
                         "kind": conflict.kind, "rooms": list(conflict.rooms), "placed_by": list(conflict.placed_by),
                         "written_in": list(by_commit.values())})
        with tempfile.NamedTemporaryFile("w", dir=path.parent, suffix=".new", delete=False, encoding="utf-8") as fresh:
            fresh.write(json.dumps({"count": len(hits), "hits": hits}, indent=1) + "\n")
        os.replace(fresh.name, path)
    return hits


def hits_text(hits: list[dict]) -> str:
    said = ["places that slipped past the tools: %d (it should stay 0)" % len(hits)]
    said += ["  %s %s %s, placed by %s, written in %s, found by %s at %s on %s" % (
        hit["date"], hit["kind"], " and ".join(hit["rooms"]), " and ".join(hit["placed_by"]), " and ".join(one or "no line" for one in hit["written_in"]),
        hit["found_by"], hit["commit"], hit.get("branch") or "a branch not stored") for hit in hits]
    if hits:
        said.append("  each needs a ticket that names the way in and closes it: python3 tools/task_index.py new --kind=fix --title=\"A room was placed on another by WAY\"")
    return "\n".join(said)


def hits_line(hits: list[dict]) -> str:
    named = "; ".join("%s %s on %s" % (hit["kind"], " and ".join(hit["rooms"]), hit.get("branch") or "a branch not stored") for hit in hits)
    return "placing hits open: %d: %s (hits.json; each needs its ticket)" % (len(hits), named) if hits else ""


def late(by: str, conflicts: list[Conflict]) -> str:
    said = [*lines(conflicts), hits_text(record(conflicts, by))]
    if not late_branch():
        said.append("  these are not counted: only main and a package's branch count")
    return "\n".join(said)


def named_hits(said: list[str], rooms: dict[str, dict]) -> list[Conflict]:
    found = []
    for word in said:
        kind, _, keys = word.partition(":")
        named = tuple(keys.split(","))
        if kind not in ("clash", "lost") or len(named) != (2 if kind == "clash" else 1):
            sys.exit("a hit is clash:KEY,KEY or lost:KEY, not %s" % word)
        found.append(Conflict(kind, named, "", tuple(who_placed(rooms.get(key) or {}) for key in named), ""))
    return found


def check(layer: str, base: str) -> int:
    after = {HAND: Path(layer).read_text(encoding="utf-8")} if layer else {}
    try:
        found = made(sources_at(base, list(DEFAULTS)) if base else None, after)
    except NotAnswered as why:
        print("hand_conflicts: NOT ANSWERED: %s" % why, file=sys.stderr)
        return NOT_ANSWERED
    for line in lines(found):
        print(line)
    print("hand_conflicts: %d conflicts%s" % (len(found), "; " + ADVICE if found else ""))
    return 1 if found else 0


def changed(base: str) -> int:
    if not git_line("rev-parse", "--verify", "--quiet", base + "^{commit}"):
        print("hand_conflicts: NOT ANSWERED: no commit %s here" % base, file=sys.stderr)
        return NOT_ANSWERED
    files = git_line("diff", "--name-only", "--no-renames", base, "--").splitlines()
    if not any(asked_of(rel) for rel in files):
        print("hand_conflicts: not asked, nothing that places rooms changed since %s" % base)
        return 0
    try:
        new, held = since(base, files)
    except NotAnswered as why:
        print("hand_conflicts: NOT ANSWERED: %s" % why, file=sys.stderr)
        return NOT_ANSWERED
    for line in lines(new):
        print(line)
    for line in lines(held):
        print("held already at %s: %s" % (base, line))
    print("hand_conflicts: %d new conflicts since %s%s" % (len(new), base, "; " + ADVICE if new else ""))
    return 1 if new else 0


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=ABOUT, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    checked = commands.add_parser("check")
    checked.add_argument("--layer", default="")
    checked.add_argument("--base", default="")
    commands.add_parser("changed").add_argument("--base", required=True)
    answered = commands.add_parser("answer")
    answered.add_argument("--source", action="append", default=[])
    answered.add_argument("--spec", action="append", default=[])
    recorded = commands.add_parser("record")
    recorded.add_argument("--by", required=True)
    recorded.add_argument("hit", nargs="+")
    commands.add_parser("hits").add_argument("--line", action="store_true")
    given = parser.parse_args(arguments)
    try:
        return run(given)
    except Exception:
        traceback.print_exc()
        print("hand_conflicts: CRASHED: no answer, and no conflict is claimed", file=sys.stderr)
        return CRASHED


def run(given: argparse.Namespace) -> int:
    if given.command == "check":
        return check(given.layer, given.base)
    if given.command == "changed":
        return changed(given.base)
    if given.command == "hits":
        print(hits_line(read_hits()) if given.line else hits_text(read_hits()))
        return 0
    if given.command == "record":
        rooms = json.loads((ROOT / HAND).read_text(encoding="utf-8")).get("rooms", {})
        print(hits_text(record(named_hits(given.hit, rooms), given.by)))
        return 0
    try:
        found = answer(sources=dict(source.split("=", 1) for source in given.source), specs=given.spec)
    except NotAnswered as why:
        print(why, file=sys.stderr)
        return NOT_ANSWERED
    print(json.dumps([asdict(conflict) for conflict in found]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
