#!/usr/bin/env python3
"""Sort the needs-verification records by how they can be approved, and write the evidence for each.

    python3 tools/verify_tickets.py scan  [--out=DIR] [--status=needs-verification]   # bucket + facts per record, no tests run
    python3 tools/verify_tickets.py check [--out=DIR] [--python-tests]                  # scan, then the checks: evidence/<ID>.json
    python3 tools/verify_tickets.py page  [--out=DIR]                                   # OUT/review.html from the evidence

Buckets (docs/tasks/review/README.md, "Approving in bulk"):
  machine  the record's own proof is a test, a parse or a number and it carries `landed:` (a Fixes: trailer landed it,
           FIX.791); a script can close it
           (still `needs-eye` when its text says only a look or the live game decides)
  picture  a place on the map: needs a picture and the user's tick; rooms come from the request's own context
  play     HUD, keys, combat, settings: the user plays it (a short walk list)
Everything here only reads: no record is changed (see `apply`, which writes status changes from a decisions file).

The screenshot check after a landing (pipeline stage `shots`; AGENTS.md "Integrate", docs/manual/landing.md):
    python3 tools/verify_tickets.py capture [IDS... | --stage=shots] [--out=DIR] [--plan-only] [--local]
    python3 tools/verify_tickets.py judge DIR                 # the brief for the verifier agent, who writes DIR/verdicts.json
    python3 tools/verify_tickets.py apply DIR/verdicts.json   # on a branch: pass -> stage user, fail -> fixing (status open),
                                                              # retake (weak, not judged) -> stays at shots, the view named
    python3 tools/verify_tickets.py apply --trial DIR/verdicts.json   # a trial's pictures: kept, stand when the landed print equals
    python3 tools/verify_tickets.py prove ID [ID...]          # not a map edit: its named tests pass on main -> proven, user
`capture` reads each ticket (the request's viewed/current room, rooms named in the title, the user's words and the last
broken acceptance, the sides named: north ... up, down), plans per room a play view towards each named side, the eyes facing
that side, an overview and a close view, and takes them all in ONE off-screen Godot (tools/verify_capture.sh, a Light job in
the laptop channel, after any running package) on the test machine (VERIFY_SSH, default "ssh TEST_HOST", tools/machine.sh --test-host; its checkout VERIFY_DIR,
default ~/mume/indemma, i.e. landed main) or here with --local. It writes DIR/<ID>/{<room>-<view>.png, ticket.md} and
DIR/index.json. verdicts.json: {"ID": {"verdict": "pass"|"fail"|"retake", "reason": "...", "look_at": "..."}}: the verifier
answers one question, JUDGE_QUESTION, against the user's exact words and the request picture.
"""
from __future__ import annotations

import argparse
import html
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(os.environ.get("VT_ROOT") or Path(__file__).resolve().parent.parent)
sys.path.insert(0, str(ROOT / "tools"))
import task_index  # noqa: E402
import accept  # noqa: E402
import room_changes  # noqa: E402
import land_stages  # noqa: E402

PLAY = re.compile(r"\b(hud|panel|menu|button|keys?|click|combat|inventory|equipment|settings|chat|tell|tooltip|font|camera|"
                  r"orb|minimap|login|account|character select|sound|window|combo|alias|group|prompt)\b", re.I)
PARSER = re.compile(r"\b(parser|pager|mmapper|wrapped|reads?|contents never load|info sheet|consider)\b", re.I)
TESTY = re.compile(r"\b(smoke|crash|flak|red on main|red under load|seat differently|warns|double free)\b", re.I)
EDITOR = re.compile(r"^FEAT\.(77|78|79|80|81|82|83|84)$|^FIX\.146$")
LOOK_ONLY = re.compile(r"(user'?s look|needs the user|unverified live|the user checks|live test|the user's walk|decides it)", re.I)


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


def rooms_of(text: str) -> list[str]:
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
    # a title's number is a room only in a room's context: "room 649" or "649 Dark Cave" (accept.rooms_in_text), or a bare
    # 4-6 digit id of the map ("5245 south"); a bare 3-digit number is a count ("649 exits", "266 lines", "~200 s", FIX.833)
    out += accept.rooms_in_text(title)
    out += [n for n in re.findall(accept.NO_ROOM_BEFORE + r"(\d{4,6})\b", title)
            if (not n.startswith("20") or len(n) != 4) and accept.is_room(n, "")]  # no year, no FIX.497, a room of the map
    seen = []
    for r in out:
        if r not in seen:
            seen.append(r)
    return seen[:6]


def tests_of(text: str) -> list[str]:
    return land_stages.tests_of(text)


def bucket(row: dict, text: str) -> str:
    title = row["title"]
    if EDITOR.match(row["id"]) or TESTY.search(title) and row["kind"] != "mapedit":
        return "machine"
    if row["kind"] == "mapedit":
        return "picture"
    if PARSER.search(title) and not PLAY.search(title):
        return "machine"
    if PLAY.search(title + " " + row.get("area", "")):
        return "play"
    return "picture"


def scan(status: str) -> list[dict]:
    rows = [r for r in task_index.load() if r["status"] == status]
    lands = landings(rows)
    out = []
    for r in rows:
        text = (ROOT / r["path"]).read_text()
        days = re.findall(r"20\d\d-\d\d-\d\d", text)
        out.append({
            "id": r["id"], "kind": r["kind"], "priority": r["priority"], "title": r["title"][:140], "path": r["path"],
            "bucket": bucket(r, text), "rooms": rooms_of(text),
            "tests": tests_of(text), "landing": lands.get(r["id"]), "last_day": max(days) if days else "",
            "look_only": bool(LOOK_ONLY.search(text)),
        })
    return out


def run_python_test(name: str) -> dict:
    path = ROOT / "tests" / name
    if not path.exists():
        return {"check": name, "ok": None, "note": "not found"}
    t0 = time.time()
    p = subprocess.run([sys.executable, "-m", "unittest", f"tests.{path.stem}"], cwd=ROOT, capture_output=True, text=True)
    return {"check": name, "ok": p.returncode == 0, "seconds": round(time.time() - t0, 1), "tail": p.stderr.strip().splitlines()[-1:] }


def run_smokes(names: list[str], out: Path) -> dict[str, dict]:
    """tests/run_all.sh with its result cache (a test that passed on the same inputs is not run again): name -> verdict."""
    names = [n for n in names if (ROOT / "tests" / f"{n}.gd").exists()]
    if not names:
        return {}
    run = out / "smokes"
    subprocess.run([str(ROOT / "tests/run_all.sh"), f"--out={run}", *names], cwd=ROOT, capture_output=True, text=True)
    res = {}
    for line in (run / "results.txt").read_text().splitlines():
        f = line.split()
        if len(f) >= 3:
            res[f[0]] = {"check": f[0], "ok": True if f[1] == "0" else None if f[1] == "75" else False,
                         "note": " ".join(f[2:])}
    return res


def check(rows: list[dict], python_tests: bool, smokes: dict[str, dict] | None = None) -> list[dict]:
    cache: dict[str, dict] = {}
    smokes = smokes or {}
    for row in rows:
        checks = [{"check": "landed (Fixes: trailer)", "ok": bool(row["landing"]),
                   "note": (f"landed {row['landing']['last']} {row['landing']['last_day']}"
                            if row["landing"] else "no `landed:`: no landed commit's Fixes: trailer names it")}]
        for name in row["tests"]:
            if name.endswith(".py") and python_tests:
                cache.setdefault(name, run_python_test(name))
                checks.append(cache[name])
            elif name in smokes:
                checks.append(smokes[name])
            else:
                checks.append({"check": name, "ok": None, "note": "named in the record; run with tests/run_all.sh (result cache) on the desktop"})
        failed = [c for c in checks[1:] if c["ok"] is False]
        if failed:
            verdict = "fail"
        elif not row["landing"]:
            verdict = "not-landed"
        elif row["bucket"] == "machine" and row["landing"] and not row["look_only"] and any(c["ok"] for c in checks[1:]):
            verdict = "pass"
        else:
            verdict = "needs-eye" if row["bucket"] != "machine" else "needs-check"
        row["checks"], row["verdict"] = checks, verdict
    return rows


def make_sheets(rows: list[dict], out: Path, size: int) -> list[dict]:
    """The picture-bucket records with rooms, SIZE to a sheet in id order: one capture run per sheet (one Godot).
    Writes OUT/run_sheets.sh (run it on the desktop; off screen, through tools/godot_slot.sh in render_capture_set.sh)."""
    todo = [r for r in rows if r["bucket"] == "picture" and r["rooms"]]
    lines = ["#!/usr/bin/env bash", "# Off-screen captures for the review page; one Godot per sheet. Run in the checkout the sheets were made for.",
             "set -u", 'cd "${VT_ROOT:?}"']
    for i in range(0, len(todo), size):
        chunk, n = todo[i:i + size], i // size + 1
        rooms = list(dict.fromkeys(room for r in chunk for room in r["rooms"][:2]))
        for r in chunk:
            r["sheet"] = n
            r["pictures"] = [f"sheets/{n:02d}/{room}-{view}.png" for room in r["rooms"][:2] for view in ("play", "wide")]
        lines.append(f'CAPTURE_VIEWS=play,wide tools/render_capture_set.sh "{out}/sheets/{n:02d}" forward_plus {",".join(rooms)}')
    (out / "run_sheets.sh").write_text("\n".join(lines) + "\n")
    return rows


def page(rows: list[dict], out: Path) -> None:
    cards = []
    for r in rows:
        pics = "".join(f'<img loading="lazy" src="{html.escape(p)}">' for p in r.get("pictures", []))
        cards.append(
            f'<section data-id="{r["id"]}" data-bucket="{r["bucket"]}"><h3>{r["id"]} <small>{r["priority"]} · {r["bucket"]} · '
            f'{r["verdict"] if "verdict" in r else ""}</small></h3><p>{html.escape(r["title"])}</p>'
            f'<ul>{"".join("<li>" + html.escape(c["check"]) + ": " + {True: "ok", False: "FAILED", None: "?"}[c["ok"]] + "</li>" for c in r.get("checks", []))}</ul>'
            f'{pics}<label><input type="radio" name="{r["id"]}" value="approve">approve</label> '
            f'<label><input type="radio" name="{r["id"]}" value="reject">reject</label> '
            f'<input name="c-{r["id"]}" placeholder="comment"></section>')
    (out / "review.html").write_text(
        "<!doctype html><meta charset=utf-8><title>Ticket review</title><style>body{font:14px sans-serif;margin:16px}"
        "section{border:1px solid #888;margin:8px 0;padding:8px}img{max-width:32%}</style><h1>Ticket review</h1>"
        + "".join(cards) +
        '<button onclick="save()">Save decisions</button><script>function save(){const d={};document.querySelectorAll("section").forEach(s=>'
        '{const id=s.dataset.id,v=s.querySelector("input[type=radio]:checked");if(v)d[id]={decision:v.value,comment:s.querySelector("input[name^=c-]").value}});'
        'const a=document.createElement("a");a.href=URL.createObjectURL(new Blob([JSON.stringify(d,null,1)]));a.download="decisions.json";a.click()}</script>')


def apply(decisions: Path) -> int:
    """approve -> done, reject -> open with the user's comment appended to the record. Run it on a branch; stage the records."""
    today = time.strftime("%Y-%m-%d")
    for ident, d in json.loads(decisions.read_text()).items():
        row = next((r for r in task_index.load() if r["id"] == ident), None)
        if row is None or row["status"] != "needs-verification":
            print("skipped", ident, "(not needs-verification)")
            continue
        status = "done" if d["decision"] == "approve" else "open"
        subprocess.run([sys.executable, str(ROOT / "tools/task_index.py"), "set", ident, status], cwd=ROOT, check=True)
        who = "Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main)" if d.get("by") == "machine" else "The user's look (tools/verify_tickets.py review page)"
        note = f"\n## Review {today}\n\n{who}: {d['decision']}." + (f" {d['comment']}" if d.get("comment") else "") + "\n"
        with (ROOT / row["path"]).open("a") as f:
            f.write(note)
        print(ident, "->", status)
    return 0


# --- The screenshot check (stage `shots`) ------------------------------------------------------------------------

BEARINGS = {"north": 0, "northeast": 45, "east": 90, "southeast": 135, "south": 180, "southwest": 225, "west": 270,
            "northwest": 315}
SHORT = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down", "ne": "northeast", "nw": "northwest",
         "se": "southeast", "sw": "southwest"}
SIDE_WORD = re.compile(r"\b(north(?:east|west)?|south(?:east|west)?|east(?:ern)?|west(?:ern)?|northern|southern|up|upper|"
                       r"above|down|below)\b|\b\d([nsewud]|ne|nw|se|sw)\b", re.I)
SIDE_NORMAL = {"northern": "north", "southern": "south", "eastern": "east", "western": "west", "upper": "up", "above": "up",
               "below": "down"}
MAX_ROOMS = 3
MAX_VIEWS = 0  # --max-views (capture): pictures per ticket, 0 = all
JUDGE_QUESTION = "Is what the user's words ask visible in these pictures, yes or no, and where?"
JUDGE_RULE = (f"Answer ONE question per ticket: {JUDGE_QUESTION} Yes is `pass` (say where: room, side, picture); no is "
              "`fail` (say where it is not). Pass only if the room now matches the user's words (their exact words), the whole room. When no "
              "picture shows the place the words name, it is neither: write `retake` with `look_at` naming the missing "
              "view (room, side, eye height). 'Weak', 'not judged' and 'unsure' are not verdicts: a pass that says so is "
              "a retake and never reaches the user. A green gate, the fix's own Outcome note or a plausible picture is no "
              "pass: hold each picture against the words.")
# The review of 2026-12-03 (3.C): "PASS (weak)" went to the user and came back broken (MAPEDIT.1322). Verdicts are pass or
# fail; these words, as a verdict or inside a pass's reason, make a retake: the ticket stays at shots with the view named.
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


def sides_of(words: str) -> list[str]:
    out = []
    for m in SIDE_WORD.finditer(words):
        word = (m[1] or "").lower()
        side = SIDE_NORMAL.get(word, word) if word else SHORT[m[2].lower()]
        side = {"eastern": "east", "western": "west"}.get(side, side)
        if side not in out:
            out.append(side)
    return out


# FIX.791 step 5: a ticket with two asks passed on the visible one (MAPEDIT.1263, "this room should be 1w, then the exit
# down may be a slope": "Room moved, but the slope is missing"). The user's request is split into its clauses (sentences,
# and inside a sentence at "; ", "then", "but", "also", "plus"; never at a bare comma or "and", which list one ask's
# parts); the judge brief numbers them, and a pass answers each one with "yes: where" or apply refuses it.
CLAUSE_SPLIT = re.compile(r"(?<=[.!?])\s+|\n+|;\s*|,?\s+(?:and\s+)?then\b\s*|,\s*but\s+|,?\s+(?:and\s+)?also\b\s*|,?\s+plus\s+",
                          re.I)
CLAUSE_MIN_WORDS = 3   # a shorter piece ("then up") belongs to the clause before it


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
    if len(out) > 1 and len(out[0].split()) < CLAUSE_MIN_WORDS:   # a short opening ("Hi.") joins the next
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
    if not words:  # a FIX or FEAT: its title and goal stand for the request
        goal = sections(text, "Goal")
        words = re.sub(r"^# \S+\s*(—\s*)?", "", "# " + row["title"]) + ("\n\n" + goal[0].split("\n", 1)[-1].strip() if goal else "")
    broken = [s for s in sections(text, "Acceptance") if ": broken" in s.split("\n", 1)[0]]
    failed = sections(text, "Verification")
    last_broken = ""
    if broken:  # the user's comment alone: no heading, no "The user's words (tools/accept.py ...)" line, no quote marks
        lines = broken[-1].split("\n")[1:]
        last_broken = "\n".join(re.sub(r"^> ?", "", l) for l in lines if not l.startswith("The user's words")).strip()
    user_words = words + ("\n\nThe user's last 'broken': " + last_broken if broken else "")
    # sides from the user's own words: the request (or a FIX's title) and the last broken comment, not a FIX's prose
    side_words = (str(request.get("description") or "") or row["title"]) + "\n" + last_broken
    outcome = (sections(text, "Outcome") or sections(text, "Handoff") or [""])[-1]
    room, name = accept.room_of(request)
    rooms = [room] if room else []
    rooms += [r for r in rooms_of(text) if r not in rooms]
    rooms += [r for r in accept.rooms_in_text(row["title"] + "\n" + (broken[-1] if broken else "")) if r not in rooms]
    if not rooms:  # a FIX: the rooms its prose names ("14538 Rivulet near the Sirannon"), the first one's name; never
        # from its own `## Verification` notes, which echo the rooms an earlier (maybe wrong) capture took (FIX.683)
        prose = re.sub(r"^## Verification.*?(?=^## |\Z)", "", text, flags=re.M | re.S)
        rooms = accept.rooms_in_text(prose)
        name = accept.sample_room(prose)[1]
    return {"id": row["id"], "kind": row["kind"], "title": row["title"], "stage": row.get("stage", ""),
            "status": row["status"], "rooms": rooms[:MAX_ROOMS], "room_name": name, "words": user_words,
            "clauses": clauses_of(str(request.get("description") or "")),   # a FIX's prose is no list of asks
            "sides": sides_of(side_words) + [v for line in VIEWS_LINE.findall(text) for v in line.split() if v == "far"],
            "outcome": outcome, "earlier_failures": len(failed), "path": row["path"],
            "request_picture": request_picture(text), "camera": (request.get("picture") or {}).get("camera") or {},
            "changed": room_changes.changed(row["id"]),
            "retake": last_retake(text)}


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


def player_pose(camera: dict | None) -> str:
    """The `pose` view fields (X:Y:Z:HEADING:DOWN) of the camera the client recorded with the player's request
    (src/runtime/features/request_picture.gd camera_facts); '' when the request holds no complete one."""
    if not isinstance(camera, dict):
        return ""
    position = camera.get("position")
    try:
        x, y, z = (float(v) for v in position)
        heading, down = float(camera["heading_degrees"]), float(camera["looking_down_degrees"])
    except (TypeError, ValueError, KeyError):
        return ""
    return f"{x:g}:{y:g}:{z:g}:{heading:g}:{down:g}"


def views_for(ident: str, room: str, sides: list[str], camera: dict | None = None) -> list[tuple[str, str]]:
    """(picture stem, #view spec) for one room: the player's own camera first when the request recorded one, play
    view(s), eyes on each named side, overview, close."""
    flat = [s for s in sides if s in BEARINGS][:2]
    tag = ident.replace(".", "_")
    out = []
    pose = player_pose(camera)
    if pose:
        out.append((f"{room}-player", f"{tag}__{room}-player:{room}:pose:{pose}"))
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
    if "far" in sides:  # a "Capture views: far" line: the map camera at the distance dial's far end (zoom 300, t = 1)
        out.append((f"{room}-far", f"{tag}__{room}-far:{room}:orbit:{yaw}:1.1:300"))
    return out


# What a ticket's pictures need set up (FEAT.355, the capture console): from explicit "Capture set-up: #hud show; #mobs
# theory" lines of the record (each one pass over the ticket's views), else from the user's words. Each becomes an `@` line before the ticket's views
# (tools/verify_capture.sh), and RESETS undo them after.
SETUP_LINE = re.compile(r"^Capture set-up:\s*(.+)$", re.M)
ROOM_LINE = re.compile(r"^Capture rooms?:\s*(.+)$", re.M)
VIEWS_LINE = re.compile(r"^Capture views:\s*(.+)$", re.M)  # extra views a record asks for: "far" (the dial's far end)
SETUP_WORDS = [
    (re.compile(r"\b(hud|corner|banner|panel|menu|button|tooltip|clock|status bar|stats bar|vitals)\b", re.I), "#hud show"),
    (re.compile(r"\b(mobs?|innkeeper|shopkeeper|keeper|guard|npc|figures?|crowd|merchant|people)\b", re.I), "#mobs theory"),
    (re.compile(r"\b(night|midnight|dusk|dark sky)\b", re.I), "#hour 22"),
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
            f"## The user's words\n\n{quoted}\n\n## The fix's note\n\n{brief['outcome'] or '(no Outcome section)'}\n\n"
            "## Pictures\n\n" + "".join(f"- {p}\n" for p in pictures) + f"\n## Rule\n\n{JUDGE_RULE}\n")


def plan_capture(ids: list[str], stage: str | None, out: Path, root: Path = ROOT) -> dict:
    """DIR/views.txt (one --view spec a line), DIR/<ID>/ticket.md and DIR/index.json for the chosen tickets."""
    records = task_index.load(root)
    by_id = {r["id"]: r for r in records}
    unknown = [i for i in ids if i not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids: " + ", ".join(unknown))
    chosen = [by_id[i] for i in dict.fromkeys(ids)]
    if stage:
        chosen += [r for r in records if r.get("stage") == stage and r["status"] not in task_index.FINAL and r not in chosen]
    # ADR 0222: a landed test-only ticket (`prove_by:`, tools/land_stages.py) gets no picture and no room: `prove` closes it
    skipped = [r["id"] for r in chosen if r.get(land_stages.PROVE_FIELD)]
    if skipped:
        print(f"capture: test-only, no pictures (python3 tools/verify_tickets.py prove {' '.join(skipped)})", file=sys.stderr)
    chosen = [r for r in chosen if not r.get(land_stages.PROVE_FIELD)]
    out.mkdir(parents=True, exist_ok=True)
    tickets, specs = [], []
    for row in chosen:
        text = (root / row["path"]).read_text()
        brief = ticket_brief(row, text)
        named = ROOM_LINE.findall(text)  # the newest line wins: a re-shot appends its own under the older ones
        if named:
            brief["rooms"] = [r for r in re.findall(r"\d{1,6}", named[-1])][:MAX_ROOMS]
        setups = setups_of(text, brief["words"])
        brief["setup"] = [line for setup in setups for line in setup]
        views = [v for n, room in enumerate(brief["rooms"])
                 for v in views_for(row["id"], room, brief["sides"], brief.get("camera") if n == 0 else None)]
        if MAX_VIEWS:  # --max-views: one of each kind first (a play view, the overview, the close view, ...), first room first, then the rest
            kinds = ("-player", "-play-", "-overview", "-close", "-far", "-side-", "-up", "-down")
            kind = lambda v: next((k for k in kinds if k in v[0]), "")
            first = [next(v for v in views if kind(v) == k) for k in kinds if any(kind(v) == k for v in views)]
            views = (first + [v for v in views if v not in first])[:MAX_VIEWS]
        brief["pictures"] = []
        for number, setup in enumerate(setups, 1):
            # several set-ups: each pass's pictures carry its number (s1, s2 ...) after the room
            mark = f"-s{number}" if len(setups) > 1 else ""
            passed = [(stem.replace("-", mark + "-", 1), spec.replace("-", mark + "-", 1)) for stem, spec in views]
            brief["pictures"] += [f"{row['id']}/{stem}.png" for stem, _ in passed]
            if passed:
                specs += ["@" + line.lstrip("#") for line in setup]
                specs += [spec for _, spec in passed]
                specs += ["@" + line.lstrip("#") for line in resets_of(setup)]
        (out / row["id"]).mkdir(exist_ok=True)
        (out / row["id"] / "ticket.md").write_text(ticket_md(brief, brief["pictures"]))
        tickets.append(brief)
    if specs:  # the run's first picture comes out black (the world not drawn yet): a throwaway view goes first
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


BLANK_BYTES = 20000  # a 1280x800 picture of one flat colour (black: nothing drawn) is a few KB; a drawn one hundreds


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
                     + f"The fix's note:\n\n{t['outcome'] or '(none)'}\n\n"
                     + (f"The last verifier asked for this view (a retake): {t['retake']}\n\n" if t.get("retake") else "")
                     + ("Its rooms did NOT change in the landing (tools/room_changes.py): fail, 'unchanged room'.\n\n"
                        if t.get("changed") is False else "")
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
                 f"Then: python3 tools/verify_tickets.py apply {out / 'verdicts.json'} (on a branch).\n")
    return "".join(parts)


def verification_section(day: str, reason: str, look_at: str, pictures: list[str]) -> str:
    quoted = "\n".join("> " + line if line else ">" for line in reason.strip().splitlines()) or "> (no reason given)"
    return (f"\n## Verification {day}: failed\n\nThe verifier's words (tools/verify_tickets.py, off-screen pictures of "
            f"main):\n\n{quoted}\n" + (f"\nLook at: {look_at.strip()}\n" if look_at.strip() else "")
            + "\nPictures:\n" + "".join(f"- {p}\n" for p in pictures))


def storage_path(path: Path) -> str:
    """`<storage>/...` for a file under this machine's storage folder (records carry no absolute paths), else the path."""
    sys.path.insert(0, str(ROOT))
    from bake import paths  # noqa: PLC0415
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
    return next(r for r in task_index.load(root) if r["id"] == ident)


# FIX.791 step 10: verify keeps up. Each landing queues its own `Fixes:` ids (tools/land_stages.py move() calls
# queue_landing()); `capture --queue` takes the oldest landing still waiting and captures only its tickets still at shots,
# tens, not the whole stage. A ticket at shots for more than DEBT_LANDINGS landings is a debt the coordinator's status
# lists (tools/coordinator_status.sh); it is never moved by hand.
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
    at_shots = {r["id"] for r in task_index.load(root) if r.get("stage") == "shots" and r["status"] not in task_index.FINAL}
    for path in waiting_landings(folder):
        entry = json.loads(path.read_text())
        ids = [i for i in entry["ids"] if i in at_shots]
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
    """pass -> stage user (note "verified by shots DATE"); fail -> status open, stage fixing, a '## Verification DATE:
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
    by_id = {r["id"]: r for r in task_index.load(root)}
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
        room_changes.note_verdict(ident, kind, day, changes_folder)
        if kind == "retake":
            section = retake_section(day, str(v.get("reason", "")), str(v.get("look_at", "")))
            if section not in path.read_text():
                with path.open("a") as file:
                    file.write(section)
                changes.append(f"{ident}: retake, stays at {record.get('stage') or 'its stage'}: {v['look_at']}")
            continue
        if kind == "pass":
            if changed_of(index, ident) is False:   # FIX.791 step 5: an unchanged room cannot pass
                changes.append(f"{ident}: pass REFUSED, unchanged room: cannot pass (tools/room_changes.py show {ident})")
                continue
            brief = next((t for t in index["tickets"] if t.get("id") == ident), {})
            missing = unanswered_clauses(brief, v)   # FIX.791 step 5: a pass answers every ask of the words
            if missing:
                changes.append(f"{ident}: pass REFUSED, ask(s) not answered yes in `clauses`: {'; '.join(missing)} "
                               "(answer each, or write fail)")
                continue
            if record.get("stage") != "user":
                try:  # FIX.791: user needs `landed:` and this verdict's pictures
                    task_index.set_stage(root, record, "user", pictures=pictures.get(ident, []),
                                         note=f"verified by shots {day}: {' '.join(str(v.get('reason', '')).split())[:160]}")
                    changes.append(f"{ident}: stage user")
                    import finds  # noqa: PLC0415  (the owner of a ticket's kept pictures)
                    kept = finds.keep_after_pictures(root, reload_row(root, ident), files.get(ident, []), day)
                    if kept:
                        changes.append(f"{ident}: kept {len(kept)} picture(s) with the ticket")
                except task_index.StageRefused as error:
                    changes.append(f"{ident}: pass REFUSED, {error}")
            continue
        section = verification_section(day, str(v.get("reason", "")), str(v.get("look_at", "")), pictures.get(ident, []))
        if section in path.read_text():
            continue
        if record["status"] != "open":
            task_index.set_status(root, record, "open")
            changes.append(f"{ident}: status open")
        current = next(r for r in task_index.load(root) if r["id"] == ident)
        task_index.set_stage(root, current, "fixing", note=f"verification {day}: failed, see the record")
        with path.open("a") as file:
            file.write(section)
        changes.append(f"{ident}: stage fixing, '## Verification {day}: failed' added")
    if changes:
        task_index.write_indexes(task_index.load(root), root, todo=task_index.on_main(root))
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


def prove(ident: str, root: Path = ROOT, runner=run_test, day: str | None = None, ref: str = "origin/main") -> str:
    """FIX.791's test-proof route: the tests the record itself names (its *_smoke and test_*.py words) all pass on a clean
    checkout at `ref` or an older commit of its line -> `proven: "<sha> <day> <tests>"` and stage user. ValueError (nothing
    written) for a map edit (its room needs pictures), a record naming no test, a checkout off that line or dirty, or a
    failing test."""
    record = next((r for r in task_index.load(root) if r["id"] == ident), None)
    if record is None or record["status"] in task_index.FINAL:
        raise ValueError(f"{ident}: no active record")
    if record["kind"] == "mapedit":
        raise ValueError(f"{ident} is a map edit: its room is verified by pictures (capture, judge, apply), not by tests")
    tests = tests_of((root / record["path"]).read_text())
    if not tests:
        raise ValueError(f"{ident} names no test (a *_smoke or test_*.py in its record): nothing to prove it by")
    head = git("rev-parse", "HEAD").strip() if root == ROOT else subprocess.run(
        ["git", "-C", str(root), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    target = subprocess.run(["git", "-C", str(root), "rev-parse", ref], capture_output=True, text=True).stdout.strip()
    dirty = subprocess.run(["git", "-C", str(root), "status", "--porcelain", "--untracked-files=no", "--", ".",
                            ":!docs/tasks", ":!TODO.md"],   # the records prove itself writes are no code
                           capture_output=True, text=True).stdout.strip()
    on_line = bool(head) and subprocess.run(["git", "-C", str(root), "merge-base", "--is-ancestor", head, target],
                                            capture_output=True).returncode == 0
    if not on_line or dirty:   # a commit of main's own line (main may move while the tests run)
        raise ValueError(f"prove runs on a clean checkout at {ref} or an older commit of it (here {head[:12] or 'no commit'}"
                         f"{', dirty' if dirty else ''})")
    failed = [t for t in tests if not runner(t, root)]
    if failed:
        raise ValueError(f"{ident}: red on {ref} {head[:12]}: {', '.join(failed)}; nothing written")
    day = day or time.strftime("%Y-%m-%d")
    task_index.close_proven(root, record, f"{head[:12]} {day} {','.join(tests)}")   # ADR 0222: done, never the page
    task_index.write_indexes(task_index.load(root), root, todo=task_index.on_main(root))
    return f"{ident}: proven by {', '.join(tests)} on {head[:12]}; done (ADR 0222: no acceptance page)"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["scan", "check", "page", "sheets", "apply", "capture", "judge", "prove", "queue", "debt"])
    ap.add_argument("--queue", action="store_true", help="capture: the oldest landing's own Fixes: tickets still at shots")
    ap.add_argument("args", nargs="*", help="capture: ticket ids; judge: DIR; apply: DIR/verdicts.json")
    ap.add_argument("--out", default=None)
    ap.add_argument("--trial", action="store_true", help="apply: verdicts on a trial bake's pictures (kept, not applied)")
    ap.add_argument("--decisions", help="apply: the decisions.json the review page saved (the old review page)")
    ap.add_argument("--size", type=int, default=12, help="records to a picture sheet")
    ap.add_argument("--status", default="needs-verification")
    ap.add_argument("--stage", help="capture: every active ticket at this pipeline stage (shots)")
    ap.add_argument("--plan-only", action="store_true", help="capture: write the plan, take no pictures")
    ap.add_argument("--local", action="store_true", help="capture: run the Godot here, not on VERIFY_SSH")
    ap.add_argument("--timeout", type=int, default=None, help="capture: seconds for the Godot run (default: the machine's VERIFY_TIMEOUT)")
    ap.add_argument("--max-views", type=int, default=0, help="capture: at most this many pictures per ticket (0: all)")
    ap.add_argument("--python-tests", action="store_true")
    ap.add_argument("--run-smokes", action="store_true", help="run the machine-bucket records' named smokes through tests/run_all.sh")
    a = ap.parse_args()
    global MAX_VIEWS
    MAX_VIEWS = a.max_views
    if a.cmd == "apply":
        if a.decisions:
            return apply(Path(a.decisions))
        if len(a.args) != 1:
            ap.error("apply DIR/verdicts.json (or --decisions=FILE for the old review page)")
        if a.trial:   # a trial's pictures: the verdicts are kept beside its prints, no record moves (room_changes.trial)
            verdicts = json.loads(Path(a.args[0]).read_text())
            kept = [i for i, v in verdicts.items() if isinstance(v, dict)
                    and room_changes.note_trial_verdict(i, {**v, "verdict": kind_of(v)}, Path(a.args[0]))]
            print(f"trial verdicts kept: {' '.join(kept) or 'none (no trial print for these tickets)'}; they stand when the "
                  "landed prints equal the trial's")
            return 0
        try:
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
    if a.cmd == "capture":
        if not a.args and not a.stage:
            ap.error("capture IDS... or --stage=shots or --queue")
        from bake import paths  # noqa: PLC0415
        out = Path(a.out or Path(paths.storage()) / "ticket-shots" / time.strftime("%Y-%m-%d-%H%M"))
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
    out = Path(a.out or ROOT.parent / "storage" / "ticket-verify" / time.strftime("%Y-%m-%d"))
    out.mkdir(parents=True, exist_ok=True)
    rows = scan(a.status)
    if a.cmd == "sheets":
        rows = make_sheets(rows, out, a.size)
    if a.cmd in ("check", "page"):
        old = out / "plan.json"
        if old.exists():  # keep the sheet numbers and pictures a sheets run made
            keep = {r["id"]: r for r in json.loads(old.read_text())}
            for r in rows:
                r.update({k: v for k, v in keep.get(r["id"], {}).items() if k in ("sheet", "pictures")})
        smokes = run_smokes(sorted({t for r in rows if r["bucket"] == "machine" for t in r["tests"] if not t.endswith(".py")}), out) if a.run_smokes else {}
        rows = check(rows, a.python_tests, smokes)
        (out / "evidence").mkdir(exist_ok=True)
        for r in rows:
            (out / "evidence" / f"{r['id']}.json").write_text(json.dumps(r, indent=1))
    if a.cmd == "sheets":
        print(len({r["sheet"] for r in rows if "sheet" in r}), "sheets, run", out / "run_sheets.sh")
    (out / "plan.json").write_text(json.dumps(rows, indent=1))
    if a.cmd == "page":
        page(rows, out)
    from collections import Counter
    print(len(rows), dict(Counter(r["bucket"] for r in rows)), dict(Counter(r.get("verdict", "-") for r in rows)))
    print("out:", out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
