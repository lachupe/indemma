#!/usr/bin/env python3
"""Play updates (FEAT.417): review them against the repo's data and apply the taken ones. Used through tools/finds.py
(`updates`, `apply-updates`); the contract is in docs/tasks/backlog/features/FEAT.417.md.

An `update` record carries payload {store: items|exits|mobs|rooms, key, entry}: the entry (or the parts the client owns) of one
key in the section of the file that owns the store. `pull` stores them in keep/finds/remote/records/<date>.jsonl like every
find; here they are read back, never from the Worker. Newest per (store, key, install) counts; a record with a later
`taken` or `dropped` line in the log is decided.

Apply = deep merge of `entry` into the file's entry at `key` (dictionaries merged, leaves and lists replaced; a new key is
added in sorted place). The files keep their layout: one space indent, keys in file order, UTF-8, a final newline.

The store `rooms` (FEAT.867) is the map seed, data/map: an entry holds the name, description, area or terrain MUME gives
now, and is written into the seed's room of that key. A room the seed lacks is only shown (its exits name the neighbours);
it has no place on the map, so it is never written here.
"""
from __future__ import annotations

import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

import accept  # noqa: E402
import finds  # noqa: E402

from bake.shared import map_seed  # noqa: E402

TEMPLATE = ROOT / "tools/finds/updates.html"
STORES = {"items": ("data/items/items.json", "items"), "exits": ("data/world/exits.json", "exits"),
          "mobs": ("data/mobs/mobs.json", "mobs"), "rooms": ("data/map", "")}
ROOM_FIELDS = ("name", "description", "area", "terrain")
DECIDED = ("taken", "dropped")
MISSING = object()
SOMEBODY = re.compile(r"(?i)\(linkless\)|\bcorpse of\b")
NO_THING = re.compile(r"(?m)^.+ (is in (an excellent|awful) condition|is in very bad shape|looks pretty hurt|has (a few|several|some)( \w+)* (scratches|bruises|wounds))\.|\bis using:|^OB: +-?\d+%|^(- )?\d+#: |messages? \(out of")
INSIDE = re.compile(r"(?m)^In .*\((here|carried|used|worn)\) ?:")


def stored_updates(out: Path) -> list[dict]:
    """Every update record in the keep log not yet decided, oldest first (a record seen twice counts once)."""
    seen, decided = {}, set()
    for path in sorted((out / "records").glob("*.jsonl")) if (out / "records").is_dir() else []:
        for line in path.read_text().splitlines():
            if not line.strip():
                continue
            record = json.loads(line)
            if record.get("verdict") in DECIDED:
                decided.add(record["id"])
            elif record.get("kind") == "update" and record["id"] not in seen:
                seen[record["id"]] = record
    return sorted((r for i, r in seen.items() if i not in decided), key=lambda r: (r.get("created_at", ""), r["id"]))


def thing_words(key: str, reply: str) -> str:
    if SOMEBODY.search(key) or NO_THING.search(reply):
        return ""
    inside = INSIDE.search(reply)
    return reply[:inside.start()].strip() if inside else reply


def private(payload: dict) -> bool:
    if payload.get("store") != "items":
        return False
    key, reply = str(payload.get("key") or ""), str((payload.get("entry") or {}).get("description") or "")
    return bool(SOMEBODY.search(key)) or (reply != "" and thing_words(key, reply) != reply)


def valid(record: dict) -> bool:
    payload = record.get("payload") or {}
    if not isinstance(payload.get("entry"), dict) or private(payload):
        return False
    return payload.get("store") in STORES and isinstance(payload.get("key"), str) and payload["key"] != ""


def newest(records: list[dict]) -> tuple[list[dict], list[dict]]:
    """(the newest valid record per (store, key, install), the older ones they replace), both oldest first."""
    by_slot: dict[tuple, dict] = {}
    older = []
    for record in sorted(records, key=lambda r: (r.get("created_at", ""), r["id"])):
        if not valid(record):
            continue
        slot = (record["payload"]["store"], record["payload"]["key"], record.get("install_id", ""))
        if slot in by_slot:
            older.append(by_slot[slot])
        by_slot[slot] = record
    return list(by_slot.values()), older


# The fields that say only when a client saw something (the day of a look, of a first meeting): they are left out of an
# update's id (FindsShare.content_id(), the same list) and an update that differs from main only in them is already in it.
VOLATILE = ("at", "first_seen")


def only_volatile(rows: list[dict]) -> bool:
    """Whether every changed field of a diff is a day stamp (VOLATILE)."""
    return all(row["field"].rsplit(".", 1)[-1] in VOLATILE for row in rows)


def deep_merge(base, entry):
    """`entry` laid over `base`: dictionaries merged recursively, leaves and lists replaced, a null leaf removes the key
    (no error when absent). Returns a new value."""
    if isinstance(base, dict) and isinstance(entry, dict):
        merged = dict(base)
        for key, value in entry.items():
            if value is None:
                merged.pop(key, None)
            else:
                merged[key] = deep_merge(base.get(key), value)
        return merged
    if isinstance(entry, dict):
        return deep_merge({}, entry)
    return entry


def field_diff(current, entry, prefix: str = "") -> list[dict]:
    """The fields `entry` would change in `current`: [{field, old, new, added, removed}]. A field is a leaf (a scalar, a
    list, or a null that removes a key); removing a key that is absent changes nothing."""
    rows = []
    for key, new in entry.items():
        path = f"{prefix}.{key}" if prefix else str(key)
        have = current.get(key, MISSING) if isinstance(current, dict) else MISSING
        if new is None:
            if have is not MISSING:
                rows.append({"field": path, "old": have, "new": None, "added": False, "removed": True})
        elif isinstance(new, dict) and new:
            rows.extend(field_diff(have if isinstance(have, dict) else None, new, path))
        elif have is MISSING or have != new:
            rows.append({"field": path, "old": None if have is MISSING else have, "new": new, "added": have is MISSING,
                         "removed": False})
    return rows


def room_table(seed) -> dict:
    return {room.key: {tag: room.first(tag) for tag in ROOM_FIELDS if room.first(tag) is not None} for room in seed.rooms}


def room_text(current, entry: dict) -> dict:
    """`entry` as the seed writes it: only its texts, a description ending with the line break the seed keeps, and a text
    that differs from the seed's only in white space as the seed has it."""
    have = current if isinstance(current, dict) else {}
    out = {}
    for tag in ROOM_FIELDS:
        if not isinstance(entry.get(tag), str) or not entry[tag].strip():
            continue
        text = entry[tag].strip() + "\n" if tag == "description" else " ".join(entry[tag].split())
        out[tag] = have[tag] if " ".join(have.get(tag, "").split()) == " ".join(text.split()) else text
    if current is MISSING and isinstance(entry.get("exits"), dict):
        out["exits"] = entry["exits"]
    return out


def room_place(items: list, tag: str) -> int:
    """Where a room without a line `tag` gets it: MMapper's order (docs/current/map-seed.md)."""
    after = {"name": ("id",), "area": ("id", "name", "fingerprint")}.get(tag)
    if after:
        return max((at + 1 for at, (have, _) in enumerate(items) if have in after), default=0)
    before = ("coord", "mobflag", "loadflag", "exit", "description", "contents", "note") if tag == "terrain" else ("contents", "note")
    return next((at for at, (have, _) in enumerate(items) if have in before), len(items))


def apply_rooms(results: list[dict], root: Path, write: bool) -> tuple[list[str], list[dict]]:
    """(lines saying what changes, the results the seed can hold)."""
    folder = root / STORES["rooms"][0]
    seed = map_seed.read(folder)
    by_key, lines, held = {room.key: room for room in seed.rooms}, [], []
    for result in results:
        room = by_key.get(result["key"])
        if room is None:
            lines.append(f"rooms {result['key']}: NOT WRITTEN, the map has no such room; draw it on the map first")
            continue
        held.append(result)
        current = {tag: room.first(tag) for tag in ROOM_FIELDS if room.first(tag) is not None}
        changed = {tag: text for tag, text in room_text(current, result["entry"]).items() if current.get(tag) != text}
        if not changed:
            continue
        room.items = [(tag, changed.pop(tag)) if tag in changed else (tag, value) for tag, value in room.items]
        for tag, text in changed.items():
            room.items.insert(room_place(room.items, tag), (tag, text))
        lines.append(f"rooms {result['key']}: changed " + ", ".join(tag for tag in ROOM_FIELDS if room.first(tag) != current.get(tag)))
    if write and lines:
        map_seed.write(folder, seed)
    return lines, held


def load_section(root: Path, store: str) -> dict:
    if store == "rooms":
        return room_table(map_seed.read(root / STORES[store][0]))
    name, section = STORES[store]
    return json.loads((root / name).read_text())[section]


def build_rows(records: list[dict], root: Path, store: str | None = None) -> tuple[list[dict], list[str], list[str]]:
    """(review rows, ids already in main, ids of older records an newer one of the same install replaces)."""
    latest, older = newest(records)
    sections: dict[str, dict] = {}
    rows, same = [], []
    for record in latest:
        payload = record["payload"]
        if store and payload["store"] != store:
            continue
        section = sections.setdefault(payload["store"], load_section(root, payload["store"]))
        current = section.get(payload["key"], MISSING)
        entry = room_text(current, payload["entry"]) if payload["store"] == "rooms" else payload["entry"]
        diff = field_diff(None if current is MISSING else current, entry)
        if current is not MISSING and (deep_merge(current, entry) == current or only_volatile(diff)):
            same.append(record["id"])
            continue
        rows.append({"id": record["id"], "store": payload["store"], "key": payload["key"], "entry": entry,
                     "state": "new key" if current is MISSING else "changed",
                     "diff": diff,
                     "install": record.get("install_id", "")[:8], "client_version": record.get("client_version", ""),
                     "created_at": record.get("created_at", ""), "conflicts": []})
    for row in rows:
        mine = {d["field"]: d["new"] for d in row["diff"]}
        for other in rows:
            if other is row or (other["store"], other["key"]) != (row["store"], row["key"]):
                continue
            for field, value in ((d["field"], d["new"]) for d in other["diff"]):
                if field in mine and mine[field] != value:
                    row["conflicts"].append({"field": field, "install": other["install"], "value": value})
        if row["conflicts"]:
            row["state"] = "conflict"
    rows.sort(key=lambda r: (r["store"], r["key"], r["install"]))
    return rows, same, [r["id"] for r in older if not store or r["payload"]["store"] == store]


# --- review page -------------------------------------------------------------------------------------------------

def render_page(rows: list[dict], token: str) -> str:
    return accept.render_page(rows, token, TEMPLATE)


def handle_post(body: bytes, rows: list[dict], token: str, storage: Path, same: list[str], older: list[str],
                now: datetime.datetime | None = None) -> tuple[int, str, Path | None]:
    """The Submit handler without a socket: writes <storage>/finds-updates/YYYY-MM-DD-HHMM.json."""
    now = now or datetime.datetime.now()
    try:
        data = json.loads(body.decode("utf-8"))
        if not isinstance(data, dict) or data.get("token") != token:
            raise accept.Refused("this page is not from the running finds.py (reload it)")
        known = {row["id"]: row for row in rows}
        given = {}
        for item in data.get("results") or []:
            ident, verdict = item.get("id"), item.get("verdict")
            if ident not in known:
                raise accept.Refused(f"unknown update {ident!r}")
            if verdict not in ("take", "drop"):
                raise accept.Refused(f"{ident}: the verdict must be take or drop")
            given[ident] = {"verdict": verdict, "comment": str(item.get("comment") or "").strip()}
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        return 400, f"<p>Refused: not JSON: {error}</p>", None
    except accept.Refused as error:
        return 400, f"<p>Refused: {error}</p>", None
    results = [{"id": row["id"], "store": row["store"], "key": row["key"], "entry": row["entry"], "install": row["install"],
                **given.get(row["id"], {"verdict": "skip", "comment": ""})} for row in rows]
    folder = storage / "finds-updates"
    folder.mkdir(parents=True, exist_ok=True)
    path, n = folder / f"{now:%Y-%m-%d-%H%M}.json", 1
    while path.exists():
        n += 1
        path = folder / f"{now:%Y-%m-%d-%H%M}-{n}.json"
    path.write_text(json.dumps({"schema": 1, "by": "user", "created_at": now.isoformat(timespec="seconds"),
                                "results": results, "already_in_main": same, "superseded": older},
                               indent=2, ensure_ascii=False) + "\n")
    taken = sum(r["verdict"] == "take" for r in results)
    return 200, (f"<!doctype html><meta charset=\"utf-8\"><title>Indemma Updates sent</title><body style=\"font:16px system-ui\">"
                 f"<h1>Sent</h1><p>{taken} taken, {sum(r['verdict'] == 'drop' for r in results)} dropped.</p>"
                 f"<p><code>{path}</code></p><p>The server has stopped.</p>"), path


def serve(rows: list[dict], same: list[str], older: list[str], port: int, storage: Path) -> Path | None:
    import secrets  # noqa: PLC0415
    token = secrets.token_hex(16)
    return accept.serve_html(render_page(rows, token).encode("utf-8"),
                             lambda body: handle_post(body, rows, token, storage, same, older), port,
                             f"Updates page for {len(rows)} updates")


# --- apply -------------------------------------------------------------------------------------------------------

def dump(data) -> str:
    """The files' layout: one space indent, keys in the order held, UTF-8, a final newline."""
    return json.dumps(data, indent=1, ensure_ascii=False) + "\n"


def insert_sorted(section: dict, key: str, value) -> dict:
    """`section` with `key` added; the section is kept sorted when it was."""
    if key in section:
        return {**section, key: value}
    keys = list(section)
    if keys == sorted(keys):
        merged = {**section, key: value}
        return {k: merged[k] for k in sorted(merged)}
    return {**section, key: value}


def apply_decisions(decisions: dict, root: Path, write: bool) -> tuple[list[str], list[dict]]:
    """(lines saying what changes, the taken results). With write, the files are rewritten (only if something changed)."""
    taken = [r for r in decisions.get("results", []) if r.get("verdict") == "take"]
    taken.sort(key=lambda r: r["id"])
    rooms = [r for r in taken if r["store"] == "rooms"]
    lines, held = apply_rooms(rooms, root, write) if rooms else ([], [])
    taken = [r for r in taken if r["store"] != "rooms"]
    files = {}
    for result in taken:
        store, key = result["store"], result["key"]
        if store not in STORES or not isinstance(result.get("entry"), dict) or not key:
            raise SystemExit(f"{result.get('id')}: not an update of a known store")
        name, section = STORES[store]
        if name not in files:
            files[name] = json.loads((root / name).read_text())
        table = files[name][section]
        current = table.get(key, MISSING)
        merged = deep_merge({} if current is MISSING else current, result["entry"])
        if current is not MISSING and merged == current:
            continue
        files[name][section] = insert_sorted(table, key, merged)
        shown = field_diff(None if current is MISSING else current, result["entry"])
        lines.append(f"{store} {key}: " + ("new key" if current is MISSING else "changed ") +
                     ", ".join(f"{d['field']}" for d in shown))
    if write:
        for name, data in files.items():
            path = root / name
            if dump(data) != path.read_text():
                path.write_text(dump(data))
    return lines, taken + held


def on_fresh_branch(root: Path) -> str:
    """"" when HEAD is a branch (not main) containing the latest origin/main and having commits of its own; else why not."""
    def git(*args: str) -> subprocess.CompletedProcess:
        return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True)
    branch = git("branch", "--show-current").stdout.strip()
    if not branch or branch == "main":
        return "not on a branch: switch to a fresh branch off origin/main"
    if git("fetch", "origin", "main").returncode:
        return "git fetch origin main failed"
    if git("merge-base", "--is-ancestor", "origin/main", "HEAD").returncode:
        return "this branch is not on the latest origin/main: rebase it or start a fresh branch"
    return ""


def mark(out: Path, decisions: dict, taken_ids: set[str], stored: list[dict]) -> list[str]:
    """Log taken / dropped lines for every decided record; the ids to delete on the Worker."""
    by_id = {r["id"]: r for r in stored}
    done = []
    for verdict, ids, reason in (("taken", taken_ids, None),
            ("dropped", {r["id"] for r in decisions.get("results", []) if r.get("verdict") == "drop"}, None),
            ("dropped", set(decisions.get("already_in_main", [])), "already in main"),
            ("dropped", set(decisions.get("superseded", [])), "superseded by a newer update of the same install")):
        records = [by_id[i] for i in sorted(ids) if i in by_id]
        facts = {}
        for record in records:
            comment = next((r.get("comment") for r in decisions.get("results", []) if r["id"] == record["id"]), "")
            why = reason or comment
            facts[record["id"]] = {"reason": why} if why else {}
        finds.log(out, records, verdict, **facts)
        done.extend(record["id"] for record in records)
    return done
