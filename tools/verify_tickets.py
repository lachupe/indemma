#!/usr/bin/env python3
"""Verify landed tickets by pictures or their recorded test-only evidence.

    python3 tools/verify_tickets.py capture [IDS... | --stage=shots] [--out=DIR] [--plan-only] [--local]
    python3 tools/verify_tickets.py judge DIR                 # the brief for the verifier agent, who writes DIR/verdicts.json
    python3 tools/verify_tickets.py apply DIR/verdicts.json   # on the records branch at once: pass -> stage user, fail -> open backlog,
                                                              # retake (weak, not judged) -> stays at shots, the view named
    python3 tools/verify_tickets.py apply --trial DIR/verdicts.json   # a trial's pictures: kept, stand when the landed print equals
    python3 tools/verify_tickets.py prove ID [ID...]          # landed prove_by tests green on main -> proven, done
`capture` reads each ticket (the request's viewed/current room, rooms named in the title, the user's words and the last
broken acceptance, the sides named: north ... up, down), plans per room a play view towards each named side, the eyes facing
that side, an overview and a close view, and takes them all in ONE off-screen Godot (tools/verify_capture.sh, a Light job after
the running package releases its lock) on the test machine (VERIFY_SSH, default "ssh TEST_HOST", tools/machine.sh --test-host; its checkout VERIFY_DIR,
default ~/mume/indemma, i.e. landed main) or here with --local. It writes DIR/<ID>/{<room>-<view>.png, ticket.md} and
DIR/index.json. verdicts.json: {"ID": {"verdict": "pass"|"fail"|"retake", "reason": "...", "look_at": "..."}}: the verifier
answers one question, JUDGE_QUESTION, against the user's exact words and the request picture.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(os.environ.get("VT_ROOT") or Path(__file__).resolve().parent.parent)
sys.path.insert(0, str(ROOT / "tools"))
import records  # noqa: E402
import task_index  # noqa: E402
import accept  # noqa: E402
import room_changes  # noqa: E402
import land_stages
import verification_routes as routes

def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True).stdout


def landings(rows: list[dict]) -> dict[str, dict]:
    """Per record id: its landing, read from the record's `landed: "<sha> <day>"` (FIX.791: written only by the landing,
    from a commit's `Fixes:` trailer). No commit message or file name is read for ticket ids: a filing, verdict or
    triage commit that names an id is no landing."""
    found: dict[str, dict] = {}
    for row in rows:
        match = task_index.LANDED_FIELD.match(str(row.get("landed", "")))
        if match:
            found[row["id"]] = {"last": match[1], "last_day": match[2]}
    return found


MEASURE_BEFORE = re.compile(r"(?:\b(?!(?:MUME|ROOM|ROOMS|DOWN|NORTH|SOUTH|EAST|WEST|NORTHEAST|NORTHWEST|SOUTHEAST|SOUTHWEST)\s)[A-Z]{3,}\s+|"
                            r"(?:(?<![-=])[><]=?|[<>]=|~|(?<![<>])=)\s*|\d\s+of\s+|\b(?:no|all|within|against|its)\s+)$")
MEASURE_AFTER = re.compile(r"\s*x\s*\d|\.\d|\s*(?:ms|s|px|MB|GB|KB|fps|Hz|%|frames|bytes|points|cuts|tests|tickets)(?!\w)")
NUMBER_RUN = re.compile(accept.NO_ROOM_BEFORE + r"(\d+(?:,\d+)*)(?!\w)")


def title_rooms(title: str, names: dict[str, str] | None) -> list[str]:
    """The bare numbers of a title that are rooms: a run joined by commas only when every number in it is a 4-6 digit
    room of the map; none where a measure stands before or after it."""
    found = []
    for run in NUMBER_RUN.finditer(title):
        parts = run[1].split(",")
        if (all(re.fullmatch(r"\d{4,6}", p) and not (len(p) == 4 and p.startswith("20")) and accept.is_room(p, "", names)
                for p in parts)
                and not MEASURE_BEFORE.search(title[:run.start()]) and not MEASURE_AFTER.match(title[run.end():])):
            found += parts
    return found


def rooms_of(text: str, names: dict[str, str] | None = None) -> list[str]:
    ctx = re.search(r"```json\n(.*?)\n```", text, re.S)
    out: list[str] = []
    if ctx:
        try:
            doc = json.loads(ctx.group(1))
            c = doc.get("context", {})
            out += [str(c[k]) for k in ("viewed_room", "current_room") if c.get(k)]
        except ValueError:
            pass
    title = re.sub(r"^\S+\s*", "", re.search(r"^# (.+)$", text, re.M)[1])
    out += accept.rooms_in_text(title, names)
    out += title_rooms(title, names)
    seen = []
    for r in out:
        if r not in seen:
            seen.append(r)
    return seen[:6]


BEARINGS = {"north": 0, "northeast": 45, "east": 90, "southeast": 135, "south": 180, "southwest": 225, "west": 270,
            "northwest": 315}
SHORT = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down", "ne": "northeast", "nw": "northwest",
         "se": "southeast", "sw": "southwest"}
SIDE_WORD = re.compile(r"\b(north(?:east|west)?|south(?:east|west)?|east(?:ern)?|west(?:ern)?|northern|southern|up|upper|"
                       r"above|down|below)\b|\b\d([nsewud]|ne|nw|se|sw)\b", re.I)
SIDE_NORMAL = {"northern": "north", "southern": "south", "eastern": "east", "western": "west", "upper": "up", "above": "up",
               "below": "down"}
MAX_ROOMS = 3
MAX_VIEWS = 0
JUDGE_QUESTION = "Is what the user's words ask visible in these pictures, yes or no, and where?"
JUDGE_RULE = (f"Answer ONE question per ticket: {JUDGE_QUESTION} Yes is `pass` (say where: room, side, picture); no is "
              "`fail` (say where it is not). Pass only if the room now matches the user's words (their exact words), the whole room. When no "
              "picture shows the place the words name, it is neither: write `retake` with `look_at` naming the missing "
              "view (room, side, eye height). 'Weak', 'not judged' and 'unsure' are not verdicts: a pass that says so is "
              "a retake and never reaches the user. A green gate, the fix's own Outcome note or a plausible picture is no "
              "pass: hold each picture against the words.")
RETAKE_VERDICTS = {"retake", "weak", "not judged", "not-judged", "unsure", "pass (weak)", "weak pass"}
WEAK_WORDS = re.compile(r"\b(weak|not judged|unsure|not sure|cannot (?:see|tell)|can't (?:see|tell)|does not stand out|"
                        r"hard to (?:see|tell)|from this (?:eye|view)|unclear)\b", re.I)


def kind_of(verdict: dict) -> str:
    """pass, fail or retake: the one reading of a verdict entry (a weak pass is a retake)."""
    word = " ".join(str(verdict.get("verdict", "")).lower().split())
    if word in RETAKE_VERDICTS or (word == "pass" and WEAK_WORDS.search(str(verdict.get("reason", "")))):
        return "retake"
    return word


def sections(text: str, prefix: str) -> list[str]:
    """The bodies of the record's `## PREFIX...` sections, in order (heading included)."""
    return [m.group(0).strip() for m in re.finditer(rf"^## {re.escape(prefix)}.*?(?=^## |\Z)", text, re.M | re.S)]


CHECK_HEADING = re.compile(r"^## (?:Checked|Evidence check|State)\b[^\n]*?(\d{4}-\d{2}-\d{2})", re.M)


def latest_check(text: str) -> str:
    """The record's newest dated `## Checked`, `## Evidence check` or `## State` section ('' when none)."""
    found = []
    for match in re.finditer(r"^## .*?(?=^## |\Z)", text, re.M | re.S):
        heading = CHECK_HEADING.match(match[0])
        if heading:
            found.append((heading[1], match.start(), match[0].strip()))
    return max(found)[2] if found else ""


def check_note(brief: dict) -> str:
    if not brief.get("check"):
        return ""
    return ("The newest check of this ticket, read before the verdict (it says where to look and what is expected; it is "
            "no proof, and a picture must still show it):\n\n"
            + "".join(f"> {line}\n" if line else ">\n" for line in brief["check"].splitlines()) + "\n")


def sides_of(words: str) -> list[str]:
    out = []
    for m in SIDE_WORD.finditer(words):
        word = (m[1] or "").lower()
        side = SIDE_NORMAL.get(word, word) if word else SHORT[m[2].lower()]
        side = {"eastern": "east", "western": "west"}.get(side, side)
        if side not in out:
            out.append(side)
    return out


CLAUSE_SPLIT = re.compile(r"(?<=[.!?])\s+|\n+|;\s*|,?\s+(?:and\s+)?then\b\s*|,\s*but\s+|,?\s+(?:and\s+)?also\b\s*|,?\s+plus\s+",
                          re.I)
CLAUSE_MIN_WORDS = 3


def clauses_of(words: str) -> list[str]:
    """The asks in the user's request words, in order: one clause per ask, at least CLAUSE_MIN_WORDS words each."""
    out: list[str] = []
    for piece in CLAUSE_SPLIT.split(words.strip()):
        piece = piece.strip(" ,.;:-")
        if not piece:
            continue
        if out and len(piece.split()) < CLAUSE_MIN_WORDS:
            out[-1] = f"{out[-1]}, {piece}"
        else:
            out.append(piece)
    if len(out) > 1 and len(out[0].split()) < CLAUSE_MIN_WORDS:
        out[:2] = [f"{out[0]}, {out[1]}"]
    return out


def unanswered_clauses(brief: dict, verdict: dict) -> list[str]:
    """The clauses of a multi-ask request a pass does not answer "yes" (empty when it answers each, or the ticket has one
    ask). `verdict["clauses"]` is one answer per clause, in order, each starting with yes or no."""
    clauses = brief.get("clauses") or []
    if len(clauses) < 2:
        return []
    answers = verdict.get("clauses")
    answers = answers if isinstance(answers, list) else []
    return [f"{n} '{c}'" for n, c in enumerate(clauses, 1)
            if n > len(answers) or not re.match(r"\s*yes\b", str(answers[n - 1]), re.I)]


def ticket_brief(row: dict, text: str) -> dict:
    """What a verifier needs of one record: rooms, the user's words, sides named, the fix's Outcome note."""
    request = accept.request_block(text)
    words = str(request.get("description") or "").strip()
    if not words:
        goal = sections(text, "Goal")
        words = re.sub(r"^# \S+\s*(—\s*)?", "", "# " + row["title"]) + ("\n\n" + goal[0].split("\n", 1)[-1].strip() if goal else "")
    broken = [s for s in sections(text, "Acceptance") if ": broken" in s.split("\n", 1)[0]]
    failed = sections(text, "Verification")
    last_broken = ""
    if broken:
        lines = broken[-1].split("\n")[1:]
        last_broken = "\n".join(re.sub(r"^> ?", "", l) for l in lines if not l.startswith("The user's words")).strip()
    user_words = words + ("\n\nThe user's last 'broken': " + last_broken if broken else "")
    side_words = (str(request.get("description") or "") or row["title"]) + "\n" + last_broken
    outcome = (sections(text, "Outcome") or sections(text, "Handoff") or [""])[-1]
    room, name = accept.room_of(request)
    rooms = [room] if room else []
    rooms += [r for r in rooms_of(text) if r not in rooms]
    rooms += [r for r in accept.rooms_in_text(row["title"] + "\n" + (broken[-1] if broken else "")) if r not in rooms]
    if not rooms:
        prose = re.sub(r"^## Verification.*?(?=^## |\Z)", "", text, flags=re.M | re.S)
        rooms = accept.rooms_in_text(prose)
        name = accept.sample_room(prose)[1]
    picture = request.get("picture")
    retake = last_retake(text)
    angles = sides_of(side_words) + [v for line in VIEWS_LINE.findall(text) for v in line.split() if v == "far"]
    if retake and "verification" in row:
        requested = sides_of(retake)
        if re.search(r"\bfar\b", retake, re.I):
            requested.append("far")
        angles = list(dict.fromkeys(requested + angles))
    return {"camera_room": room, "landed": row.get("landed"), "condition": row.get("verification", {}).get("visual"),
            "id": row["id"], "kind": row["kind"], "title": row["title"], "stage": row.get("stage", ""),
            "status": row["status"], "rooms": rooms[:MAX_ROOMS], "room_name": name, "words": user_words,
            "clauses": clauses_of(str(request.get("description") or "")),
            "sides": angles,
            "outcome": outcome, "earlier_failures": len(failed), "path": row["path"],
            "request_picture": request_picture(text), "camera": picture.get("camera") if isinstance(picture, dict) else {},
            "changed": room_changes.changed(row["id"]),
            "retake": retake, "check": latest_check(text)}


def last_retake(text: str) -> str:
    """The view the last `## Retake` section asks for ('' when none): the next capture's verifier is shown it."""
    found = sections(text, "Retake")
    match = re.search(r"^Missing view: (.+)$", found[-1], re.M) if found else None
    return match[1].strip() if match else ""


def request_picture(text: str) -> str:
    """The player's picture when asking, kept with the ticket (tools/finds.py, FIX.791 step 5), as a path on this machine;
    empty when the ticket has none or this machine does not hold keep/. Read by finds.kept_pictures(), its one reader."""
    import finds  # noqa: PLC0415
    found = finds.kept_pictures(text)["request"]
    return str(found) if found else ""


def views_for(ident: str, room: str, sides: list[str]) -> list[tuple[str, str]]:
    """(picture stem, #view spec) for one room: play view(s), eyes on each named side, overview, close."""
    flat = [s for s in sides if s in BEARINGS][:2]
    tag = ident.replace(".", "_")
    out = []
    for side in flat or ["north", "south"]:
        out.append((f"{room}-play-{side}", f"{tag}__{room}-play-{side}:{room}:orbit:{BEARINGS[side]}:0.7:46"))
    for side in flat:
        if side in ("north", "east", "south", "west"):
            out.append((f"{room}-side-{side}", f"{tag}__{room}-side-{side}:{room}:side:{side}"))
    yaw = BEARINGS[flat[0]] if flat else 0
    if "up" in sides:
        out.append((f"{room}-up", f"{tag}__{room}-up:{room}:orbit:{yaw}:0.3:30"))
    if "down" in sides:
        out.append((f"{room}-down", f"{tag}__{room}-down:{room}:orbit:{yaw}:1.35:14"))
    out.append((f"{room}-overview", f"{tag}__{room}-overview:{room}:orbit:{yaw}:1.1:120"))
    out.append((f"{room}-close", f"{tag}__{room}-close:{room}:orbit:{yaw}:0.9:16"))
    if "far" in sides:
        out.append((f"{room}-far", f"{tag}__{room}-far:{room}:orbit:{yaw}:1.1:300"))
    return out


SETUP_LINE = re.compile(r"^Capture set-up:\s*(.+)$", re.M)
VIEWS_LINE = re.compile(r"^Capture views:\s*(.+)$", re.M)
ONLY_LINE = re.compile(r"^Capture only:\s*yes\b", re.M | re.I)
VIEW_FORMS = {"eyes": (1, 2, None), "orbit": (3, 3, None), "side": (1, 1, {"north", "east", "south", "west"}),
              "outside": (1, 2, None), "way": (1, 1, {"up", "down"})}


def record_views(ident: str, text: str) -> list[tuple[str, str]]:
    """(picture stem, #view spec) for each `Capture views: ROOM KIND ARGS` line of a record (VIEW_FORMS: eyes BEARING
    [PITCH], orbit BEARING PITCH SIZE, side DIR, outside DIR [DIST], way up|down), in the record's order; a line of
    other words (`far`) is read by ticket_brief."""
    tag = ident.replace(".", "_")
    out = []
    for line in VIEWS_LINE.findall(text):
        words = line.split()
        if len(words) < 2 or not words[0].isdigit() or words[1] not in VIEW_FORMS:
            continue
        room, kind, args = words[0], words[1], words[2:]
        low, high, allowed = VIEW_FORMS[kind]
        if not low <= len(args) <= high or (allowed and args[0] not in allowed):
            raise ValueError(f"{ident}: 'Capture views: {line.strip()}' is not a {kind} view")
        stem = f"{room}-{kind}-" + "-".join(args)
        out.append((stem, f"{tag}__{stem}:{room}:{kind}:" + ":".join(args)))
    return out
SETUP_WORDS = [
    (re.compile(r"\b(hud|corner|banner|panel|menu|button|tooltip|clock|status bar|stats bar|vitals)\b", re.I), "#hud show"),
    (re.compile(r"\b(mobs?|innkeeper|shopkeeper|keeper|guard|npc|figures?|crowd|merchant|people)\b", re.I), "#mobs theory"),
    (re.compile(r"(?<!last )\b(night(?!'s|[- ](?:plan|run|batch|session|shift|work|queue|bake)s?\b)|midnight|dusk|dark sky)\b",
                re.I), "#hour 22"),
    (re.compile(r"\b(winter|snow(?:y|fall)?)\b", re.I), "#season winter"),
]
NOON = "12.5"
RESETS = {"hud": "#hud hide", "open": "#close all", "mobs": "#mobs off", "hour": f"#hour {NOON}", "season": "#season default",
          "weather": "#weather clear", "discovery": "#discovery off", "ground": "#ground off"}


def setups_of(text: str, words: str) -> list[list[str]]:
    """The set-ups a ticket's pictures need, each a list of console lines: one per "Capture set-up:" line of the record
    (commands split by ";"; several lines, several passes over the views), else one from the user's words (SETUP_WORDS)."""
    explicit = [[c.strip() for c in m[1].split(";") if c.strip().startswith("#")] for m in SETUP_LINE.finditer(text)]
    if explicit:
        return explicit
    return [[command for pattern, command in SETUP_WORDS if pattern.search(words)]]


def resets_of(setup: list[str]) -> list[str]:
    """The console lines that undo `setup`, once each, in a fixed order."""
    verbs = {line.split()[0].lstrip("#") for line in setup}
    return [RESETS[v] for v in RESETS if v in verbs]


def ticket_md(brief: dict, pictures: list[str]) -> str:
    quoted = "\n".join("> " + line if line else ">" for line in brief["words"].splitlines())
    return (f"# {brief['id']}: {brief['title']}\n\nRooms: {', '.join(brief['rooms']) or 'none found'}"
            f"{' (' + brief['room_name'] + ')' if brief['room_name'] else ''}; sides named: "
            f"{', '.join(brief['sides']) or 'none'}; stage {brief['stage'] or '-'}; record {brief['path']}\n"
            f"Set up for the pictures: {', '.join(brief.get('setup') or []) or 'nothing (HUD hidden, noon, clear, no mobs)'}\n\n"
            f"## The user's words\n\n{quoted}\n\n## The fix's note\n\n{brief['outcome'] or '(no Outcome section)'}\n\n{check_note(brief)}"
            "## Pictures\n\n" + "".join(f"- {p}\n" for p in pictures) + f"\n## Rule\n\n{JUDGE_RULE}\n")


def plan_capture(ids: list[str], stage: str | None, out: Path, root: Path = ROOT) -> dict:
    """DIR/views.txt (one --view spec a line), DIR/<ID>/ticket.md and DIR/index.json for the chosen tickets."""
    records = task_index.load(root)
    by_id = task_index.by_id(records)
    unknown = [i for i in ids if i not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids: " + ", ".join(unknown))
    chosen = [by_id[i] for i in by_id.all_current(ids)]
    if stage:
        chosen += [r for r in records if r.get("stage") == stage and r["status"] not in task_index.FINAL and r not in chosen]
    skipped = [r["id"] for r in chosen if r.get(land_stages.PROVE_FIELD)]
    if skipped:
        print(f"capture: test-only, no pictures (python3 tools/verify_tickets.py prove {' '.join(skipped)})", file=sys.stderr)
    chosen = [r for r in chosen if not r.get(land_stages.PROVE_FIELD)]
    for row in chosen:
        if not routes.pictured(root, row, (root / row["path"]).read_text()):
            raise ValueError(f"{row['id']}: not ready for visual verification")
    out.mkdir(parents=True, exist_ok=True)
    tickets, specs = [], []
    for row in chosen:
        text = (root / row["path"]).read_text()
        brief = ticket_brief(row, text)
        named = accept.named_rooms(text)
        brief["scope"] = routes.visual_scope(text)
        stored = routes.request_cameras(root, row, text).cameras
        if "verification" in row:
            brief["rooms"] = routes.visual_rooms(text) or list(dict.fromkeys(c.room for c in stored if c.room))
            if not brief["rooms"]:
                raise ValueError(f"{row['id']}: missing capture room")
        elif named:
            brief["rooms"] = named[:MAX_ROOMS]
        setups = setups_of(text, brief["words"])
        brief["setup"] = [line for setup in setups for line in setup]
        own = record_views(row["id"], text)
        only = bool(own) and bool(ONLY_LINE.search(text))
        brief["asked"] = [stem for stem, _ in own]
        views, taken, tag = [], {}, row["id"].replace(".", "_")
        for camera in stored:
            if camera.pose and camera.room:
                number = sum(stem.startswith(f"{camera.room}-player") for stem in taken.values()) + 1
                taken[camera.key] = f"{camera.room}-player{number if number > 1 else ''}"
                own.append((taken[camera.key], f"{tag}__{taken[camera.key]}:{camera.room}:pose:{camera.pose}"))
        for room in brief["rooms"] if not only else []:
            options = views_for(row["id"], room, brief["sides"])
            if "verification" in row and any(stem.startswith(f"{room}-player") for stem in taken.values()) and not brief["retake"]:
                options = [v for v in options if v[0].endswith(("-overview", "-up", "-down", "-far"))
                           or "-side-" in v[0]]
            views.extend(options)
        if MAX_VIEWS:
            kinds = ("-player", "-play-", "-overview", "-close", "-far", "-side-", "-up", "-down")
            kind = lambda v: next((k for k in kinds if k in v[0]), "")
            first = [next(v for v in views if kind(v) == k) for k in kinds if any(kind(v) == k for v in views)]
            views = (first + [v for v in views if v not in first])[:max(MAX_VIEWS - len(own), 0)]
        views = own + views
        if "verification" in row and not only and any(not any(stem == f"{room}-overview" for stem, _ in views)
                                         for room in brief["rooms"]):
            raise ValueError(f"{row['id']}: raise --max-views to include each whole room")
        if "verification" in row and not only and "far" in brief["sides"] and any(
                not any(stem == f"{room}-far" for stem, _ in views) for room in brief["rooms"]):
            raise ValueError(f"{row['id']}: raise --max-views to include the requested far view")
        brief["pictures"] = []
        brief["cameras"] = [{"key": c.key, "pictures": []} for c in stored]
        for number, setup in enumerate(setups, 1):
            mark = f"-s{number}" if len(setups) > 1 else ""
            passed = [(stem.replace("-", mark + "-", 1), spec.replace("-", mark + "-", 1)) for stem, spec in views]
            brief["pictures"] += [f"{row['id']}/{stem}.png" for stem, _ in passed]
            for camera in brief["cameras"]:
                stem = taken.get(camera["key"], "").replace("-", mark + "-", 1)
                camera["pictures"] += [f"{row['id']}/{stem}.png"] if stem else []
            if passed:
                specs += ["@" + line.lstrip("#") for line in setup]
                specs += [spec for _, spec in passed]
                specs += ["@" + line.lstrip("#") for line in resets_of(setup)]
        (out / row["id"]).mkdir(exist_ok=True)
        (out / row["id"] / "ticket.md").write_text(ticket_md(brief, brief["pictures"]))
        tickets.append(brief)
    if specs:
        first = next(s for s in specs if not s.startswith("@")).split(":")[1]
        specs.insert(0, f"warmup:{first}:orbit:0:1.1:120")
        specs.insert(0, f"@hour {NOON}")
    (out / "views.txt").write_text("".join(s + "\n" for s in specs))
    index = {"schema": 1, "created": time.strftime("%Y-%m-%d %H:%M"), "views": sum(len(t["pictures"]) for t in tickets),
             "head": None, "tickets": tickets}
    (out / "index.json").write_text(json.dumps(index, indent=1, ensure_ascii=False))
    return index


def sort_pictures(out: Path, raw: Path) -> list[str]:
    """Move RAW/<ID_n>__<stem>.png to OUT/<ID>/<stem>.png; return the planned pictures that are missing."""
    for png in raw.glob("*__*.png"):
        tag, stem = png.stem.split("__", 1)
        ident = tag.replace("_", ".", 1)
        (out / ident).mkdir(exist_ok=True)
        png.replace(out / ident / f"{stem}.png")
    index = json.loads((out / "index.json").read_text())
    return [p for t in index["tickets"] for p in t["pictures"] if not shown(out / p)]


BLANK_BYTES = 20000


def shown(path: Path) -> bool:
    """The picture exists and is not blank."""
    return path.exists() and path.stat().st_size >= BLANK_BYTES


def run_capture(out: Path, local: bool, timeout: int | None) -> int:
    """One Godot for every view in OUT/views.txt, here or on the test machine; the pictures end in OUT/<ID>/."""
    script = ROOT / "tools/verify_capture.sh"
    index = json.loads((out / "index.json").read_text())
    if not index["views"]:
        print("no views to take (no ticket with a room)")
        return 0
    env = {**os.environ, **({"VERIFY_TIMEOUT": str(timeout)} if timeout else {})}
    if local:
        p = subprocess.run(["bash", str(script), str(out / "views.txt"), str(out / "raw"), str(ROOT)], env=env,
                           capture_output=True, text=True)
        log = p.stdout + p.stderr
    else:
        from machine_host import test_host  # noqa: PLC0415
        ssh = (os.environ.get("VERIFY_SSH") or "ssh " + test_host()).split()
        rdir = os.environ.get("VERIFY_DIR") or "~/mume/indemma"
        rout = f"{rdir}/../storage/ticket-shots/{out.name}"
        subprocess.run([*ssh, f"mkdir -p {rout}"], check=True)
        subprocess.run([*ssh, f"cat > {rout}/views.txt"], input=(out / "views.txt").read_text(), text=True, check=True)
        p = subprocess.run([*ssh, f"{f'VERIFY_TIMEOUT={timeout} ' if timeout else ''}bash -s -- {rout}/views.txt {rout}/raw {rdir}"],
                           stdin=script.open(), capture_output=True, text=True)
        log = p.stdout + p.stderr
        host = ssh[-1]
        (out / "raw").mkdir(exist_ok=True)
        subprocess.run(["rsync", "-a", f"{host}:{rout}/raw/*.png", f"{out}/raw/"], capture_output=True)
        subprocess.run(["rsync", "-a", f"{host}:{rout}/raw/run/godot*.log", f"{out}/raw/"], capture_output=True)
    (out / "capture.log").write_text(log)
    head = re.search(r"^VERIFY HEAD (\w+)", log, re.M)
    index["head"] = head[1] if head else None
    (out / "index.json").write_text(json.dumps(index, indent=1, ensure_ascii=False))
    missing = sort_pictures(out, out / "raw")
    print(f"capture rc={p.returncode}, head {index['head']}, {index['views'] - len(missing)} of {index['views']} pictures"
          + (f"; missing: {', '.join(missing[:8])}{' ...' if len(missing) > 8 else ''} (capture.log)" if missing else ""))
    return 0 if p.returncode == 0 and not missing else 1


def unchanged_note(brief: dict) -> str:
    if brief.get("check"):
        return ("Its rooms did NOT change in the landing (tools/room_changes.py), so a pass is refused. If the check above says "
                "nothing needed to change and the pictures agree, write `retake` saying so; else `fail`.\n\n")
    return "Its rooms did NOT change in the landing (tools/room_changes.py): fail, 'unchanged room'.\n\n"


def judge(out: Path) -> str:
    """The verifier agent's brief: per ticket the pictures (absolute paths), the user's words, the fix's note, the rule."""
    index = json.loads((out / "index.json").read_text())
    parts = [f"# Screenshot verification of {len(index['tickets'])} tickets (main {index.get('head') or '?'}, {out})\n\n"
             f"Look at EVERY picture of a ticket (Read each path) before its verdict. {JUDGE_RULE}\n"
             "Earlier failures count against a ticket: the same complaint again is a fail.\n"]
    for t in index["tickets"]:
        pics = [str(out / p) for p in t["pictures"] if shown(out / p)]
        lost = [p for p in t["pictures"] if not shown(out / p)]
        quoted = "\n".join("> " + line if line else ">" for line in t["words"].splitlines())
        parts.append(f"\n## {t['id']} ({t['kind']}, rooms {', '.join(t['rooms']) or 'none'}, sides "
                     f"{', '.join(t['sides']) or 'none'}{', failed ' + str(t['earlier_failures']) + ' time(s) before' if t['earlier_failures'] else ''})\n\n"
                     f"{t['title']}\n\nThe user's exact words:\n\n{quoted}\n\nThe question: {JUDGE_QUESTION}\n\n"
                     + (f"The words hold {len(t['clauses'])} asks; a pass answers each in `clauses`, in this order, \"yes: "
                        "where\" (a \"no\" on any is a fail):\n" + "".join(f"{n}. {c}\n" for n, c in enumerate(t["clauses"], 1))
                        + "\n" if len(t.get("clauses") or []) > 1 else "")
                     + (f"Visual criterion: {t['condition']}\n" if t.get("condition") else "")
                     + f"The fix's note:\n\n{t['outcome'] or '(none)'}\n\n"
                     + check_note(t)
                     + (f"The last verifier asked for this view (a retake): {t['retake']}"
                        + (f"; taken for it: {', '.join(t['asked'])}" if t.get("asked") else "") + "\n\n" if t.get("retake") else "")
                     + (unchanged_note(t) if t.get("changed") is False else "")
                     + (f"The player's picture when asking (the room BEFORE the fix: what it shows must have changed as the "
                        f"words ask): {t['request_picture']}\n\n" if t.get("request_picture") else "")
                     + "Pictures:\n"
                     + "".join(f"- {p}\n" for p in pics)
                     + (f"Missing or blank pictures (fail unless the others show enough): {', '.join(lost)}\n" if lost else "")
                     + ("No room found: fail with 'needs a room to check' unless the fix needs no look.\n" if not t["rooms"] else ""))
    parts.append("\n## Write\n\n" + str(out / "verdicts.json") + ", one entry per ticket:\n\n"
                 '{"MAPEDIT.1": {"verdict": "pass", "reason": "yes: the tower stands at the north side, smaller (1-play-north)"},\n'
                 ' "MAPEDIT.4": {"verdict": "pass", "reason": "both asks", "clauses": ["yes: one west (4-overview)", '
                 '"yes: the way down is a slope (4-down)"]},\n'
                 ' "FIX.2": {"verdict": "fail", "reason": "no: what is still wrong", "look_at": "room 123, the east side"},\n'
                 ' "FIX.3": {"verdict": "retake", "reason": "no picture shows the north side", "look_at": "room 9, eye height '
                 'from inside toward north"}}\n\n'
                 f"Then: python3 tools/verify_tickets.py apply {out / 'verdicts.json'} (written on the records branch at once).\n")
    return "".join(parts)


def verification_section(day: str, reason: str, look_at: str, pictures: list[str]) -> str:
    quoted = "\n".join("> " + line if line else ">" for line in reason.strip().splitlines()) or "> (no reason given)"
    return (f"\n## Verification {day}: failed\n\nThe verifier's words (tools/verify_tickets.py, off-screen pictures of "
            f"main):\n\n{quoted}\n" + (f"\nLook at: {look_at.strip()}\n" if look_at.strip() else "")
            + "\nPictures:\n" + "".join(f"- {p}\n" for p in pictures))


def storage_path(path: Path) -> str:
    """`<storage>/...` for a file under this machine's storage folder (records carry no absolute paths), else the path."""
    sys.path.insert(0, str(ROOT))
    from bake.shared import paths  # noqa: PLC0415
    try:
        return "<storage>/" + path.resolve().relative_to(Path(paths.storage()).resolve()).as_posix()
    except ValueError:
        return str(path)


def changed_of(index: dict, ident: str) -> bool | None:
    """The capture's word on the ticket's rooms (index.json), else the latest landing's (tools/room_changes.py)."""
    for ticket in index.get("tickets", []):
        if ticket.get("id") == ident and ticket.get("changed") is not None:
            return bool(ticket["changed"])
    return room_changes.changed(ident)


def reload_row(root: Path, ident: str) -> dict:
    return task_index.by_id(task_index.load(root))[ident]


DEBT_LANDINGS = 3
LANDING_SUBJECT = "^Pipeline: landed tickets"


def queue_dir() -> Path:
    import land_stages  # noqa: PLC0415  (the landing writes the queue; this tool reads it)
    return land_stages.queue_dir()


def waiting_landings(folder: Path | None = None) -> list[Path]:
    """The queued landings not captured yet, oldest first."""
    folder = folder or queue_dir()
    if not folder.is_dir():
        return []
    return [p for p in sorted(folder.glob("*.json")) if json.loads(p.read_text()).get("captured") is None]


def next_landing(root: Path = ROOT, folder: Path | None = None) -> tuple[Path, list[str]] | None:
    """(queue file, its ids still at shots) of the oldest waiting landing with any left; an emptied one is marked done."""
    rows = task_index.load(root)
    held = task_index.by_id(rows)
    at_shots = {r["id"] for r in rows if r.get("stage") == "shots" and r["status"] not in task_index.FINAL
                and not r.get(land_stages.PROVE_FIELD)}
    for path in waiting_landings(folder):
        entry = json.loads(path.read_text())
        ids = [i for i in held.all_current(entry["ids"]) if i in at_shots]
        if ids:
            return path, ids
        entry["captured"] = "nothing left at shots"
        path.write_text(json.dumps(entry, indent=1) + "\n")
    return None


def mark_captured(path: Path, out: Path) -> None:
    entry = json.loads(path.read_text())
    entry["captured"] = str(out)
    path.write_text(json.dumps(entry, indent=1) + "\n")


def landings_since(root: Path, sha: str, ref: str = "origin/main") -> int:
    """How many landings (land.sh's `Pipeline: landed tickets` commits on ref's first parents) came after `sha`."""
    done = subprocess.run(["git", "-C", str(root), "rev-list", "--first-parent", "--count", f"--grep={LANDING_SUBJECT}",
                           f"{sha}..{ref}"], capture_output=True, text=True)
    return int(done.stdout.strip() or 0) if done.returncode == 0 else 0


def debt(root: Path = ROOT, ref: str = "origin/main") -> list[tuple[str, int]]:
    """(id, landings since) of the tickets at shots whose landing is more than DEBT_LANDINGS landings old."""
    out = []
    for row in task_index.load(root):
        if row.get("stage") != "shots" or row["status"] in task_index.FINAL:
            continue
        match = task_index.LANDED_FIELD.match(str(row.get("landed", "")))
        if match:
            since = landings_since(root, match[1], ref)
            if since > DEBT_LANDINGS:
                out.append((row["id"], since))
    return sorted(out, key=lambda pair: -pair[1])


def retake_section(day: str, reason: str, look_at: str) -> str:
    return (f"\n## Retake {day}\n\nThe verifier could not answer from the pictures (tools/verify_tickets.py apply): "
            f"{' '.join(reason.split()) or '(no reason given)'}\nMissing view: {' '.join(look_at.split())}\n")


def apply_verdicts(verdicts_file: Path, root: Path = ROOT, day: str | None = None, only: set[str] | None = None,
                   changes_folder: Path | None = None) -> list[str]:
    """pass -> stage user (note "verified by shots DATE"); fail -> open backlog, a '## Verification DATE:
    failed' section with the reason and the picture paths; retake (kind_of(): "weak", "not judged", a weak pass) -> stays
    at its stage with a '## Retake DATE' section naming the missing view (`look_at`, required), never user. ValueError
    (nothing changed) on an unknown id or verdict, or a retake naming no view. `only`: these ids of the file (a trial's
    standing verdicts). Each verdict is noted beside the landing's room word (room_changes.note_verdict, the report's
    counts). Applying the same file twice changes nothing the second time."""
    verdicts = json.loads(verdicts_file.read_text())
    if only is not None:
        verdicts = {i: v for i, v in verdicts.items() if i in only}
    index_file = verdicts_file.parent / "index.json"
    index = json.loads(index_file.read_text()) if index_file.exists() else {"tickets": []}
    files = {t["id"]: [verdicts_file.parent / p for p in t["pictures"]] for t in index["tickets"]}
    pictures = {ident: [storage_path(f) for f in found] for ident, found in files.items()}
    by_id = task_index.by_id(task_index.load(root))
    unknown = [i for i in verdicts if i not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids, nothing applied: " + ", ".join(unknown))
    bad = [i for i, v in verdicts.items() if not isinstance(v, dict) or kind_of(v) not in ("pass", "fail", "retake")]
    if bad:
        raise ValueError("verdict must be pass or fail (or retake with the missing view), nothing applied: " + ", ".join(bad))
    blind = [i for i, v in verdicts.items() if kind_of(v) == "retake" and not str(v.get("look_at", "")).strip()]
    if blind:
        raise ValueError("a retake (a weak or unjudged verdict) names the missing view in look_at, nothing applied: "
                         + ", ".join(blind))
    day = day or time.strftime("%Y-%m-%d")
    changes = []
    for ident, v in verdicts.items():
        record = by_id[ident]
        if record["status"] in task_index.FINAL:
            changes.append(f"{ident}: skipped ({record['status']})")
            continue
        path = root / record["path"]
        kind = kind_of(v)
        planned = "verification" in record
        if planned or (kind == "pass" and record.get("stage") != "user"):
            brief = next((t for t in index["tickets"] if t.get("id") == ident), {})
            head = index.get("head")
            if ((planned and (record.get("stage") != "shots" or not routes.pictured(root, record, path.read_text())))
                    or not record.get("landed")
                    or (only is None and (not head or brief.get("landed") != record.get("landed")
                        or task_index.is_ancestor(root, record["landed"].split()[0], head) is False))
                    or brief.get("scope") != routes.visual_scope(path.read_text())
                    or brief.get("condition") != record.get("verification", {}).get("visual")):
                changes.append(f"{ident}: REFUSED, stale or mismatched visual evidence")
                continue
            if planned and kind == "pass" and (not files.get(ident) or not all(shown(f) for f in files[ident])):
                changes.append(f"{ident}: pass REFUSED, missing or blank pictures")
                continue
        if kind == "fail" and (task_index.canonical_stage(record.get("stage")) in ("in-progress", "handed-over", "package", "baking") or record.get("blocked_on") or record.get("hold")):
            changes.append(f"{ident}: fail REFUSED, active work or hold")
            continue
        room_changes.note_verdict(ident, kind, day, changes_folder)
        if kind == "retake":
            section = retake_section(day, str(v.get("reason", "")), str(v.get("look_at", "")))
            if "verification" in record:
                section += f"Capture plan: {brief['scope']}\n"
            if section not in path.read_text():
                with path.open("a") as file:
                    file.write(section)
                if "verification" in record:
                    token = len(sections(path.read_text(), "Retake"))
                    land_stages.queue_landing([ident], record["landed"].split()[0], day, retry=f"-{ident}-retake-{token}")
                changes.append(f"{ident}: retake, stays at {record.get('stage') or 'its stage'}: {v['look_at']}")
            continue
        if kind == "pass":
            if changed_of(index, ident) is False:
                changes.append(f"{ident}: pass REFUSED, unchanged room: cannot pass (tools/room_changes.py show {ident})")
                continue
            brief = next((t for t in index["tickets"] if t.get("id") == ident), {})
            missing = unanswered_clauses(brief, v)
            if missing:
                changes.append(f"{ident}: pass REFUSED, ask(s) not answered yes in `clauses`: {'; '.join(missing)} "
                               "(answer each, or write fail)")
                continue
            import finds  # noqa: PLC0415  (the owner of a ticket's kept pictures)
            if record.get("stage") == "user":
                continue
            if not record.get("landed") or task_index.canonical_stage(record.get("stage")) in routes.WORKING:
                changes.append(f"{ident}: pass REFUSED, it has not landed or is being worked on")
                continue
            seen = [f for f in files.get(ident, []) if shown(f)]
            if not seen:
                changes.append(f"{ident}: pass REFUSED, missing or blank pictures")
                continue
            kept = finds.keep_after_pictures(root, record, seen, day)
            proof = {"landed": record["landed"], "scope": routes.visual_scope(path.read_text()),
                     "cameras": [c["key"] for c in brief.get("cameras", [])
                                 if c["pictures"] and all(shown(verdicts_file.parent / name) for name in c["pictures"])],
                     "pictures": kept, "condition": brief.get("condition"),
                     "head": index.get("head"), "reason": str(v.get("reason", ""))}
            if proof == record.get("visual_proof"):
                continue
            task_index.set_field(root, record, "visual_proof", proof)
            gaps = task_index.settle(root, record)
            changes.append(f"{ident}: visual check passed, {len(proof['pictures'])} picture(s), " + ("done" if not gaps else routes.to_close(record, gaps)))
            continue
        section = verification_section(day, str(v.get("reason", "")), str(v.get("look_at", "")), pictures.get(ident, []))
        if section in path.read_text():
            continue
        task_index.return_to_backlog(root, record, section)
        changes.append(f"{ident}: open backlog, '## Verification {day}: failed' added")
    return changes


def run_test(name: str, root: Path = ROOT) -> bool:
    """One test the record names, run on this checkout: a Python module by unittest, a smoke by tests/run_all.sh (no cache,
    the map: its own results line)."""
    if name.endswith(".py"):
        return subprocess.run([sys.executable, "-m", "unittest", f"tests.{name[:-3]}"], cwd=root,
                              capture_output=True).returncode == 0
    out = Path(subprocess.run([sys.executable, "tools/store_paths.py", "storage"], cwd=root, capture_output=True,
                              text=True).stdout.strip() or "/nonexistent") / "prove" / f"{name}-{int(time.time())}"
    subprocess.run(["tests/run_all.sh", f"--out={out}", "--no-cache", name], cwd=root, capture_output=True)
    results = out / "results.txt"
    lines = results.read_text().split("\n") if results.exists() else []
    return any(line.split()[:2] == [name, "0"] for line in lines if line.strip())


def provable(root: Path, ident: str, head: str, tests: list[str] | None = None) -> tuple[dict, list[str]]:
    """The active record of `ident` and its tests, when it is a landed test-only ticket at shots whose prove_by names them
    (`tests`, when given, must be those); ValueError otherwise."""
    record = task_index.by_id(task_index.load(root)).get(ident)
    if record is None or record["status"] in task_index.FINAL:
        raise ValueError(f"{ident}: no active record")
    if record["kind"] == "mapedit":
        raise ValueError(f"{ident} is a map edit: its room is verified by pictures (capture, judge, apply), not by tests")
    named = land_stages.tests_of((root / record["path"]).read_text())
    if not named:
        raise ValueError(f"{ident} names no test (a *_smoke or test_*.py in its record): nothing to prove it by")
    if tests is not None and named != tests:
        raise ValueError(f"{ident}: its tests changed while they ran ({', '.join(named)}); nothing written")
    if (record.get("stage") != "shots" or record.get("blocked_on") or not record.get("landed")
            or task_index.landed_problem(root, record, head)
            or record.get(land_stages.PROVE_FIELD) != ",".join(named)):
        raise ValueError(f"{ident}: prove needs a landed test-only ticket at shots with matching prove_by evidence")
    return record, named


def prove(ident: str, root: Path = ROOT, runner=run_test, day: str | None = None, ref: str = "origin/main",
          published: str = records.REF, write=records.write) -> str:
    """Run the ticket's tests, then publish its closure: the records are written only after the tests, never during, and
    the record is checked again inside the write (it may have changed while the tests ran)."""
    head = git("rev-parse", "HEAD").strip() if root == ROOT else subprocess.run(
        ["git", "-C", str(root), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    record, tests = provable(root, ident, head)
    target = subprocess.run(["git", "-C", str(root), "rev-parse", ref], capture_output=True, text=True).stdout.strip()
    dirty = subprocess.run(["git", "-C", str(root), "status", "--porcelain", "--untracked-files=no", "--", ".",
                            *(f":!{path}" for path in records.LINKS)],
                           capture_output=True, text=True).stdout.strip()
    on_line = bool(head) and subprocess.run(["git", "-C", str(root), "merge-base", "--is-ancestor", head, target],
                                            capture_output=True).returncode == 0
    if not on_line or dirty:
        raise ValueError(f"prove runs on a clean checkout at {ref} or an older commit of it (here {head[:12] or 'no commit'}"
                         f"{', dirty' if dirty else ''})")
    committed = subprocess.run(["git", "-C", str(root), "show", f"{published}:{record['path']}"],
                               capture_output=True, text=True)
    if committed.returncode or committed.stdout != (root / record["path"]).read_text():
        raise ValueError(f"{ident}: prove needs the published ticket (tools/records.py status shows a hand edit)")
    failed = [t for t in tests if not runner(t, root)]
    if failed:
        raise ValueError(f"{ident}: red on {ref} {head[:12]}: {', '.join(failed)}; nothing written")
    day = day or time.strftime("%Y-%m-%d")
    with write(f"verify_tickets.py prove {ident}", root):
        record, _ = provable(root, ident, head, tests)
        task_index.close_proven(root, record, f"{head[:12]} {day} {','.join(tests)}")
    record = reload_row(root, ident)
    outcome = "done" if record["status"] == "done" else routes.to_close(record, routes.missing(root, record))
    return f"{ident}: proven by {', '.join(tests)} on {head[:12]}; {outcome}"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["apply", "capture", "judge", "prove", "queue", "debt"])
    ap.add_argument("--queue", action="store_true", help="capture: the oldest landing's own Fixes: tickets still at shots")
    ap.add_argument("args", nargs="*", help="capture: ticket ids; judge: DIR; apply: DIR/verdicts.json")
    ap.add_argument("--out", default=None)
    ap.add_argument("--trial", action="store_true", help="apply: verdicts on a trial bake's pictures (kept, not applied)")
    ap.add_argument("--stage", help="capture: every active ticket at this pipeline stage (shots)")
    ap.add_argument("--plan-only", action="store_true", help="capture: write the plan, take no pictures")
    ap.add_argument("--local", action="store_true", help="capture: run the Godot here, not on VERIFY_SSH")
    ap.add_argument("--timeout", type=int, default=None, help="capture: seconds for the Godot run (default: the machine's VERIFY_TIMEOUT)")
    ap.add_argument("--max-views", type=int, default=0, help="capture: at most this many pictures per ticket (0: all)")
    a = ap.parse_args()
    global MAX_VIEWS
    MAX_VIEWS = a.max_views
    if a.cmd == "apply":
        if len(a.args) != 1:
            ap.error("apply DIR/verdicts.json")
        if a.trial:
            verdicts = json.loads(Path(a.args[0]).read_text())
            kept = [i for i, v in verdicts.items() if isinstance(v, dict)
                    and room_changes.note_trial_verdict(i, {**v, "verdict": kind_of(v)}, Path(a.args[0]))]
            print(f"trial verdicts kept: {' '.join(kept) or 'none (no trial print for these tickets)'}; they stand when the "
                  "landed prints equal the trial's")
            return 0
        try:
            with records.write(f"verify_tickets.py apply {a.args[0]}", ROOT):
                changes = apply_verdicts(Path(a.args[0]))
        except ValueError as error:
            print(error, file=sys.stderr)
            return 1
        print("\n".join(changes) if changes else "Nothing to change (already applied).")
        return 0
    if a.cmd == "prove":
        if not a.args:
            ap.error("prove ID [ID...]: on a clean checkout at origin/main")
        code = 0
        for ident in a.args:
            try:
                print(prove(ident))
            except ValueError as error:
                print(error, file=sys.stderr)
                code = 1
        return code
    if a.cmd == "judge":
        if len(a.args) != 1:
            ap.error("judge DIR")
        print(judge(Path(a.args[0])))
        return 0
    if a.cmd == "queue":
        for path in waiting_landings():
            entry = json.loads(path.read_text())
            print(f"{path.name}: {len(entry['ids'])} tickets: {', '.join(entry['ids'])}")
        return 0
    if a.cmd == "debt":
        owed = debt()
        print(f"verify debt: {len(owed)} tickets at shots for more than {DEBT_LANDINGS} landings"
              + (": " + ", ".join(f"{i} ({n})" for i, n in owed) if owed else ""))
        return 0
    queued = None
    if a.cmd == "capture" and a.queue:
        found = next_landing()
        if found is None:
            print("no landing waits for pictures")
            return 0
        queued, a.args = found
        print(f"capturing {queued.name}: {', '.join(a.args)}")
    if not a.args and not a.stage:
        ap.error("capture IDS... or --stage=shots or --queue")
    from bake.shared import paths  # noqa: PLC0415
    out = Path(a.out or Path(paths.storage()) / "ticket-shots" / time.strftime("%Y-%m-%d-%H%M%S"))
    try:
        index = plan_capture(a.args, a.stage, out)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    print(f"{len(index['tickets'])} tickets, {index['views']} views: {out}")
    if a.plan_only:
        return 0
    code = run_capture(out, a.local, a.timeout)
    if queued is not None and code == 0:
        mark_captured(queued, out)
    print(f"next: python3 tools/verify_tickets.py judge {out}")
    return code


if __name__ == "__main__":
    raise SystemExit(main())
