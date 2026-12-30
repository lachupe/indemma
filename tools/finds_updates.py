#!/usr/bin/env python3
"""Play updates (FEAT.417): review them against the repo's data and apply the taken ones. Used through tools/finds.py
(`updates`, `apply-updates`); the contract is in docs/tasks/backlog/features/FEAT.417.md.

An `update` record carries payload {store: items|exits|mobs|rooms, key, entry}: the entry (or the parts the client owns) of one
key in the section of the file that owns the store. `pull` stores them in keep/finds/remote/records/<date>.jsonl like every
find; here they are read back, never from the Worker. Newest per (store, key, install) counts; a record with a later
`taken` or `dropped` line in the log is decided.

A mobs entry carries sources.examined (description, equipment lines, the command and the words), model and, of
sources.seen, only `keeper`: what a client saw of a creature stays on its machine. Older clients send more, so
shared_mob() drops the rest of sources.seen, and examined_record() splits an examine reply kept whole (split_reply(), the
twin of src/runtime/session/creature_words.gd) and drops a reply with no condition line or about another creature. A
record that carries `equipment` is split already. Equipment is kept without the wear word of each piece; what main has of
it is never replaced, and a description that differs from main's only in line breaks or spacing is main's.

Apply = merge of `entry` into the file's entry at `key` (merge_entry: dictionaries merged, leaves replaced, lists joined
with main's first; a new key is added in sorted place). A client sends back what it was
shipped with laid under what it learned, so: sources.seen and sources.examined stay one record each; a model counts only
when dated after main's; rooms the map lacks and the names in <storage>/finds-updates/players.txt (one a line) stay
out. After the merge tools/mob_sides.py is run; a creature main has whose race or side would
change is shown and held, not written (a line for it in data/mobs/sides_hand.json settles it). The files keep their
layout: one space indent, keys in file order (mobs.json as tools/mob_sides.py writes it), UTF-8, a final newline.

The store `rooms` (FEAT.867) is the map seed, data/map: an entry holds the name, description, area or terrain MUME gives
now, and is written into the seed's room of that key. A room the seed lacks is only shown (its exits name the neighbours);
it has no place on the map, so it is never written here.
"""
from __future__ import annotations

import copy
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
import mob_sides  # noqa: E402

from bake.shared import map_seed  # noqa: E402

TEMPLATE = ROOT / "tools/finds/updates.html"
STORES = {"items": ("data/items/items.json", "items"), "exits": ("data/world/exits.json", "exits"),
          "mobs": ("data/mobs/mobs.json", "mobs"), "rooms": ("data/map", "")}
ROOM_FIELDS = ("name", "description", "area", "terrain")
DECIDED = ("taken", "dropped")
MISSING = object()
ONE_RECORD = ("sources.seen", "sources.examined")
USING = " is using:"
CONDITION = re.compile(r"(?![a-z])(.+?)(?: seems [^.]+? and)? (?:is in (?:a |an )?(?:excellent|awful|very bad) (?:condition|shape)"
                       r"|looks pretty hurt|has (?:a few|quite a few|several|some|many|small|big)(?: \w+)* (?:scratches|bruises|wounds)"
                       r"(?: and \w+)*|is bleeding awfully(?: \w+)*)\.")
WEAR = ("brand new", "new", "flawless", "pristine", "perfect", "well-maintained", "well maintained", "sound", "kept",
        "excellent", "very good", "good", "fine", "satisfactory", "fair", "used", "average", "old", "ancient", "makeshift",
        "worn out", "worn", "neglected", "marred", "dirty", "deteriorating", "dented", "ragged", "tattered", "battered",
        "rusted", "cracked", "broken", "falling apart", "ruined", "rotten", "derelict")
UNWORN = re.compile(rf"[ \t]*\((?:{'|'.join(WEAR)})\)$")
LABEL = re.compile(r" *\([^()]*\)$")
SENTENCE_END = (".", "!", "?", '"', "'", ")")
SOMEBODY = re.compile(r"(?i)\(linkless\)|\bcorpse of\b")
NO_THING = re.compile(r"(?m)^.+ (is in (an excellent|awful) condition|is in very bad shape|looks pretty hurt|has (a few|several|some)( \w+)* (scratches|bruises|wounds))\.|\bis using:|^OB: +-?\d+%|^(- )?\d+#: |messages? \(out of")
INSIDE = re.compile(r"(?m)^(In|On) .*\((here|carried|used|worn)\) ?:")
FILLED = re.compile(r"(?m)^It(?:'s| is)(?: [\w ]+)? full of [^.\n]*liquid\.[ \t]*$\n?")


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
    kept = reply[:inside.start()].strip() if inside else reply
    return FILLED.sub("", kept).strip() if FILLED.search(kept) else kept


def split_reply(reply: str) -> dict:
    """An examine reply of a creature: {description, condition, owner, wearer, equipment}."""
    lines, equipment, wearer = [], [], ""
    for line in reply.split("\n"):
        said = line.strip()
        if wearer:
            if said.startswith("<"):
                equipment.append(said)
        elif said.endswith(USING):
            wearer = said.removesuffix(USING)
        else:
            lines.append(said)
    while lines and not lines[-1]:
        lines.pop()
    owner = condition = ""
    tails = lines[-1:]
    if len(lines) > 1 and not lines[-2].endswith(SENTENCE_END):
        tails.append(" ".join(lines[-2:]))
    for taken, said in enumerate(tails, 1):
        if wearer and said.startswith(wearer + " "):
            owner, condition = wearer, said
            del lines[-taken:]
            break
    if not condition:
        for taken, said in enumerate(tails, 1):
            found = CONDITION.fullmatch(said)
            if found:
                owner, condition = found.group(1), said
                del lines[-taken:]
                break
    return {"description": "\n".join(lines).strip(), "condition": condition, "owner": owner, "wearer": wearer,
            "equipment": equipment}


def names_owner(owner: str, names: set[str]) -> bool:
    """Whether the creature filed under `names` can be the one the condition line calls `owner`
    (CreatureWords.names_owner with no other creature of that name standing: a record names no room)."""
    if not owner:
        return False
    return any(n == owner or n.startswith((owner + " ", owner + ",")) or owner.startswith(n + " the ")
               or n.endswith(" " + owner) or owner.endswith(" " + n) for n in names)


def unworn(equipment: list) -> list:
    return [UNWORN.sub("", line) if isinstance(line, str) else line for line in equipment]


def squeezed(text) -> str:
    return " ".join(str(text).split())


def names_of(key: str, *entries) -> set[str]:
    """The keys a creature answers to: its own, and every name the entries give it."""
    names = {filed(key)}
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        seen = (entry.get("sources") or {}).get("seen") or []
        for part in (entry, *seen):
            if isinstance(part, dict):
                names.update(filed(str(name)) for name in part.get("names") or [])
    return names


def examined_record(names: set[str], record) -> dict | None:
    """`record` of sources.examined with its description alone and its equipment apart; None when the reply is not a
    description of this creature. One with `equipment` is split already."""
    if not isinstance(record, dict) or not isinstance(record.get("description"), str):
        return None
    if "equipment" in record and USING + "\n" not in record["description"]:
        return {**record, "equipment": unworn(record["equipment"])}
    parts = split_reply(record["description"])
    if not parts["description"] or not names_owner(filed(LABEL.sub("", parts["owner"])), names):
        return None
    return {**record, "description": parts["description"], "equipment": unworn(parts["equipment"])}


def shared_mob(key: str, current, entry: dict) -> dict:
    """A mobs entry as it may be written: of what was seen only the keeper, of what was examined only a description."""
    sources = entry.get("sources")
    if not isinstance(sources, dict):
        return entry
    kept = dict(sources)
    seen = [{"keeper": r["keeper"]} for r in kept.pop("seen", []) if isinstance(r, dict) and "keeper" in r]
    names = names_of(key, current, entry)
    examined = []
    for record in kept.pop("examined", []):
        made = examined_record(names, record)
        if made:
            examined.append({k: v for k, v in made.items() if k != "looked_at"})
    if seen:
        kept["seen"] = seen
    if examined:
        kept["examined"] = examined
    out = {k: v for k, v in entry.items() if k != "sources"}
    return {**out, "sources": kept} if kept else out


def clean_examined(data: dict) -> list[str]:
    """The examined records of a mobs file held to the same rule, in place; the keys changed."""
    changed = []
    for key, mob in data["mobs"].items():
        sources = mob.get("sources", {})
        records = sources.get("examined")
        if not records:
            continue
        names = names_of(key, mob)
        made = [r for r in (examined_record(names, record) for record in records) if r]
        if made == records:
            continue
        changed.append(key)
        if made:
            sources["examined"] = made
        else:
            del sources["examined"]
            if not sources:
                del mob["sources"]
    return changed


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
    """Whether every changed field of a diff is a day stamp (VOLATILE) or the command a creature was examined with."""
    return all(row["field"].rsplit(".", 1)[-1] in VOLATILE or row["field"] == "sources.examined.with" for row in rows)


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


class Known:
    """What a merge is held against: the map's rooms (None: no map) and the players' names."""

    def __init__(self, root: Path, players=()):
        seed = root / STORES["rooms"][0]
        self.rooms = {room.key for room in map_seed.read(seed).rooms} if map_seed.is_seed(seed) else None
        words = "|".join(re.escape(name) for name in players if name)
        self.players = re.compile(rf"(?i)\b({words})\b") if words else None

    def names_a_player(self, text) -> bool:
        return bool(self.players and isinstance(text, str) and self.players.search(text))

    def on_map(self, room) -> bool:
        return self.rooms is None or room in self.rooms


def filed(name: str) -> str:
    """The key the client files a name under (MobDatabase.key_of)."""
    return re.sub(r"^(a|an|the|some) ", "", name.lower().replace("*", "").strip().rstrip(".!").strip())


def player_names(storage: Path) -> list[str]:
    path = storage / "finds-updates" / "players.txt"
    return [line.strip() for line in path.read_text().splitlines() if line.strip()] if path.exists() else []


def allowed(known: Known, store: str, field: str, value) -> bool:
    """Whether a list item the update adds under `field` may stay."""
    if field == "rooms":
        return known.on_map(value)
    if store != "mobs":
        return True
    return not known.names_a_player(value)


def join(known: Known, store: str, key: str, base, value, path: str):
    """`value` laid over `base` at `path`; MISSING when nothing of it may be written."""
    field = path.rsplit(".", 1)[-1]
    if path in ONE_RECORD and isinstance(value, list) and all(isinstance(record, dict) for record in value):
        have = base if isinstance(base, list) else []
        head = have[0] if have else {}
        for record in value:
            record = {k: v for k, v in record.items() if k != "looked_at"}
            if path == "sources.examined" and known.names_a_player(record.get("description")):
                continue
            if path == "sources.examined":
                if "description" in head and squeezed(head["description"]) == squeezed(record.get("description")):
                    record.pop("description", None)
                if head.get("equipment"):
                    record.pop("equipment", None)
            merged = join(known, store, key, head, record, path)
            head = head if merged is MISSING else merged
        return [head, *have[1:]] if head else MISSING
    if isinstance(value, dict):
        merged = dict(base) if isinstance(base, dict) else {}
        for name, new in value.items():
            if new is None:
                merged.pop(name, None)
                continue
            if store == "mobs" and name == "equipment" and isinstance(new, list):
                merged[name] = [line for line in new if not known.names_a_player(line)]
                continue
            if path.endswith("keeper.roles") and name not in merged and not known.on_map(name):
                continue
            if name == "first_seen" and isinstance(merged.get(name), str) and str(new) > merged[name]:
                continue
            if store == "mobs" and not path and name == "model" and isinstance(new, dict):
                old = merged.get(name)
                if not isinstance(old, dict) or str(new.get("at", "")) > str(old.get("at", "")):
                    merged[name] = new
                continue
            result = join(known, store, key, merged.get(name, MISSING), new, f"{path}.{name}" if path else name)
            if result is not MISSING:
                merged[name] = result
        return MISSING if value and not merged and not isinstance(base, dict) else merged
    if isinstance(value, list):
        joined = list(base) if isinstance(base, list) else []
        for item in value:
            if item not in joined and allowed(known, store, field, item):
                joined.append(item)
        return MISSING if value and not joined and not isinstance(base, list) else joined
    return value


def merge_entry(known: Known, store: str, key: str, current, entry: dict):
    """The entry main would hold after taking `entry`; `current` is main's (MISSING: a new key)."""
    if store == "mobs":
        entry = shared_mob(key, current, entry)
    merged = join(known, store, key, {} if current is MISSING else current, entry, "")
    return {} if merged is MISSING else merged


def one_record(value) -> bool:
    return isinstance(value, list) and len(value) == 1 and isinstance(value[0], dict)


def changes(current, merged: dict, prefix: str = "") -> list[dict]:
    """The fields in which `merged` differs from `current`, as field_diff() gives them."""
    have = current if isinstance(current, dict) else {}
    rows = []
    for key in [*merged, *(k for k in have if k not in merged)]:
        path = f"{prefix}.{key}" if prefix else str(key)
        old, new = have.get(key, MISSING), merged.get(key, MISSING)
        if new is MISSING:
            rows.append({"field": path, "old": old, "new": None, "added": False, "removed": True})
            continue
        if old == new:
            continue
        if path in ONE_RECORD and one_record(new) and (old is MISSING or one_record(old)):
            rows.extend(changes(None if old is MISSING else old[0], new[0], path))
        elif isinstance(new, dict) and new:
            rows.extend(changes(None if old is MISSING else old, new, path))
        else:
            rows.append({"field": path, "old": None if old is MISSING else old, "new": new, "added": old is MISSING,
                         "removed": False})
    return rows


def joinable(field: str, value) -> bool:
    """A list two updates can both add to, or a day stamp: never a conflict."""
    name = field.rsplit(".", 1)[-1]
    return name in VOLATILE or (isinstance(value, list) and not field.startswith("model.")
                                and not any(isinstance(item, (dict, list)) for item in value))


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


def build_rows(records: list[dict], root: Path, store: str | None = None, players=()) -> tuple[list[dict], list[str], list[str]]:
    """(review rows, ids already in main, ids of older records an newer one of the same install replaces)."""
    latest, older = newest(records)
    known = Known(root, players)
    sections: dict[str, dict] = {}
    rows, same = [], []
    for record in latest:
        payload = record["payload"]
        if store and payload["store"] != store:
            continue
        section = sections.setdefault(payload["store"], load_section(root, payload["store"]))
        current = section.get(payload["key"], MISSING)
        entry = room_text(current, payload["entry"]) if payload["store"] == "rooms" else payload["entry"]
        if payload["store"] == "rooms":
            merged = None if current is MISSING else deep_merge(current, entry)
            diff = field_diff(None if current is MISSING else current, entry)
        else:
            merged = merge_entry(known, payload["store"], payload["key"], current, entry)
            diff = changes(None if current is MISSING else current, merged)
        if (current is MISSING and merged == {}) or (current is not MISSING and (merged == current or only_volatile(diff))):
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
                if field in mine and mine[field] != value and not joinable(field, value) \
                        and not (field == "sources.examined.description" and squeezed(mine[field]) == squeezed(value)):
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


def sides_of(data: dict, hand: dict) -> dict:
    """{key: (race, side)} as tools/mob_sides.py gives them for `data`, which is left as it is."""
    sided = copy.deepcopy(data)
    mob_sides.apply(sided, hand)
    return {key: (mob.get("race"), mob.get("side")) for key, mob in sided["mobs"].items()}


def hold_changed_sides(data: dict, before: dict, hand: dict) -> dict[str, str]:
    """Puts back every creature of `before` whose race or side the merge would change; {key: what would}."""
    old, new = sides_of(before, hand), sides_of(data, hand)
    held = {}
    for key in before["mobs"]:
        if key in new and new[key] != old[key]:
            held[key] = ", ".join(f"{name} {was or 'none'} -> {now or 'none'}"
                                  for name, was, now in zip(("race", "side"), old[key], new[key], strict=True) if was != now)
            data["mobs"][key] = before["mobs"][key]
    return held


def apply_decisions(decisions: dict, root: Path, write: bool, players=()) -> tuple[list[str], list[dict]]:
    """(lines saying what changes, the taken results). With write, the files are rewritten (only if something changed)."""
    taken = [r for r in decisions.get("results", []) if r.get("verdict") == "take"]
    taken.sort(key=lambda r: r["id"])
    rooms = [r for r in taken if r["store"] == "rooms"]
    lines, held = apply_rooms(rooms, root, write) if rooms else ([], [])
    taken = [r for r in taken if r["store"] != "rooms"]
    for result in taken:
        if result["store"] not in STORES or not isinstance(result.get("entry"), dict) or not result["key"]:
            raise SystemExit(f"{result.get('id')}: not an update of a known store")
    known = Known(root, players) if taken else None
    files, before, entries, kept = {}, {}, {}, []
    for result in taken:
        store, key = result["store"], result["key"]
        name, section = STORES[store]
        if name not in files:
            files[name] = json.loads((root / name).read_text())
            before[name] = copy.deepcopy(files[name])
        table = files[name][section]
        current = table.get(key, MISSING)
        if store == "exits" and current is MISSING and not known.on_map(key):
            lines.append(f"exits {key}: NOT WRITTEN, the map has no such room; draw it on the map first")
            continue
        kept.append(result)
        merged = merge_entry(known, store, key, current, result["entry"])
        if (current is MISSING and not merged) or merged == current:
            continue
        files[name][section] = insert_sorted(table, key, merged)
        entries.setdefault((store, key), []).extend(changes(None if current is MISSING else current, merged))
    mobs, hand = STORES["mobs"][0], root / "data/mobs/sides_hand.json"
    if mobs in files and hand.exists():
        rules = mob_sides.load_hand(str(hand))
        for key, what in hold_changed_sides(files[mobs], before[mobs], rules).items():
            lines.append(f"mobs {key}: HELD for review, not written: {what} (tools/mob_sides.py)")
            entries.pop(("mobs", key), None)
            kept = [r for r in kept if (r["store"], r["key"]) != ("mobs", key)]
        if files[mobs] != before[mobs]:
            mob_sides.apply(files[mobs], rules)
    for (store, key), rows in entries.items():
        name, section = STORES[store]
        lines.append(f"{store} {key}: " + ("new key" if key not in before[name][section] else
                                           "changed " + ", ".join(dict.fromkeys(row["field"] for row in rows))))
    if write:
        for name, data in files.items():
            path = root / name
            text = mob_sides.dump(data) if name == mobs and hand.exists() else dump(data)
            if data != before[name] and text != path.read_text():
                path.write_text(text)
    return lines, kept + held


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
