"""Players' map requests (mrequest) as canonical MAPEDIT tickets, once per identity: the check and the writer.

A library of tools/finds.py, the one intake (FEAT.279, FEAT.280): the client only uploads a request to the Worker, so
there is no local inbox to read on any machine. import_requests() previews by default; with write=True it files the
tickets under one lock per Git repository and is safe to retry (a request_id already in a ticket is skipped).
"""
from __future__ import annotations

import contextlib
import datetime
import fcntl
import json
import math
import os
import re
import subprocess
import time
import tempfile
from pathlib import Path

import task_index

ROOT = Path(__file__).resolve().parent.parent
REQUEST_ID = re.compile(r"[0-9a-f]{32}")


def validate(value: object) -> dict:
    if not isinstance(value, dict) or type(value.get("schema_version")) is not int or value["schema_version"] != 1:
        raise ValueError("expected request schema_version 1")
    ident = value.get("request_id")
    if not isinstance(ident, str) or REQUEST_ID.fullmatch(ident) is None:
        raise ValueError("request_id must be 32 lowercase hex characters")
    description = value.get("description")
    if not isinstance(description, str) or not description.strip() or len(description) > 4096:
        raise ValueError("description must contain 1–4096 characters")
    timestamp = value.get("created_at", "")
    if not isinstance(timestamp, str) or not timestamp.endswith("Z"):
        raise ValueError("created_at must be UTC ISO time ending in Z")
    datetime.datetime.fromisoformat(timestamp[:-1] + "+00:00")
    source, rooms, context = value.get("map"), value.get("rooms"), value.get("context")
    if not isinstance(source, dict) or not all(isinstance(source.get(k), str) for k in ("source", "name", "sha256")):
        raise ValueError("map must include source, name and sha256")
    if source["sha256"] and re.fullmatch(r"[0-9a-f]{64}", source["sha256"]) is None:
        raise ValueError("invalid map sha256")
    if not isinstance(rooms, list) or not rooms:
        raise ValueError("at least one captured room is required")
    for room in rooms:
        if not isinstance(room, dict) or not all(isinstance(room.get(k), str) and room[k] for k in ("key", "map_id")):
            raise ValueError("each room needs a stable key and map_id")
        if not isinstance(room.get("name"), str) or not isinstance(room.get("authored"), dict) or not isinstance(room.get("display"), dict):
            raise ValueError("room name and authored/display context are required")
        authored, display = room["authored"], room["display"]
        cell = room.get("mmapper_cell")
        if not isinstance(cell, list) or len(cell) != 3 or any(type(n) is not int for n in cell):
            raise ValueError("mmapper_cell must contain three integers")
        for geometry, field, length in ((authored, "centre", 2), (authored, "size", 2), (display, "position", 3)):
            vector = geometry.get(field)
            if not isinstance(vector, list) or len(vector) != length or any(
                    type(n) not in (int, float) or not math.isfinite(n) for n in vector):
                raise ValueError(f"{field} must contain {length} finite numbers")
        if not all(isinstance(geometry.get("frame"), str) for geometry in (authored, display)) or type(authored.get("storey")) is not int:
            raise ValueError("authored/display frames and integer storey are required")
    if not isinstance(context, dict) or context.get("selection") not in {"selected", "viewed", "current"}:
        raise ValueError("invalid selection context")
    if not all(isinstance(context.get(k), str) for k in ("viewed_room", "current_room", "selected_space", "overlay_path")):
        raise ValueError("complete room/space/overlay context is required")
    return value


CREDIT_NAME_LIMIT = 40


def credit_name(value: object) -> str:
    if not isinstance(value, str):
        return ""
    name = " ".join(value.split())
    if not name or len(name) > CREDIT_NAME_LIMIT or any(not c.isprintable() for c in name) or any(c in name for c in "<>[]`"):
        return ""
    return name


def repo_path(path: str) -> str:
    """A path as the project names it, never one machine's (tickets are committed): data/... from wherever a checkout or
    data root held it, user://... as it is, else the file's name. The client writes them so since 2026-11-07
    (MapeditRequest.repo_path()); older requests carried absolute paths."""
    if not path or path.startswith(("user://", "data/")):
        return path
    if path.startswith("res://"):
        return path[len("res://"):]
    match = re.search(r"/(data/.+)$", path)
    return match[1] if match else Path(path).name


def markdown(request: dict, ident: str, picture: str = "") -> str:
    """The ticket; `picture` is its `## What the picture shows` section (FEAT.363), read at intake, or "" without one."""
    title = " ".join(request["description"].split())[:100]
    metadata = {"id": ident, "kind": "mapedit", "status": "open", "priority": "P1",
                "area": "geometry/presentation", "renamed_from": [], "owner": "unassigned",
                "request_id": request["request_id"], "requested_at": request["created_at"]}
    metadata["verification"] = {} if request.get("kind") == "bug" else {
        "visual": "Check every requested change in the reported room and inspect the whole room"}
    if credit_name(request.get("credit_name")):
        metadata["credit_name"] = credit_name(request["credit_name"])
    header = "---\n" + "".join(f"{k}: {task_index.encoded(v)}\n" for k, v in metadata.items()) + "---\n"
    # Store the original text and context as data, so Markdown in a description cannot alter metadata.
    return header + f"\n# {ident} — {title}\n\n## Request and captured context\n\n" + \
        "```json\n" + json.dumps(request, ensure_ascii=False, indent=2) + "\n```\n\n" + picture + \
        "## Acceptance\n\n- <Refine the request into observable outcomes before work.>\n\n" + \
        "## Processing and acceptance\n\nProcess with compatible small requests in one batch. Verify the requested result\n" + \
        "for these room keys, record the authored edit/provenance and undo, and link the\n" + \
        "shared batch checks/gate. Keep this ticket's visual acceptance separate.\n\n" + \
        "Outcome / batch / undo / visual acceptance: pending.\n"


def atomic_write(path: Path, text: str, *, exclusive: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".mapedit-", dir=path.parent)
    try:
        with os.fdopen(fd, "w") as file:
            file.write(text)
            file.flush()
            os.fsync(file.fileno())
        if exclusive:
            os.link(temporary, path)
        else:
            os.replace(temporary, path)
    finally:
        Path(temporary).unlink(missing_ok=True)


FOLLOWED_STAGES = ("fixing", "shots", "user")


def followed(root: Path, rows: list[dict], request: dict, ident: str) -> list[dict]:
    """The active tickets a fresh request on the same room follows (FIX.791 step 6): a map edit at fixing, shots or user
    whose own request names the room the player asked from. The new ticket carries their ask; they close as superseded."""
    import accept  # noqa: PLC0415  (its request_block()/room_of() read a record's request)
    room, _ = accept.room_of(request)
    if not room:
        return []
    out = []
    for row in rows:
        if row["id"] == ident or row["kind"] != "mapedit" or row["status"] in task_index.FINAL:
            continue
        if row.get("stage") not in FOLLOWED_STAGES:
            continue
        older, _ = accept.room_of(accept.request_block((root / row["path"]).read_text()))
        if older == room:
            out.append(row)
    return out


def link_follows(root: Path, ident: str, request: dict, day: str) -> list[str]:
    """Write `follows: OLD` on the new ticket and close each older one as superseded by it; the ids closed."""
    rows = task_index.load(root)
    olds = followed(root, rows, request, ident)
    if not olds:
        return []
    new = next(r for r in rows if r["id"] == ident)
    task_index.set_field(root, new, "follows", ", ".join(r["id"] for r in olds))
    for old in olds:
        task_index.supersede(root, old, ident, f"A fresh request on the same room ({ident}, {day}) carries its ask; the "
                             "page shows the new one only (FIX.791 step 6).", day)
    return [r["id"] for r in olds]


def import_requests(root: Path, requests: list[dict], *, write: bool = False,
                    pictures: dict[str, str] | None = None) -> list[tuple[str, str]]:
    """`pictures`: request_id -> its ticket section `## What the picture shows` (FEAT.363), for requests with one."""
    # Reject a malformed/conflicting batch before creating any canonical ticket.
    unique = {}
    for request in requests:
        validate(request)
        ident = request["request_id"]
        if ident in unique and unique[ident] != request:
            raise ValueError(f"conflicting copies of request {ident}")
        unique[ident] = request
    # One integration processor; the lock also serializes invocations sharing a Git repository.
    common = subprocess.run(["git", "rev-parse", "--git-common-dir"], cwd=root, capture_output=True, text=True)
    lock_dir = (root / common.stdout.strip()).resolve() if common.returncode == 0 else root
    with contextlib.ExitStack() as stack:
        if write:
            lock = stack.enter_context((lock_dir / ".mapedit-import.lock").open("a"))
            fcntl.flock(lock, fcntl.LOCK_EX)
        rows = task_index.load(root)
        seen = {row.get("request_id") for row in rows}
        number = task_index.next_number("MAPEDIT", rows, root, fetch=write) - 1
        imported = []
        for request in unique.values():
            if request["request_id"] in seen:
                continue
            number += 1
            if write:
                # Reserved through origin like `task_index.py new`; offline, the processor's own counter stands.
                try:
                    number = max(number, task_index.reserve("MAPEDIT", rows, root))
                except task_index.Offline:
                    pass
            ident = f"MAPEDIT.{number}"
            if write:
                path = root / f"docs/tasks/backlog/mapedits/{ident}.md"
                atomic_write(path, markdown(request, ident, (pictures or {}).get(request["request_id"], "")), exclusive=True)
            imported.append((request["request_id"], ident))
            seen.add(request["request_id"])
            if write:
                link_follows(root, ident, request, time.strftime("%Y-%m-%d"))
        if write:
            # If index writing fails, requests remain and existing request_id metadata makes retry safe.
            rows = task_index.load(root)
            for path, text in {**task_index.indexes(rows), **task_index.local_indexes(rows)}.items():
                atomic_write(root / path, text)
        return imported
