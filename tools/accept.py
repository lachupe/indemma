#!/usr/bin/env python3
"""The user's acceptance of landed tickets: a local page to mark each Done, Broken or Skip, and applying the results.

    python3 tools/accept.py                       # every ticket at stage `user`
    python3 tools/accept.py MAPEDIT.467 FIX.12    # these tickets (each must be at stage `user`)
    python3 tools/accept.py --port=8765           # the port on 127.0.0.1 (default 8765)
    python3 tools/accept.py --questions           # only the open questions for the user
    python3 tools/accept.py apply RESULTS.json    # the coordinator, on a branch: hand the results to the records

Only `user` tickets reach the page (AGENTS.md: no ticket reaches the user unchecked): a ticket gets there through
tools/verify_tickets.py apply (a verifier passed its off-screen pictures), or on the user's own word through
`task_index.py stage ID ask-user --why=...` (ADR 0294): such a row shows the why, the question (its stage note) and the
line "no picture, decided by the user's word DAY", never a picture. Naming a ticket at another stage is refused,
with the counts printed (verified, landed not pictured, open); there is no switch to force it (FIX.791: on 2026-12-01
`--unchecked` put 365 unverified tickets on the page, 32 of them never changed by anything). A ticket whose record has
a `## Cases to check` table is the exception: its cases
are rooms the user looks at to decide, not a fix to accept, so it opens at any stage (`accept.py FIX.551`).

The page (template tools/accept/page.html) shows one row per ticket: id, room number (click to copy), room name, the
request's words and title (a ticket without a captured request, e.g. a FIX, shows the first room of its record's newest
`Capture rooms:` line, else the first room its prose names: `ticket_room`), Done / Broken / Skip and a comment (needed for Broken; unmarked counts as Skip). Under a ticket with a
`## Cases to check` table (a Markdown table with a `room` column, optionally `name`; every other column is the case's
description) each case is its own row: the room (click to copy), the name, the description and a comment box. Submit
writes <storage>/acceptance/YYYY-MM-DD-HHMM.json, appends a line to <storage>/laptop-channel/FROM-LAPTOP.md when that
file exists, shows a summary and ends the server.

Questions: every active record with a `## Question for the user` section (one paragraph is one question; with bullets,
each bullet is a question and the text before them is context; a line `Pictures: PATH, PATH` names pictures, repo paths
or `<storage>/...`, served when the file is on this machine) is listed above the tickets with its rooms and a box for
the answer (the user, 2026-12-01: "Preferably add a questions section to acceptance app"). A named id with a question
needs no stage. Submit saves the answers beside the verdicts.

`apply`: Done sets the status done and clears the stage; Broken sets status open, stage fixing and appends
"## Acceptance DATE: broken" with the user's comment verbatim; Skip changes nothing. A comment on Done is kept the same
way. Case comments are appended under "## Acceptance DATE: cases", one quoted item per room, verbatim; they never change
the status or stage. An answer is appended under "## Answer DATE" (the question quoted, the user's words verbatim) and
its question leaves the `## Question for the user` section (the section goes with the last one); the status and stage
stay for the worker who acts on it. It refuses the whole file when an id is unknown, and applying a file twice changes nothing the second time.
"""
from __future__ import annotations

import argparse
import datetime
import html
import http.server
import json
import re
import secrets
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

import task_index  # noqa: E402

TEMPLATE = ROOT / "tools/accept/page.html"
VERDICTS = ("done", "broken", "skip")
PAGE_STAGE = "user"
# A room named in a record's prose: "14538 Rivulet near the Sirannon", "room 14538", "rooms 14538/119089". Not an id's
# number (FIX.497), a sha, a year or a count ("1736 points": the name must start with a capital).
# What may not stand right before a room number, for every room picker (this one and verify_tickets.rooms_of): part of a
# word, an id (FIX.497), a #hash, a path, a range, and a colon, so a file:line ("world_terrain.gdshader:646", FIX.683)
# or a time is never a room.
NO_ROOM_BEFORE = r"(?<![\w.#/:-])"
ROOM_WORD = re.compile(NO_ROOM_BEFORE + r"(?:rooms? (\d{3,6})\b|(\d{3,6}) ((?:[A-Z][\w',-]*)(?: (?:of|the|in|on|near|under|by|a|an|"
                       r"and|[A-Z][\w',-]*))*))")
GROUPS = {"mapedit": "Map edits", "fix": "Fixes", "feature": "Features", "perf": "Performance"}


# --- Rows --------------------------------------------------------------------------------------------------------

def request_block(text: str) -> dict:
    """The record's first ```json block (the captured mrequest), or {} when there is none or it does not parse."""
    match = re.search(r"^```json\n(.*?)^```", text, re.M | re.S)
    if not match:
        return {}
    try:
        data = json.loads(match[1])
    except json.JSONDecodeError:
        return {}
    return data if isinstance(data, dict) else {}


def room_of(request: dict) -> tuple[str, str]:
    """(room number, room name): context.viewed_room or current_room; the name of that room in `rooms`, else the first."""
    context = request.get("context") or {}
    room = str(context.get("viewed_room") or context.get("current_room") or "")
    rooms = [r for r in request.get("rooms") or [] if isinstance(r, dict)]
    named = [r for r in rooms if str(r.get("map_id", "")) == room] or rooms
    return room, str(named[0].get("name", "")) if named else ""


def sample_room(text: str) -> tuple[str, str]:
    """(room number, name) of the first room the record's prose names (after its title line), or ("", "")."""
    body = text.split("\n# ", 1)[-1].split("\n", 1)[-1] if "\n# " in text else text
    for match in ROOM_WORD.finditer(body):
        room = match[1] or match[2]
        if len(room) == 4 and room.startswith("20"):
            continue  # a year
        if not is_room(room, match[3] or ""):
            continue  # a count or a number that is no room of the map ("330 M indices")
        name = re.sub(r"(?: (?:of|the|in|on|near|under|by|a|an|and))+$", "", (match[3] or "").strip(" ,"))
        return room, name.strip(" ,")
    return "", ""


ROOM_LINE = re.compile(r"^Capture rooms?:\s*(.+)$", re.M)


def named_rooms(text: str) -> list[str]:
    named = ROOM_LINE.findall(text)
    return re.findall(r"\d{1,6}", named[-1]) if named else []


def ticket_room(text: str) -> tuple[str, str]:
    room, name = room_of(request_block(text))
    if room:
        return room, name
    named = named_rooms(text)
    if named:
        return named[0], map_names().get(named[0], "")
    return sample_room(text)


_MAP_NAMES: dict[str, str] | None = None


def map_names() -> dict[str, str]:
    """{room id: name} of the shipped map, read once; {} where the map cannot be read (then nothing is checked)."""
    global _MAP_NAMES
    if _MAP_NAMES is None:
        _MAP_NAMES = {}
        try:
            from bake.shared import mapxml
            from bake.shared.paths import map_path
            _MAP_NAMES = {r.id: r.name for r in mapxml.rooms_of(map_path())}
        except (OSError, ImportError, ValueError):
            _MAP_NAMES = {}
    return _MAP_NAMES


def is_room(room: str, name: str, names: dict[str, str] | None = None) -> bool:
    """Whether "ROOM Name" (or "room ROOM", name "") names a room of the map: the id is the map's and, with a name, the
    map's name for it starts with that name's first word ("330 M indices" is a count, not room 330, FEAT.355). True
    where the map is not at hand."""
    names = map_names() if names is None else names
    if not names:
        return True
    if room not in names:
        return False
    first = name.split(" ", 1)[0].lower() if name else ""
    return not first or names[room].lower().split(" ", 1)[0] == first


def rooms_in_text(text: str, names: dict[str, str] | None = None) -> list[str]:
    """Every room number the prose names that way, in order, once each (is_room(): only the map's rooms)."""
    found = []
    for match in ROOM_WORD.finditer(text):
        room = match[1] or match[2]
        if not (len(room) == 4 and room.startswith("20")) and room not in found and is_room(room, match[3] or "", names):
            found.append(room)
    return found


CASES_HEADING = re.compile(r"^## Cases to check[ \t]*$", re.M)


def cases_of(text: str) -> list[dict]:
    """The rows of the first table under `## Cases to check`: room, name and the other columns as the description."""
    match = CASES_HEADING.search(text)
    if not match:
        return []
    section = re.split(r"^## ", text[match.end():], maxsplit=1, flags=re.M)[0]
    lines = [line.strip() for line in section.splitlines() if line.strip().startswith("|")]
    if len(lines) < 2:
        return []
    split = lambda line: [cell.strip() for cell in line.strip("|").split("|")]  # noqa: E731
    header = [h.lower() for h in split(lines[0])]
    if "room" not in header:
        return []
    cases = []
    for line in lines[1:]:
        cells = split(line)
        if all(set(c) <= set("-: ") for c in cells):
            continue  # the |---| line
        cell = dict(zip(header, cells))
        rest = [f"{h}: {c}" if h not in ("description", "case") else c
                for h, c in zip(header, cells) if h not in ("room", "name") and c]
        cases.append({"room": cell.get("room", "").strip("`* "), "name": cell.get("name", ""),
                      "description": " | ".join(rest)})
    return cases


QUESTION_HEADING = re.compile(r"^## Question for the user[ \t]*$", re.M)
PICTURE_SUFFIXES = (".png", ".jpg", ".jpeg", ".webp", ".gif")


def question_section(text: str) -> tuple[int, int] | None:
    """(start, end) of the `## Question for the user` section (its heading to the next `## ` heading), or None."""
    match = QUESTION_HEADING.search(text)
    if not match:
        return None
    rest = re.search(r"^## ", text[match.end():], re.M)
    return match.start(), match.end() + rest.start() if rest else len(text)


def questions_of(text: str) -> dict:
    """{"intro", "items", "pictures"} of the record's question section: each bullet is a question (continuation lines
    joined), else the whole paragraph text is one; a `Pictures:` line lists picture paths. {} without the section."""
    span = question_section(text)
    if not span:
        return {}
    body = QUESTION_HEADING.sub("", text[span[0]:span[1]], count=1)
    pictures, lines = [], []
    for line in body.splitlines():
        if line.strip().lower().startswith("pictures:"):
            pictures += [p.strip(" `") for p in re.split(r"[,\s]+", line.split(":", 1)[1]) if p.strip(" `")]
        else:
            lines.append(line)
    items, intro, current = [], [], None
    for line in lines:
        if line.startswith("- "):
            current = [line[2:].strip()]
            items.append(current)
        elif current is not None and line.startswith("  ") and line.strip():
            current.append(line.strip())
        elif line.strip():
            current = None
            intro.append(line.strip())
    if items:
        return {"intro": " ".join(intro), "items": [" ".join(i) for i in items], "pictures": pictures}
    question = " ".join(intro)
    return {"intro": "", "items": [question] if question and question.casefold().rstrip(".") != "none" else [],
            "pictures": pictures}


QUESTION_ROOM = re.compile(NO_ROOM_BEFORE + r"(\d{3,6})\b(?!,-?\d|\.\d)")


def question_rooms(text: str, names: dict[str, str] | None = None) -> list[str]:
    """The rooms a question names: rooms_in_text(), then any bare number that is a room of the map ("Small Landing
    118302", "(11738)"), never a coordinate pair "(599,-74)". Without the map only rooms_in_text()."""
    names = map_names() if names is None else names
    found = rooms_in_text(text, names)
    if names:
        found += [m[1] for m in QUESTION_ROOM.finditer(text) if m[1] in names and m[1] not in found
                  and not (len(m[1]) == 4 and m[1].startswith("20"))]
    return list(dict.fromkeys(found))


def picture_file(path: str, storage: Path | None) -> Path | None:
    """The picture on this machine: `<storage>/...` under the storage folder, else a repo path; None when missing."""
    if not path.lower().endswith(PICTURE_SUFFIXES):
        return None
    if path.startswith("<storage>/"):
        if storage is None:
            return None
        file = storage / path[len("<storage>/"):]
    else:
        file = ROOT / path
    return file if file.is_file() else None


def build_questions(ids: list[str], root: Path = task_index.ROOT, storage: Path | None = None) -> list[dict]:
    """One block per active record with an open question (only the named ones when `ids`): id, group, title, rooms,
    the intro, the questions (each with its id ID?N and the rooms it names) and its pictures."""
    blocks = []
    wanted = set(ids)
    for record in task_index.load(root):
        if (wanted and record["id"] not in wanted) or record["status"] in task_index.FINAL:
            continue
        text = (root / record["path"]).read_text()
        found = questions_of(text)
        if not found.get("items"):
            continue
        room, name = ticket_room(text)
        pictures = [{"path": p, "url": f"/picture/{record['id']}/{n}" if picture_file(p, storage) else ""}
                    for n, p in enumerate(found["pictures"])]
        blocks.append({"id": record["id"], "group": GROUPS.get(record["kind"], record["kind"]),
                       "title": task_index.short_title(record, 160), "room": room, "room_name": name,
                       "intro": found["intro"], "pictures": pictures,
                       "items": [{"id": f"{record['id']}?{n}", "text": q, "rooms": question_rooms(q)}
                                 for n, q in enumerate(found["items"], 1)]})
    order = list(GROUPS.values())
    return sorted(blocks, key=lambda b: order.index(b["group"]) if b["group"] in order else len(order))


def picture_files(questions: list[dict], storage: Path | None) -> dict[str, Path]:
    """{URL path: file} of the pictures the questions name and this machine has: the only files the server gives."""
    return {p["url"]: picture_file(p["path"], storage) for q in questions for p in q["pictures"] if p["url"]}


def select(records: list[dict], ids: list[str], stage: str | None) -> list[dict]:
    """The named records, then (with `stage`) every active record at that stage; ValueError naming unknown ids."""
    by_id = {r["id"]: r for r in records}
    unknown = [i for i in ids if i not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids: " + ", ".join(unknown))
    chosen = [by_id[i] for i in dict.fromkeys(ids)]
    if stage:
        chosen += [r for r in records if r.get("stage") == stage and r["status"] not in task_index.FINAL
                   and r not in chosen]
    return chosen


def build_rows(ids: list[str], stage: str | None, root: Path = task_index.ROOT) -> list[dict]:
    """One page row per chosen ticket: id, group, title, status, room, room name and the request's words."""
    rows = []
    for record in select(task_index.load(root), ids, stage):
        text = (root / record["path"]).read_text()
        request = request_block(text)
        room, name = ticket_room(text)
        asked = task_index.asked_user_why(record) if record.get("stage") == PAGE_STAGE else None
        kept = {"request": None, "after": []} if asked else kept_pictures(text)
        rows.append({"id": record["id"], "group": GROUPS.get(record["kind"], record["kind"]),
                     "request_picture": str(kept["request"] or ""), "after_pictures": [str(p) for p in kept["after"]],
                     "title": task_index.short_title(record, 160), "status": record["status"],
                     "stage": record.get("stage", ""), "room": room, "room_name": name,
                     "request": str(request.get("description", "")).strip(),
                     "asked": {"day": asked[0], "why": asked[1], "question": str(record.get("stage_note", "")),
                               "no_picture": "no picture, decided by the user's word "
                                             + re.search(r"\d{4}-\d\d-\d\d", asked[1])[0]} if asked else None,
                     "cases": [{"id": f"{record['id']}#{n}", **case} for n, case in enumerate(cases_of(text), 1)]})
    order = list(GROUPS.values())
    return sorted(rows, key=lambda r: order.index(r["group"]) if r["group"] in order else len(order))


def kept_pictures(text: str) -> dict:
    """The ticket's request picture and the pictures it passed verification on (tools/finds.py, their one reader)."""
    import finds  # noqa: PLC0415
    return finds.kept_pictures(text)


def row_pictures(rows: list[dict]) -> dict[str, Path]:
    """{URL path: file} of the rows' kept pictures (the request, then the after pictures), and each row's picture fields
    turned into those URLs: a row shows the player's view when asking beside the view the fix was passed on (FIX.791 step 6)."""
    files = {}
    for row in rows:
        request = row.pop("request_picture", None)
        after = row.pop("after_pictures", None) or []
        row["request_url"] = f"/ticket/{row['id']}/request" if request else ""
        row["after_urls"] = [f"/ticket/{row['id']}/after/{n}" for n in range(len(after))]
        if request:
            files[row["request_url"]] = Path(request)
        files.update({url: Path(path) for url, path in zip(row["after_urls"], after)})
    return files


def render_page(rows: list[dict], token: str, template: Path = TEMPLATE, questions: list[dict] | None = None) -> str:
    """The template with the rows and questions embedded as JSON (`</` escaped so no record text can end the script)."""
    data = json.dumps({"rows": rows, "questions": questions or [], "token": token},
                      ensure_ascii=False).replace("</", "<\\/")
    return template.read_text().replace("__ROWS__", data)


# --- Submit ------------------------------------------------------------------------------------------------------

class Refused(ValueError):
    """A submitted body the server does not accept (the page shows the message)."""


def parse_results(body: bytes, rows: list[dict], token: str) -> list[dict]:
    """The submitted verdicts, one per row (a row missing from the body counts as skip); Refused on a bad body."""
    try:
        data = json.loads(body.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise Refused(f"not JSON: {error}") from error
    if not isinstance(data, dict) or data.get("token") != token:
        raise Refused("this page is not from the running accept.py (reload it)")
    known = {r["id"]: r for r in rows}
    cases = {c["id"]: (r["id"], c) for r in rows for c in r.get("cases") or []}
    noted = {}
    for item in data.get("cases") or []:
        ident = item.get("id") if isinstance(item, dict) else None
        if ident not in cases:
            raise Refused(f"unknown case {ident!r}")
        comment = str(item.get("comment") or "").strip()
        if comment:
            noted[ident] = comment
    given = {}
    for item in data.get("results") or []:
        ident, verdict = item.get("id"), item.get("verdict")
        comment = str(item.get("comment") or "").strip()
        if ident not in known:
            raise Refused(f"unknown ticket {ident!r}")
        if verdict not in VERDICTS:
            raise Refused(f"{ident}: the verdict must be one of {', '.join(VERDICTS)}")
        if verdict == "broken" and not comment:
            raise Refused(f"{ident}: Broken needs a comment")
        given[ident] = {"verdict": verdict, "comment": comment}
    results = [{"id": r["id"], "title": r["title"], "room": r["room"], "room_name": r["room_name"],
                **given.get(r["id"], {"verdict": "skip", "comment": ""})} for r in rows]
    for result in results:
        commented = [{"room": c["room"], "name": c["name"], "comment": noted[c["id"]]}
                     for c in known[result["id"]].get("cases") or [] if c["id"] in noted]
        if commented:
            result["cases"] = commented
    return results


def parse_answers(body: bytes, questions: list[dict]) -> list[dict]:
    """The submitted answers (non-empty only), each with its record id and question; Refused on an unknown question.
    The body was checked by parse_results (JSON, token) before."""
    data = json.loads(body.decode("utf-8"))
    known = {i["id"]: (q["id"], i["text"]) for q in questions for i in q["items"]}
    answers = []
    for item in data.get("answers") or []:
        ident = item.get("id") if isinstance(item, dict) else None
        if ident not in known:
            raise Refused(f"unknown question {ident!r}")
        answer = str(item.get("answer") or "").strip()
        if answer:
            answers.append({"id": known[ident][0], "question": known[ident][1], "answer": answer})
    return answers


def tally(results: list[dict]) -> dict[str, int]:
    return {v: sum(1 for r in results if r["verdict"] == v) for v in VERDICTS}


def write_results(storage: Path, now: datetime.datetime, results: list[dict], answers: list[dict]) -> Path:
    """The one writer of a results file: <storage>/acceptance/YYYY-MM-DD-HHMM.json, with -2, -3 ... when that minute
    already has one; created exclusively, so two writers at once never share a name."""
    folder = storage / "acceptance"
    folder.mkdir(parents=True, exist_ok=True)
    stem, n = now.strftime("%Y-%m-%d-%H%M"), 1
    text = json.dumps({"schema": 1, "by": "user", "created_at": now.isoformat(timespec="seconds"),
                       "results": results, "answers": answers}, indent=2, ensure_ascii=False) + "\n"
    while True:
        path = folder / (f"{stem}.json" if n == 1 else f"{stem}-{n}.json")
        try:
            with path.open("x") as out:
                out.write(text)
            return path
        except FileExistsError:
            n += 1


def summary_page(results: list[dict], path: Path, answers: list[dict] | None = None) -> str:
    counts = tally(results)
    answers = answers or []
    items = "".join(f"<li><b>{html.escape(r['id'])}</b> {r['verdict']}"
                    + (f": {html.escape(r['comment'])}" if r["comment"] else "") + "</li>" for r in results)
    items += "".join(f"<li><b>{html.escape(a['id'])}</b> answered: {html.escape(a['answer'])}</li>" for a in answers)
    return ("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>Indemma Acceptance sent</title>"
            "<style>:root{color-scheme:light dark}body{font:16px/1.45 system-ui,sans-serif;max-width:760px;"
            "margin:24px auto;padding:0 16px;background:Canvas;color:CanvasText}code{overflow-wrap:anywhere}</style>"
            f"</head><body><h1>Sent</h1><p>{counts['done']} done, {counts['broken']} broken, {counts['skip']} skipped, "
            f"{len(answers)} answers.</p><p>Results: <code>{html.escape(str(path))}</code></p><ul>{items}</ul>"
            "<p>The server has stopped; this page can be closed.</p></body></html>")


def handle_post(body: bytes, rows: list[dict], token: str, storage: Path,
                now: datetime.datetime | None = None,
                questions: list[dict] | None = None) -> tuple[int, str, Path | None]:
    """The Submit handler without a socket: (HTTP status, page, results file or None). Writes the results file and,
    when <storage>/laptop-channel/FROM-LAPTOP.md exists, appends the ACCEPTANCE line to it."""
    now = now or datetime.datetime.now()
    try:
        results = parse_results(body, rows, token)
        answers = parse_answers(body, questions or [])
    except Refused as error:
        return 400, f"<p>Refused: {html.escape(str(error))}</p>", None
    path = write_results(storage, now, results, answers)
    counts = tally(results)
    channel = storage / "laptop-channel" / "FROM-LAPTOP.md"
    if channel.is_file():
        with channel.open("a") as file:
            file.write(f"\n## ACCEPTANCE (user, {now:%H:%M}): {counts['done']} done, {counts['broken']} broken, "
                       f"{counts['skip']} skipped{f', {len(answers)} answers' if answers else ''}: {path}\n")
    return 200, summary_page(results, path, answers), path


def serve_html(page: bytes, submit, port: int, banner: str, files: dict[str, Path] | None = None) -> Path | None:
    """Serve `page` on 127.0.0.1 until one accepted Submit; `submit(body)` -> (status, page, results file or None).
    `files` maps a URL path to a file the page may show (nothing else is served). The one page server of the review
    tools (accept.py, finds_updates.py); returns the results file."""
    files = files or {}
    written: list[Path] = []

    class Handler(http.server.BaseHTTPRequestHandler):
        def reply(self, status: int, text: bytes) -> None:
            self.send_response(status)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(text)))
            self.end_headers()
            self.wfile.write(text)

        def do_GET(self):  # noqa: N802 (http.server's name)
            if self.path in files:
                data = files[self.path].read_bytes()
                self.send_response(200)
                kind = "image/" + files[self.path].suffix.lstrip(".").lower().replace("jpg", "jpeg")
                self.send_header("Content-Type", kind)
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
                return
            self.reply(200, page) if self.path in ("/", "/index.html") else self.reply(404, b"not found")

        def do_POST(self):  # noqa: N802
            if self.path != "/submit" or written:
                self.reply(404 if self.path != "/submit" else 409, b"already submitted")
                return
            body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
            status, text, path = submit(body)
            self.reply(status, text.encode("utf-8"))
            if path:
                written.append(path)
                threading.Thread(target=self.server.shutdown, daemon=True).start()

        def log_message(self, *args):
            pass

    with http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler) as server:
        print(f"{banner}: http://127.0.0.1:{port}/  (Ctrl-C to stop without results)", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            print("Stopped; nothing written.")
            return None
    return written[0] if written else None


def serve(rows: list[dict], port: int, storage: Path, questions: list[dict] | None = None) -> Path | None:
    """Serve the acceptance page until one accepted Submit; return the results file."""
    token, questions = secrets.token_hex(16), questions or []
    files = {**picture_files(questions, storage), **row_pictures(rows)}
    page = render_page(rows, token, questions=questions).encode("utf-8")
    asked = sum(len(q["items"]) for q in questions)
    return serve_html(page, lambda body: handle_post(body, rows, token, storage, questions=questions), port,
                      f"Acceptance page for {len(rows)} tickets and {asked} questions", files)


# --- apply -------------------------------------------------------------------------------------------------------

def acceptance_section(day: str, verdict: str, comment: str, source: str) -> str:
    quoted = "\n".join("> " + line if line else ">" for line in comment.splitlines())
    return (f"\n## Acceptance {day}: {verdict}\n\nThe user's words (tools/accept.py, {source}):\n\n{quoted}\n")


def cases_section(day: str, cases: list[dict], source: str) -> str:
    items = []
    for case in cases:
        lines = str(case.get("comment") or "").strip().splitlines() or [""]
        head = f"> - {case.get('room', '')} {case.get('name', '')}".rstrip() + ": "
        items.append(head + lines[0] + "".join("\n>   " + line if line else "\n>" for line in lines[1:]))
    return f"\n## Acceptance {day}: cases\n\nThe user's words on each case (tools/accept.py, {source}):\n\n" + "\n".join(items) + "\n"


def answer_section(day: str, question: str, answer: str, source: str) -> str:
    quoted = "\n".join("> " + line if line else ">" for line in answer.splitlines())
    return (f"\n## Answer {day}\n\nThe question: {question}\n\nThe user's words (tools/accept.py, {source}):\n\n"
            f"{quoted}\n")


def drop_question(text: str, question: str) -> str:
    """The record without that question in its `## Question for the user` section; the section goes when no question
    is left in it."""
    span = question_section(text)
    if not span:
        return text
    section = text[span[0]:span[1]]
    found = questions_of(section)
    rest = [q for q in found.get("items", []) if q != question]
    if rest == found.get("items", []):
        return text
    if not rest:
        return text[:span[0]] + text[span[1]:]
    lines = ["## Question for the user", ""]
    if found["intro"]:
        lines += [found["intro"], ""]
    lines += [f"- {q}" for q in rest] + [""]
    if found["pictures"]:
        lines += ["Pictures: " + ", ".join(found["pictures"]), ""]
    return text[:span[0]] + "\n".join(lines) + "\n" + text[span[1]:].lstrip("\n")


def reload(root: Path, ident: str) -> dict:
    """The record as it is on disk now (after an earlier write of this run)."""
    return next(r for r in task_index.load(root) if r["id"] == ident)


def apply(results_file: Path, root: Path = task_index.ROOT) -> list[str]:
    """Hand a results file to the records; return one line per change. ValueError (nothing changed) on unknown ids."""
    data = json.loads(results_file.read_text())
    results = data["results"]
    by_id = {r["id"]: r for r in task_index.load(root)}
    unknown = [r["id"] for r in results if r["id"] not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids, nothing applied: " + ", ".join(unknown))
    bad = [r["id"] for r in results if r["verdict"] not in VERDICTS]
    if bad:
        raise ValueError("unknown verdicts, nothing applied: " + ", ".join(bad))
    answers = data.get("answers") or []
    unknown = [a["id"] for a in answers if a["id"] not in by_id]
    if unknown:
        raise ValueError("unknown ticket ids, nothing applied: " + ", ".join(unknown))
    day = str(data.get("created_at", ""))[:10] or datetime.date.today().isoformat()
    changes = []
    for answer in answers:
        path = root / by_id[answer["id"]]["path"]
        text = path.read_text()
        section = answer_section(day, answer["question"], str(answer["answer"]).strip(), results_file.name)
        if section in text:
            continue  # applied before
        path.write_text(drop_question(text, answer["question"]).rstrip("\n") + "\n" + section)
        changes.append(f"{answer['id']}: added '## Answer {day}' with the user's words; the question left its section")
    for result in results:
        ident, verdict, comment = result["id"], result["verdict"], str(result.get("comment") or "").strip()
        cases = [c for c in result.get("cases") or [] if str(c.get("comment") or "").strip()]
        if cases:
            path = root / by_id[ident]["path"]
            section = cases_section(day, cases, results_file.name)
            if section not in path.read_text():
                with path.open("a") as file:
                    file.write(section)
                changes.append(f"{ident}: added '## Acceptance {day}: cases' with the user's words on {len(cases)} cases")
        if verdict == "skip":
            continue
        record = by_id[ident]
        path = root / record["path"]
        section = acceptance_section(day, verdict, comment, results_file.name) if comment else ""
        if section and section in path.read_text():
            continue  # this result was applied before
        if record.get(task_index.BLOCKED_FIELD) == "user":
            changes.append(f"{ident}: {verdict} REFUSED: blocked_on: user (answer its question first, then unblock)")
            continue
        if verdict == "done":
            if record["status"] != "done":
                task_index.set_status(root, record, "done")
                changes.append(f"{ident}: status done")
            current = reload(root, ident)
            if current.get("stage"):
                task_index.set_stage(root, current, "none")
                changes.append(f"{ident}: stage cleared")
        else:
            if record["status"] != "open":
                task_index.set_status(root, record, "open")
                changes.append(f"{ident}: status open")
            current = reload(root, ident)
            if current.get("stage") != "fixing":
                task_index.set_stage(root, current, "fixing", note=f"acceptance {day}: broken, see the record")
                changes.append(f"{ident}: stage fixing")
        if section:
            with path.open("a") as file:
                file.write(section)
            changes.append(f"{ident}: added '## Acceptance {day}: {verdict}' with the user's words")
    if changes:
        task_index.write_indexes(task_index.load(root), root, todo=task_index.on_main(root))
    return changes


# --- CLI ---------------------------------------------------------------------------------------------------------

def counts(root: Path = ROOT) -> str:
    """The line printed instead of an unverified page (FIX.791): what is verified, landed but not pictured, and open."""
    active = [r for r in task_index.load(root) if r["status"] not in task_index.FINAL]
    verified = sum(r.get("stage") == PAGE_STAGE for r in active)
    landed = sum(r.get("stage") in ("shots", "live") and bool(r.get("landed")) for r in active)
    return (f"verified (stage user, the page): {verified}; landed, not pictured yet: {landed}; "
            f"the rest is open or not landed: {len(active) - verified - landed}. Only the verified set opens.")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("ids", nargs="*", help="ticket ids, or `apply RESULTS.json`")
    parser.add_argument("--questions", action="store_true", help="only the open questions for the user")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args(argv)
    if args.ids[:1] == ["apply"]:
        if len(args.ids) != 2:
            parser.error("apply RESULTS.json")
        try:
            changes = apply(Path(args.ids[1]))
        except ValueError as error:
            print(error, file=sys.stderr)
            return 1
        print("\n".join(changes) if changes else "Nothing to change (already applied, or only skips).")
        return 0
    from bake.shared import paths  # noqa: PLC0415 (only the server needs the storage folder)
    storage = Path(paths.storage())
    stage = None if args.ids else PAGE_STAGE
    questions = build_questions(args.ids, storage=storage)
    asked = {q["id"] for q in questions}
    try:
        rows = [] if args.questions else build_rows([i for i in args.ids if i not in asked], stage)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    if args.questions and args.ids:
        unasked = [i for i in args.ids if i not in asked]
        if unasked:
            print("no open question in: " + ", ".join(unasked), file=sys.stderr)
    unchecked = [r["id"] for r in rows if r["stage"] != PAGE_STAGE and not r["cases"]]
    if unchecked:
        print("not at stage user (not verified by tools/verify_tickets.py): " + ", ".join(unchecked)
              + "; run capture, a verifier and apply first.\n" + counts(), file=sys.stderr)
        return 1
    if not rows and not questions:
        print(f"No tickets at stage {stage} and no open questions." if stage else "Nothing to show.")
        return 0
    path = serve(rows, args.port, storage, questions)
    if path:
        print(f"Results: {path}\nApply on a branch: python3 tools/accept.py apply {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
