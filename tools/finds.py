#!/usr/bin/env python3
"""Players' finds and map requests from the FEAT.125 Worker (services/requests-worker/), the one queue (FEAT.279).

    python3 tools/finds.py pull                  store the finds; clear requests already filed; count the rest
    python3 tools/finds.py review                list the requests waiting: arrival, reporter, contact, rooms, words
    python3 tools/finds.py accept ID,ID          preview them as MAPEDIT tickets
    python3 tools/finds.py accept ID,ID --write  file them as MAPEDIT tickets, then delete them on the Worker
    python3 tools/finds.py reject ID,ID --reason="..."   delete them on the Worker, with why
    python3 tools/finds.py updates [--store=items|exits|mobs|rooms] [--port=8766]   review page of the stored play updates
    python3 tools/finds.py apply-updates DECISIONS.json [--write]   merge the taken updates into the data (on a branch off origin/main)

Play updates (FEAT.417, tools/finds_updates.py): the client sends what its player learned as `update` records
{store: items|exits|mobs|rooms, key, entry}. `pull` stores them in keep/ like every find (verdict stored), never as tickets.
`updates` keeps the newest per (store, key, install), diffs each against the CURRENT entry of data/items/items.json
(items), data/world/exits.json (exits) or data/mobs/mobs.json (mobs), skips what main already has, marks installs that
disagree on a field as conflicts, and serves a review page (Take / Drop / comment); Submit writes
<storage>/finds-updates/YYYY-MM-DD-HHMM.json. `apply-updates` merges the taken entries (dictionaries merged, leaves
replaced, lists joined, a new key added; what stays out, and tools/mob_sides.py's hold, are in tools/finds_updates.py's
docstring) with the files' own layout; without --write it prints what would change.
With --write it refuses unless HEAD is a branch (not main) on the latest origin/main, then logs taken / dropped in
keep/ (verdict taken, dropped with the reason) and deletes the records on the Worker (they are already gone after a
pull; a missing one is no error). Applying twice changes nothing. Absorbs FEAT.406.

A player's request never becomes a ticket by itself (the user, 2026-11-07: "I would like the mapedits to go through your
control first"): Claude reads each with `review`, judges whether it makes sense for the map, and accepts or rejects it.

The Worker keeps a record until it is processed and then deletes it (POST /v1/admin/done), so every machine sees the
same queue and nothing is pulled twice (the user, 2026-11-14: "remove the tickets from the cloudflare worker as soon as
they get processed and placed in our ticket system"). No machine keeps a cursor or verdicts. A request is deleted only
after its ticket file exists (a failed write keeps it); one already filed as a MAPEDIT on any machine (its request_id in
a committed ticket) is deleted by the next pull. Run from a checkout with main's tickets.

The Worker's address comes from --url, INDEMMA_FINDS_URL or data/services.json's uploads (the deployed Worker); its admin token from
INDEMMA_FINDS_ADMIN_TOKEN or the file ~/.config/indemma/finds-admin-token (the user's, never committed). The evidence goes
to --out (default <keep>/finds/remote, tools/store_paths.py keep):

    records/<date>.jsonl     each processed record as exported, once, with its verdict (stored, filed, rejected)

A MAPEDIT ticket is committed, so the request it carries has no character name or full install id: only a short install
tag (the ticket's `reporter` field), the client version, the world key and when it arrived. The raw records in keep/ keep
the rest. The contact a player gave in the data collection program never enters a ticket: contacts.json beside records/ holds
the latest one per install tag, with the character name.

Pictures (FEAT.363): a request may carry a picture of the player's 3D view (the record's `picture` is its size). It is an
input, not a record: `pull` downloads the pictures of the requests waiting to <storage>/request-shots/<id>.webp
(tools/store_paths.py storage; never git, never keep/) only on the machine that is its own test host (TEST_HOST
empty in machine.conf: the Arch desktop), and deletes pictures there older than 30 days. `accept --write` reads each
picture with tools/request_picture_reader.py (a cheap model through tools/claude_batch.py's key and request shape, the
user's credit) together with the request's words and context, and writes `## What the picture shows` into the ticket;
then the Worker deletes the request and its picture. A request with a picture is filed only where its picture can be
read, and nothing is filed when a reading fails. FIX.791 step 5 (the user: "keep the screenshots with the tickets for later
use"): the filed ticket's picture is copied for good to <keep>/finds/request-pictures/<ID>.webp (keep/: it cost the player's
and the user's time and cannot be remade; never git, a player's screen may show names) and the ticket gets `## Request
picture` naming it, so the verifier can set the room after the fix beside the room the player asked about.
`keep-pictures` does the same for tickets filed before, whose picture is still in <storage>/request-shots.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

import mapedit_inbox  # noqa: E402
import records as ledger  # noqa: E402
import request_picture_reader  # noqa: E402
import service_addresses  # noqa: E402
import task_index  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

TOKEN_FILE = Path(store_paths.user_config("finds-admin-token"))
PAGE = 500
DONE_BATCH = 100
SHOT_DAYS = 30
MAX_PICTURE = 1100 * 1024


def default_out() -> Path:
    from bake.shared import paths
    return Path(paths.keep()) / "finds/remote"


def shots_dir() -> Path:
    """<storage>/request-shots: the players' pictures, on the test machine only, at most SHOT_DAYS old."""
    from bake.shared import paths
    return Path(paths.storage()) / "request-shots"


def keeps_pictures() -> bool:
    """Whether this machine keeps the players' pictures: only the one that is its own test host (TEST_HOST empty)."""
    from bake.shared import paths
    return not paths.machine("TEST_HOST", "")


def admin_token() -> str:
    token = store_paths.env("FINDS_ADMIN_TOKEN")
    if not token and TOKEN_FILE.exists():
        token = TOKEN_FILE.read_text().strip()
    if not token:
        raise SystemExit(f"no admin token: set INDEMMA_FINDS_ADMIN_TOKEN or write {TOKEN_FILE}")
    return token


def http_fetch(url: str, token: str, body: dict | None = None) -> dict:
    """GET `url`, or POST `body` as JSON to it, with the admin token."""
    headers = {"authorization": f"Bearer {token}", "user-agent": "mume3d-finds"}
    data = None
    if body is not None:
        data = json.dumps(body).encode()
        headers["content-type"] = "application/json"
    request = urllib.request.Request(url, data=data, headers=headers, method="POST" if body is not None else "GET")
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        raise SystemExit(f"{url}: HTTP {error.code} {error.read()[:200]!r}") from error


def http_bytes(url: str, token: str) -> bytes | None:
    """GET `url` with the admin token as bytes; None on 404."""
    request = urllib.request.Request(url, headers={"authorization": f"Bearer {token}", "user-agent": "mume3d-finds"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.read(MAX_PICTURE + 1)
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise SystemExit(f"{url}: HTTP {error.code} {error.read()[:200]!r}") from error


class Worker:
    """The Worker's admin side: what waits (export), a request's picture, and what is done (deleted)."""

    def __init__(self, base_url: str, token: str, fetch=http_fetch, fetch_bytes=http_bytes):
        self.base, self.token, self.fetch, self.fetch_bytes = base_url.rstrip("/"), token, fetch, fetch_bytes

    def picture(self, ident: str) -> bytes | None:
        """A request's picture (WebP bytes), or None when the Worker has none."""
        return self.fetch_bytes(f"{self.base}/v1/admin/pictures/{ident}", self.token)

    def records(self) -> list[dict]:
        """Every record still on the Worker, oldest first; the seq paging lives only in this call."""
        found, after = [], 0
        while True:
            page = self.fetch(f"{self.base}/v1/export?after={after}&limit={PAGE}", self.token)
            records = page.get("records", [])
            if not records:
                return found
            found.extend(records)
            after = page["next_after"]

    def done(self, ids: list[str]) -> list[str]:
        """Delete these records on the Worker; the ids it deleted (one already gone is no error)."""
        deleted = []
        for start in range(0, len(ids), DONE_BATCH):
            answer = self.fetch(f"{self.base}/v1/admin/done", self.token, {"ids": ids[start:start + DONE_BATCH]})
            deleted.extend(answer.get("deleted", []))
        return deleted


def log(out: Path, records: list[dict], verdict: str, **facts) -> None:
    """The evidence in keep/: each record once, as it was when it was processed."""
    if not records:
        return
    (out / "records").mkdir(parents=True, exist_ok=True)
    at = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
    with (out / "records" / f"{datetime.date.today().isoformat()}.jsonl").open("a") as file:
        for record in records:
            line = {**record, "verdict": verdict, "processed_at": at, **facts.get(record["id"], {})}
            file.write(json.dumps(line, ensure_ascii=False, sort_keys=True) + "\n")
    keep_contacts(out)


def contact(record: dict) -> str:
    given = (record.get("payload") or {}).get("contact")
    return "".join(c for c in given if c.isprintable()).strip()[:80] if isinstance(given, str) else ""


def stored_records(out: Path) -> list[dict]:
    found = []
    for path in sorted((out / "records").glob("*.jsonl")):
        for number, line in enumerate(path.read_text().splitlines(), 1):
            try:
                found.append(json.loads(line))
            except ValueError:
                print(f"{path.name}:{number}: a broken line, not read for the contacts")
    return found


def keep_contacts(out: Path) -> None:
    latest = {record["install_id"][:8]: record for record in sorted(stored_records(out), key=lambda r: r.get("received_at", ""))
              if record.get("kind") == "request"}
    kept = {tag: {"contact": contact(record), "character": record.get("character", ""), "received_at": record.get("received_at", "")}
            for tag, record in latest.items() if contact(record)}
    if kept or (out / "contacts.json").exists():
        mapedit_inbox.atomic_write(out / "contacts.json", json.dumps(kept, ensure_ascii=False, indent=2, sort_keys=True) + "\n")


def as_mrequest(record: dict) -> dict:
    """A request in the client's mrequest shape, with the remote facts a committed ticket may carry."""
    request = {key: value for key, value in record["payload"].items() if key != "contact"}
    if isinstance(request.get("context"), dict) and isinstance(request["context"].get("overlay_path"), str):
        request["context"] = {**request["context"], "overlay_path": mapedit_inbox.repo_path(request["context"]["overlay_path"])}
    if "credit_name" in request:
        name = mapedit_inbox.credit_name(request["credit_name"])
        if name:
            request["credit_name"] = name
        else:
            del request["credit_name"]
    request["remote"] = {"install": record["install_id"][:8], "client_version": record.get("client_version", ""),
                         "world_key": record.get("world_key", ""), "received_at": record.get("received_at", "")}
    return request


def problem(record: dict) -> str:
    """Why a request cannot be filed as it is; "" when it can."""
    request = as_mrequest(record)
    try:
        mapedit_inbox.validate(request)
    except ValueError as error:
        return str(error)
    if request["map"]["sha256"] and record.get("map_sha256") and request["map"]["sha256"] != record["map_sha256"]:
        return "map sha256 differs from the record's"
    return ""


def filed(root: Path) -> dict[str, str]:
    """request_id -> MAPEDIT id of every ticket in this checkout."""
    return {row["request_id"]: row["id"] for row in task_index.load(root) if row.get("request_id")}


def pictures_dir() -> Path:
    """<keep>/finds/request-pictures: each filed ticket's request picture, kept for good (FIX.791 step 5)."""
    from bake.shared import paths
    return Path(paths.keep()) / "finds/request-pictures"


PICTURE_SECTION = "## Request picture"
AFTER_DIR = "finds/after-pictures"


def after_dir() -> Path:
    """<keep>/finds/after-pictures/<ID>/: the pictures a verifier passed a ticket on, kept with it (FIX.791 step 6; the
    user, 2026-12-02: "keep the screenshots with the tickets for later use"). The acceptance page shows them beside the
    request picture."""
    from bake.shared import paths
    return Path(paths.keep()) / AFTER_DIR


def kept_names(text: str) -> dict:
    """The names (relative to keep/) of the pictures kept with a ticket: {"request": name or None, "after": [names]}, the
    request picture and the latest passed verification's. The one parser; kept_pictures() and the status page read it."""
    import re  # noqa: PLC0415
    request = re.search(r"<keep>/(finds/request-pictures/\S+\.webp)", text)
    passed = list(re.finditer(r"^## Verification (\d{4}-\d\d-\d\d): passed\n", text, re.M))
    after = []
    if passed:
        tail = text[passed[-1].end():].split("\n## ", 1)[0]
        after = re.findall(r"^- <keep>/(%s/\S+)$" % re.escape(AFTER_DIR), tail, re.M)
    return {"request": request[1] if request else None, "after": after}


def kept_pictures(text: str, keep: Path | None = None) -> dict:
    """The pictures kept with a ticket, as files on this machine (a name this machine's keep/ lacks is left out):
    {"request": the player's picture when asking or None, "after": the pictures of the latest passed verification}.
    The one reader of both (tools/accept.py's page, tools/verify_tickets.py's brief)."""
    if keep is None:
        from bake.shared import paths  # noqa: PLC0415
        keep = Path(paths.keep())
    names = kept_names(text)
    request_file = keep / names["request"] if names["request"] and (keep / names["request"]).is_file() else None
    return {"request": request_file, "after": [keep / m for m in names["after"] if (keep / m).is_file()]}


def capture_name(day: str, content: bytes, filename: str) -> str:
    return f"{hashlib.sha256(content).hexdigest()}-{day}-{filename}"


def keep_after_pictures(root: Path, row: dict, files: list[Path], day: str, kept: Path | None = None) -> list[str]:
    """Keep distinct passed captures and record the most recent set for the acceptance page."""
    target = (kept or after_dir()) / row["id"]
    names = []
    for shot in files:
        if not shot.is_file():
            continue
        content = shot.read_bytes()
        copy = target / f"{day}-{shot.name}"
        if "verification" in row or (copy.exists() and copy.read_bytes() != content):
            copy = target / capture_name(day, content, shot.name)
        if not copy.exists():
            target.mkdir(parents=True, exist_ok=True)
            temporary = copy.with_suffix(copy.suffix + ".part")
            temporary.write_bytes(content)
            temporary.replace(copy)
        elif copy.read_bytes() != content:
            raise ValueError(f"{row['id']}: retained picture content mismatch for {copy.name}")
        names.append(f"<keep>/{AFTER_DIR}/{row['id']}/{copy.name}")
    heading = f"## Verification {day}: passed"
    path = root / row["path"]
    text = path.read_text()
    latest = [f"<keep>/{name}" for name in kept_names(text)["after"]]
    if names and latest != names:
        path.write_text(text.rstrip("\n") + f"\n\n{heading}\n\nThe pictures the verifier passed it on (kept, FIX.791):\n"
                        + "".join(f"- {name}\n" for name in names))
    return names


def check_after_pictures(row: dict) -> None:
    target = after_dir() / row["id"]
    for name in row["visual_proof"]["pictures"]:
        leaf = Path(name).name
        if name != f"<keep>/{AFTER_DIR}/{row['id']}/{leaf}":
            raise ValueError(f"{row['id']}: invalid proof picture path")
        file = target / leaf
        digest = leaf.partition("-")[0]
        if not file.is_file() or digest != hashlib.sha256(file.read_bytes()).hexdigest():
            raise ValueError(f"{row['id']}: missing or changed proof picture {leaf}")


def keep_picture(root: Path, row: dict, shot: Path, kept: Path) -> bool:
    """Copy the request's picture to kept/<ID>.webp (once) and name it in the ticket (once); True when anything changed."""
    target = kept / f"{row['id']}.webp"
    changed = False
    if not target.exists():
        kept.mkdir(parents=True, exist_ok=True)
        temporary = target.with_suffix(".part")
        temporary.write_bytes(shot.read_bytes())
        temporary.replace(target)
        changed = True
    path = root / row["path"]
    text = path.read_text()
    if PICTURE_SECTION not in text:
        path.write_text(text.rstrip("\n") + f"\n\n{PICTURE_SECTION}\n\n<keep>/finds/request-pictures/{row['id']}.webp "
                        "(the player's view when asking; kept for the verifier and the user, FIX.791)\n")
        changed = True
    return changed


def keep_filed_pictures(root: Path, shots: Path, kept: Path) -> list[str]:
    """Every ticket with a `request_id` whose picture is still in `shots`: kept and named (keep_picture)."""
    done = []
    for row in task_index.load(root):
        shot = shot_path(shots, str(row.get("request_id", "")))
        if row.get("request_id") and shot.is_file() and keep_picture(root, row, shot, kept):
            done.append(row["id"])
    return done


def has_picture(record: dict) -> bool:
    return record.get("kind") == "request" and int(record.get("picture") or 0) > 0


def shot_path(shots: Path, ident: str) -> Path:
    return shots / f"{ident}.webp"


def fetch_picture(worker: Worker, record: dict, shots: Path) -> Path | None:
    """The request's picture on this machine, downloaded once; None when the Worker has none (or not a WebP)."""
    path = shot_path(shots, record["id"])
    if path.exists():
        return path
    data = worker.picture(record["id"])
    if not data or len(data) > MAX_PICTURE or data[:4] != b"RIFF" or data[8:12] != b"WEBP":
        return None
    shots.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(".part")
    temporary.write_bytes(data)
    temporary.replace(path)
    return path


def sweep_shots(shots: Path, days: int = SHOT_DAYS, now: float | None = None, waiting: set[str] | None = None) -> int:
    """Delete the pictures older than `days` (a filed ticket's own copy is in keep/, FIX.791); never one whose request still
    waits on the Worker (`waiting`: it is kept when the request is filed). How many went."""
    if not shots.is_dir():
        return 0
    limit = (now or time.time()) - days * 86400
    gone = 0
    for path in shots.iterdir():
        if path.stem in (waiting or set()):
            continue
        if path.is_file() and path.stat().st_mtime < limit:
            path.unlink()
            gone += 1
    return gone


TELEMETRY_DAYS = 1


def is_run_report(record: dict) -> bool:
    payload = record.get("payload")
    return (record["kind"] == "request" and isinstance(payload, dict) and payload.get("kind") == "run_report"
            and isinstance(payload.get("summary"), dict) and isinstance(payload.get("slowest"), list))


def telemetry_due(record: dict, now: datetime.datetime | None = None) -> bool:
    """Whether a performance report's frame records are still on their way: they are uploaded after the report itself."""
    if has_picture(record) or not record["payload"].get("telemetry"):
        return False
    received = datetime.datetime.fromisoformat(record["received_at"])
    return (now or datetime.datetime.now(datetime.timezone.utc)) - received < datetime.timedelta(days=TELEMETRY_DAYS)


def fetch_telemetry(worker: Worker, record: dict, folder: Path) -> Path | None:
    """A performance report's frame records, stored as they came (gzip); None when the Worker has none."""
    data = worker.picture(record["id"])
    if not data or data[:3] != b"\x1f\x8b\x08":
        return None
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"{record['id']}.jsonl.gz"
    temporary = path.with_suffix(".part")
    temporary.write_bytes(data)
    temporary.replace(path)
    return path


def pull(worker: Worker, out: Path, root: Path = ROOT, shots: Path | None = None, keep_pictures: bool | None = None,
         kept: Path | None = None) -> dict:
    """Store the finds and delete them on the Worker; delete requests already filed as tickets; the rest wait. On the
    machine that keeps pictures, download those of the requests waiting and delete the ones older than SHOT_DAYS."""
    records = worker.records()
    tickets = filed(root)
    reports = [record for record in records if is_run_report(record) and not telemetry_due(record)]
    telemetry = [fetch_telemetry(worker, record, out / "run-reports" / "telemetry") for record in reports if has_picture(record)]
    log(out / "run-reports", reports, "stored")
    records = [record for record in records if not is_run_report(record)]
    finds = [record for record in records if record["kind"] != "request"]
    already = [record for record in records if record["kind"] == "request" and record["id"] in tickets]
    log(out, finds, "stored")
    log(out, already, "filed", **{record["id"]: {"ticket": tickets[record["id"]]} for record in already})
    deleted = worker.done([record["id"] for record in finds + already + reports])
    kinds: dict[str, int] = {}
    for record in finds:
        kinds[record["kind"]] = kinds.get(record["kind"], 0) + 1
    done = {record["id"] for record in finds + already}
    with_pictures = [record for record in records if has_picture(record) and record["id"] not in done]
    keep_pictures = keeps_pictures() if keep_pictures is None else keep_pictures
    fetched, swept = 0, 0
    if keep_pictures:
        shots = shots or shots_dir()
        for record in with_pictures:
            fetched += 0 if shot_path(shots, record["id"]).exists() else int(fetch_picture(worker, record, shots) is not None)
        rows = task_index.by_id(task_index.load(root))
        for record in already:
            shot = shot_path(shots, record["id"])
            if shot.is_file() and tickets[record["id"]] in rows:
                keep_picture(root, rows[tickets[record["id"]]], shot, kept or pictures_dir())
        swept = sweep_shots(shots, waiting={record["id"] for record in records if record["id"] not in done})
    return {"finds": kinds, "run_reports": len(reports), "telemetry": sum(path is not None for path in telemetry),
            "telemetry_named": sum(bool(record["payload"].get("telemetry")) for record in reports), "already_filed": len(already), "deleted": len(deleted),
            "waiting": len(records) - len(finds) - len(already), "pictures": len(with_pictures),
            "pictures_fetched": fetched, "pictures_swept": swept, "keeps_pictures": keep_pictures}


def waiting(worker: Worker, root: Path = ROOT) -> list[dict]:
    """The requests on the Worker not filed as tickets yet, oldest first."""
    tickets = filed(root)
    return [record for record in worker.records() if record["kind"] == "request" and not is_run_report(record) and record["id"] not in tickets]


def chosen(worker: Worker, given: str, root: Path = ROOT) -> list[dict]:
    ids = [ident for ident in given.split(",") if ident]
    by_id = {record["id"]: record for record in waiting(worker, root)}
    unknown = [ident for ident in ids if ident not in by_id]
    if not ids or unknown:
        raise SystemExit("not waiting on the Worker: " + (", ".join(unknown) or "no ids given"))
    return [by_id[ident] for ident in ids]


def read_pictures(worker: Worker, records: list[dict], shots: Path, keep_pictures: bool, reader, say=print) -> dict[str, str]:
    """request_id -> its ticket section `## What the picture shows`, for every request with a picture; raises (and so files
    nothing) where a picture cannot be had or read."""
    sections, today = {}, datetime.date.today().isoformat()
    for record in records:
        if not has_picture(record):
            continue
        if not keep_pictures:
            raise SystemExit(f"{record['id']} carries a picture: accept it on the machine that keeps the pictures "
                             "(TEST_HOST empty in machine.conf), where tools/finds.py pull downloads them")
        path = fetch_picture(worker, record, shots)
        if path is None:
            raise SystemExit(f"{record['id']}: the Worker says it has a picture but sent none; pull again or reject it")
        try:
            reading = reader(as_mrequest(record), path)
        except (ValueError, SystemExit) as error:
            raise SystemExit(f"{record['id']}: the picture could not be read: {error}") from error
        sections[record["id"]] = request_picture_reader.section(reading, today)
        say(f"{record['id']}: picture read ({reading.get('model', '')}, about ${reading.get('dollars', 0.0):.4f})")
    return sections


def accept(worker: Worker, records: list[dict], out: Path, write: bool, root: Path = ROOT, shots: Path | None = None,
           keep_pictures: bool | None = None, reader=None, kept: Path | None = None) -> list[tuple[str, str]]:
    """File the requests as MAPEDIT tickets (or preview them); delete on the Worker only those whose ticket now exists.
    With --write a request's picture is read into its ticket first (read_pictures()); a preview spends nothing on it."""
    bad = {record["id"]: problem(record) for record in records if problem(record)}
    if bad:
        raise SystemExit("cannot file: " + "; ".join(f"{ident}: {why}" for ident, why in bad.items()))
    sections = {}
    if write and any(has_picture(record) for record in records):
        keep_pictures = keeps_pictures() if keep_pictures is None else keep_pictures
        sections = read_pictures(worker, records, shots or shots_dir(), keep_pictures, reader or request_picture_reader.read)
    requests = [as_mrequest(record) for record in records]
    if not write:
        return mapedit_inbox.import_requests(root, requests, write=False, pictures=sections)
    with ledger.write(f"finds.py accept: {len(records)} map-edit request(s) filed", root):
        imported = mapedit_inbox.import_requests(root, requests, write=True, pictures=sections)
        tickets = filed(root)
        done = [record for record in records if record["id"] in tickets]
        rows = task_index.by_id(task_index.load(root))
        for record in done:
            shot = shot_path(shots or shots_dir(), record["id"])
            if has_picture(record) and shot.is_file():
                keep_picture(root, rows[tickets[record["id"]]], shot, kept or pictures_dir())
    log(out, done, "filed", **{record["id"]: {"ticket": tickets[record["id"]]} for record in done})
    worker.done([record["id"] for record in done])
    return imported


def reject(worker: Worker, records: list[dict], out: Path, reason: str) -> None:
    log(out, records, "rejected", **{record["id"]: {"reason": reason} for record in records})
    worker.done([record["id"] for record in records])


def main(argv: list[str] | None = None, worker: Worker | None = None, root: Path = ROOT) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, default=None)
    parser.add_argument("--url", default=store_paths.env("FINDS_URL") or service_addresses.address("uploads"))
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("pull", help="store the finds, clear requests already filed, count what waits")
    sub.add_parser("review", help="list the map requests waiting for review")
    sub.add_parser("keep-pictures", help="keep the request pictures of tickets filed before, with their tickets")
    accepting = sub.add_parser("accept", help="file reviewed requests as MAPEDIT tickets")
    accepting.add_argument("ids")
    accepting.add_argument("--write", action="store_true", help="file the tickets, not only preview them")
    rejecting = sub.add_parser("reject", help="delete reviewed requests on the Worker, with why")
    rejecting.add_argument("ids")
    rejecting.add_argument("--reason", required=True)
    reviewing = sub.add_parser("updates", help="review page of the stored play updates")
    reviewing.add_argument("--store", choices=("items", "exits", "mobs", "rooms"))
    reviewing.add_argument("--port", type=int, default=8766)
    applying = sub.add_parser("apply-updates", help="merge the taken updates into the data files")
    applying.add_argument("decisions", type=Path)
    applying.add_argument("--write", action="store_true", help="write the files, log the records, delete on the Worker")
    args = parser.parse_args(argv)
    out = args.out or default_out()
    if args.command == "updates":
        import finds_updates  # noqa: PLC0415

        from bake.shared import paths  # noqa: PLC0415

        rows, same, older = finds_updates.build_rows(finds_updates.stored_updates(out), root, args.store,
                                                    finds_updates.player_names(Path(paths.storage())))
        print(f"{len(rows)} updates to review; {len(same)} already in main; {len(older)} replaced by a newer one")
        if rows:
            path = finds_updates.serve(rows, same, older, args.port, Path(paths.storage()))
            if path:
                print(f"Decisions: {path}\nApply on a fresh branch: python3 tools/finds.py apply-updates {path} --write")
        return 0
    if args.command == "apply-updates":
        import finds_updates  # noqa: PLC0415

        from bake.shared import paths  # noqa: PLC0415

        decisions = json.loads(args.decisions.read_text())
        if args.write and (why := finds_updates.on_fresh_branch(root)):
            print(why, file=sys.stderr)
            return 1
        lines, taken = finds_updates.apply_decisions(decisions, root, args.write,
                                                    finds_updates.player_names(Path(paths.storage())))
        print("\n".join(lines) if lines else "Nothing to change (already applied, or nothing taken).")
        if args.write:
            stored = [r for r in finds_updates.stored_updates(out)]
            done = finds_updates.mark(out, decisions, {r["id"] for r in taken}, stored)
            worker = worker or Worker(args.url, admin_token())
            worker.done(done)
            print(f"{len(done)} records marked in {out}")
        return 0
    if args.command == "keep-pictures":
        done = keep_filed_pictures(root, shots_dir(), pictures_dir())
        print(f"{len(done)} tickets got their request picture kept: {' '.join(done)}" if done else "Nothing to keep.")
        return 0
    worker = worker or Worker(args.url, admin_token())
    if args.command == "pull":
        summary = pull(worker, out, root)
        if summary["run_reports"]:
            print(f"Stored {summary['run_reports']} performance reports in {out / 'run-reports' / 'records'}, "
                  f"{summary['telemetry']} of {summary['telemetry_named']} frame records in {out / 'run-reports' / 'telemetry'}")
        print(f"stored finds {summary['finds']} in {out}; {summary['already_filed']} requests were already tickets; "
              f"{summary['deleted']} deleted on the Worker")
        if summary["keeps_pictures"]:
            print(f"pictures: {summary['pictures']} with waiting requests, {summary['pictures_fetched']} downloaded; "
                  f"{summary['pictures_swept']} older than {SHOT_DAYS} days deleted")
        elif summary["pictures"]:
            print(f"pictures: {summary['pictures']} waiting requests carry one; they are kept and read only on the test "
                  "machine (TEST_HOST empty): pull and accept those there")
        print(f"{summary['waiting']} map requests wait for review (tools/finds.py review)")
    elif args.command == "review":
        for record in waiting(worker, root):
            request = as_mrequest(record)
            why = problem(record)
            rooms = ", ".join(f"{room.get('name', '')} ({room.get('map_id', '')})" for room in request.get("rooms", [])
                              if isinstance(room, dict))
            print(f"{record['id']}  {record.get('received_at', '')}  "
                  f"reporter {record.get('character') or '-'} (install {record['install_id'][:8]})  contact {contact(record) or '-'}  "
                  f"version {record.get('client_version', '') or '-'}" + (f"  INVALID: {why}" if why else "") +
                  (f"  picture {int(record['picture']) // 1024} KB (read into the ticket at accept --write)"
                   if has_picture(record) else "") +
                  f"\n  rooms: {rooms}\n  {request.get('description', '')}\n")
    elif args.command == "accept":
        try:
            imported = accept(worker, chosen(worker, args.ids, root), out, args.write, root)
        except (ValueError, OSError) as error:
            print(error, file=sys.stderr)
            return 1
        for request_id, ident in imported:
            print(f"{request_id}\t{ident}")
        print(f"{'Filed' if args.write else 'Preview'}: {len(imported)} new tickets"
              + ("; deleted on the Worker" if args.write else ""))
    else:
        reject(worker, chosen(worker, args.ids, root), out, args.reason)
    return 0


if __name__ == "__main__":
    sys.exit(main())
