"""The cameras stored with the requests a ticket comes from: the one reader (ADR 0521).

A ticket's own requests are its JSON block, its `request_id` (the intake writes it) and its `requests` field
(task_index.py new/set --request). A request or ticket only named in the text is a guess: it is reported as unclear, never
decided. The kept finds lie on one machine; where they cannot be read the answer is unknown, never none.
"""
from __future__ import annotations

import functools
import json
import math
import re
from pathlib import Path
from typing import NamedTuple

import ticket_ids

REQUEST = re.compile(r"[0-9a-f]{32}")
REQUEST_IN_TEXT = re.compile(r"\b[0-9a-f]{32}\b")
SHORT_REQUEST = re.compile(r"\brequests?(?:\s+id)?\s+`?([0-9a-f]{8})\b", re.I)
PICTURE_IN_TEXT = re.compile(r"finds/request-pictures/(\S+?)\.webp")
BLOCK = re.compile(r"```json\s*(\{.*?\})\s*```", re.S)


class Camera(NamedTuple):
    room: str
    pose: str
    key: str
    source: str


class Cameras(NamedTuple):
    cameras: list[Camera]
    unclear: list[str]


def player_pose(camera: dict | None) -> str:
    """The `pose` view fields (X:Y:Z:HEADING:DOWN) of the camera the client recorded with the player's request
    (src/runtime/features/request_picture.gd camera_facts); '' when the request holds no complete one."""
    if not isinstance(camera, dict) or not isinstance(camera.get("position"), list):
        return ""
    try:
        x, y, z = (float(v) for v in camera["position"])
        heading, down = float(camera["heading_degrees"]), float(camera["looking_down_degrees"])
    except (TypeError, ValueError, KeyError, OverflowError):
        return ""
    if not all(math.isfinite(v) for v in (x, y, z, heading, down)) or not -90 <= down <= 90:
        return ""
    return f"{x:g}:{y:g}:{z:g}:{heading:g}:{down:g}"


def of_request(request: object, source: str) -> list[Camera]:
    import accept
    picture = request.get("picture") if isinstance(request, dict) else None
    camera = picture.get("camera") if isinstance(picture, dict) else None
    if not isinstance(camera, dict) or not camera.get("position"):
        return []
    room, pose = str(accept.room_of(request)[0] or ""), player_pose(camera)
    return [Camera(room, pose, f"{room}|{pose or camera['position']}", source)]


def of_blocks(text: str, source: str) -> list[Camera]:
    found = []
    for match in BLOCK.finditer(text):
        try:
            found += of_request(json.loads(match[1]), source)
        except ValueError:
            continue
    return found


def finds_dir() -> Path:
    from bake.shared import paths
    return Path(paths.keep()) / "finds" / "remote" / "records"


@functools.lru_cache(maxsize=2)
def _payloads(files: tuple[tuple[str, int], ...]) -> dict[str, dict]:
    found = {}
    for name, _changed in files:
        for line in Path(name).read_text().splitlines():
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if isinstance(entry, dict) and entry.get("kind") == "request" and isinstance(entry.get("payload"), dict):
                found[str(entry.get("id"))] = entry["payload"]
    return found


def payloads() -> dict[str, dict] | None:
    try:
        files = tuple((str(p), p.stat().st_mtime_ns) for p in sorted(finds_dir().glob("*.jsonl")))
        return _payloads(files) if files else None
    except (OSError, ImportError):
        return None


def of_find(root: Path, ident: str) -> list[Camera] | None:
    """The cameras of one request; None when neither the kept finds nor a filed ticket holds it here."""
    held = payloads()
    if held is not None:
        full = [i for i in held if i.startswith(ident)]
        if len(full) == 1:
            return of_request(held[full[0]], full[0])
    import task_index
    filed = [r for r in task_index.load(root) if str(r.get("request_id") or "").startswith(ident)]
    if len(filed) == 1 and "```json" in (text := (root / filed[0]["path"]).read_text()):
        return of_blocks(text, filed[0]["id"])
    return None


def ticket_row(root: Path, ident: str) -> dict | None:
    import task_index
    for kind in ticket_ids.KINDS.values():
        path = root / "docs/tasks/backlog" / kind.folder / f"{ident}.md"
        if path.is_file():
            return {**task_index.front_of(path.read_text()), "path": path.relative_to(root).as_posix()}
    return task_index.by_id(task_index.load(root)).get(ident)


def of_links(root: Path, row: dict, text: str, follow: bool) -> Cameras:
    cameras, unclear = of_blocks(text, row["id"]), []
    links = [str(i) for i in row.get("requests") or []]
    if row.get("request_id") and "```json" not in text:
        links.append(str(row["request_id"]))
    for link in links:
        if REQUEST.fullmatch(link):
            found = of_find(root, link)
            if found is None:
                unclear.append(f"camera unknown: request {link} cannot be read on this machine")
            cameras += found or []
        elif follow and (other := ticket_row(root, link)):
            theirs = of_links(root, other, (root / other["path"]).read_text(), False)
            cameras += theirs.cameras
            unclear += theirs.unclear
        elif follow:
            unclear.append(f"camera unknown: no record {link}")
    return Cameras(list({c.key: c for c in reversed(cameras)}.values())[::-1], unclear)


def named_only(root: Path, row: dict, text: str) -> list[str]:
    import verification_routes as routes
    guesses = {}
    for ident in [*REQUEST_IN_TEXT.findall(text), *SHORT_REQUEST.findall(text)]:
        if any(known.startswith(ident) for known in guesses):
            continue
        found = of_find(root, ident)
        if found or (found is None and re.search(rf"(?:requests?(?: id)?\s+`?|request-pictures/){ident}", text, re.I)):
            guesses[ident] = f"request {ident}"
    asked = routes.section(text, "Goal and scope") or routes.section(text, "Request")
    asked = re.split(r"^(?:Outcome|Depends on|Constraints|Fact and owner):", asked, maxsplit=1, flags=re.M)[0]
    pictures = PICTURE_IN_TEXT.findall(text)
    for ident in dict.fromkeys(ticket_ids.TICKET.findall(" ".join([str(row.get("title") or ""), asked, *pictures]))):
        other = ticket_row(root, ident) if ident != row["id"] else None
        if other:
            theirs = of_links(root, other, (root / other["path"]).read_text(), False)
            if theirs.cameras or theirs.unclear:
                guesses[ident] = ident
    if not guesses and row["id"] in pictures:
        guesses[row["id"]] = "a kept request picture whose request is not named"
    return [f"camera unclear: the text names {', '.join(guesses.values())}; say whose request it is with "
            f"task_index.py set {row['id']} --request=ID or --request=none --note=WHY"] if guesses else []


def request_cameras(root, row: dict, text: str) -> Cameras:
    root = Path(root)
    found = of_links(root, row, text, True)
    if found.cameras or found.unclear or row.get("request_id") or isinstance(row.get("requests"), list):
        return found
    return Cameras([], named_only(root, row, text))
