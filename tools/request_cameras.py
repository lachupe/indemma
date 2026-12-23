"""The cameras stored with the requests a ticket comes from: the one reader (ADR 0521).

A ticket's own requests are its JSON block, its `request_id` (the intake writes it) and its `requests` field
(task_index.py new/set --request), whose tickets are followed to the end. A request or ticket only named in the text is a
guess: it is reported as unclear, never decided, until it is linked or stands in `dropped_requests` (set --drop-request).
The kept finds lie on one machine; what cannot be read is unknown, never none.
"""
from __future__ import annotations

import functools
import json
import math
import re
import sys
from pathlib import Path
from typing import NamedTuple

import ticket_ids

ROOT = str(Path(__file__).resolve().parent.parent)
if ROOT not in sys.path:
    sys.path.append(ROOT)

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
        for line in Path(name).read_text(errors="replace").splitlines():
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


def same(one: str, other: str) -> bool:
    if ticket_ids.TICKET.fullmatch(one) or ticket_ids.TICKET.fullmatch(other):
        return one == other
    return one.startswith(other) or other.startswith(one)


def answers(text: str, ident: str) -> bool:
    for match in BLOCK.finditer(text):
        try:
            asked = json.loads(match[1])
        except ValueError:
            continue
        if str(asked.get("request_id") or "").startswith(ident):
            return True
    return False


def of_find(root: Path, ident: str) -> list[Camera] | None:
    """The cameras of one request; None when neither the kept finds nor a filed ticket's own block holds it here."""
    held = payloads()
    if held is not None:
        full = [i for i in held if i.startswith(ident)]
        if len(full) == 1:
            return of_request(held[full[0]], full[0])
    import task_index
    filed = [r for r in task_index.load(root) if str(r.get("request_id") or "").startswith(ident)]
    if len(filed) == 1 and answers(text := (root / filed[0]["path"]).read_text(), ident):
        return of_blocks(text, filed[0]["id"])
    return None


def ticket_text(root: Path, ident: str) -> tuple[dict, str] | None:
    import task_index
    for kind in ticket_ids.KINDS.values():
        path = root / "docs/tasks/backlog" / kind.folder / f"{ident}.md"
        if path.is_file():
            text = path.read_text()
            return {**task_index.front_of(text), "path": path.relative_to(root).as_posix()}, text
    row = task_index.by_id(task_index.load(root)).get(ident)
    return (row, (root / row["path"]).read_text()) if row else None


def of_name(root: Path, ident: str, seen: set[str]) -> Cameras:
    if not ticket_ids.TICKET.fullmatch(ident):
        found = of_find(root, ident)
        return Cameras(found or [], [] if found is not None else [f"camera unknown: request {ident} cannot be read on this machine"])
    if not (other := ticket_text(root, ident)):
        return Cameras([], [f"camera unknown: no record {ident}"])
    if other[0]["id"] in seen:
        return Cameras([], [])
    return of_ticket(root, *other, seen)


def named_in(root: Path, row: dict, text: str) -> list[str]:
    import task_index
    import verification_routes as routes
    names = []
    for ident in [*REQUEST_IN_TEXT.findall(text), *SHORT_REQUEST.findall(text)]:
        asked = re.search(rf"(?:requests?(?: id)?\s+`?|request-pictures/){ident}", text, re.I)
        if not any(name.startswith(ident) for name in names) and (asked or of_find(root, ident)):
            names.append(ident)
    asked = routes.section(text, "Goal and scope") or routes.section(text, "Request")
    asked = re.split(r"^(?:Outcome|Depends on|Constraints|Fact and owner):", asked, maxsplit=1, flags=re.M)[0]
    pictures = PICTURE_IN_TEXT.findall(text)
    names += [i for i in ticket_ids.TICKET.findall(" ".join([task_index.read_title(text), asked, *pictures])) if i != row["id"]]
    if row["id"] in pictures and not names and not row.get("requests"):
        names.append(row["id"])
    return list(dict.fromkeys(names))


def of_ticket(root: Path, row: dict, text: str, seen: set[str]) -> Cameras:
    seen.add(row["id"])
    cameras, unclear = of_blocks(text, row["id"]), []
    links = [str(i) for i in row.get("requests") or [] if str(i) != row["id"]]
    own = str(row.get("request_id") or "")
    if own and not answers(text, own):
        links.append(own)
    for link in links:
        theirs = of_name(root, link, seen)
        cameras += theirs.cameras
        unclear += [f"through {link}: {u}" if ticket_ids.TICKET.fullmatch(link) else u for u in theirs.unclear]
    known = {c.key for c in cameras}
    dropped = [str(i) for i in row.get("dropped_requests") or []]
    guesses = []
    for name in named_in(root, row, text) if not own else []:
        if any(same(name, i) for i in [*links, *dropped]):
            continue
        theirs = of_name(root, name, seen)
        if name == row["id"]:
            guesses.append("a kept request picture whose request is not named")
        elif theirs.unclear or any(c.key not in known for c in theirs.cameras):
            guesses.append(name if ticket_ids.TICKET.fullmatch(name) else f"request {name}")
    if guesses:
        unclear.append(f"camera unclear: the text of {row['id']} names {', '.join(guesses)}; say whose request it is with "
                       f"task_index.py set {row['id']} --request=ID, or --drop-request=ID --note=WHY where it is only quoted")
    return Cameras(list({c.key: c for c in reversed(cameras)}.values())[::-1], unclear)


def request_cameras(root, row: dict, text: str) -> Cameras:
    try:
        return of_ticket(Path(root), row, text, set())
    except (ValueError, KeyError, TypeError, AttributeError, OSError, RecursionError) as error:
        return Cameras([], [f"camera unknown: a request behind {row['id']} cannot be read ({type(error).__name__}: {error})"])
