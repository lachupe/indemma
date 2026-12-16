"""The found tool's review and decision writer in Python: the open entries of the last run's diff (.found/found.diff.json), the numbered lines
a person reads, and accepting or turning down entries into found.json.

    python3 -m bake.layout_py.found_review review [--type=T] [--rule=S-8] [--flag=F] [--json]
    python3 -m bake.layout_py.found_review accept N... | --all | --unflagged [--type=T] [--rule=X] [--flag=F]
    python3 -m bake.layout_py.found_review reject N... [--type=T] [--rule=X] [--flag=F] [--why=TEXT]
    python3 -m bake.layout_py.found_review keep | put-back --token=T | drop --token=T
    (each with [--found=FILE] [--spaces=FILE] [--dir=DIR])

`run` and `bake-input` (tools/found.gd) write the diff and found.json's header and `bake` section; every decision, the refresh's, the
landing's and a person's, is written here. Exit 0 done, 1 refused, 2 a usage error. accept and reject write the hand's spaces layer (a
rejected new space), the diff's `done` marks, the run record's md5 first and found.json last (commit_bundle()). keep, put-back and drop
are the refresh's transaction (tools/found_refresh.sh): the found state as it was before, put back on any failure; keep prints a token
that put-back and drop must be given, so neither acts on copies another refresh kept."""
from __future__ import annotations

import argparse
import copy
import datetime
import hashlib
import json
import os
import shutil
import sys
import uuid

from bake.inputs import overlay_layer
from bake.layout_py import found_fresh, layout_found, overlay_check, overlay_load, overlay_schema, space_ids
from bake.layout_py.godot_values import parse_json, stringify, whole_numbers
from bake.shared import found_layer
from bake.shared.common import PROJECT

DONE, REFUSED, USAGE = 0, 1, 2
TOOL = 1
SPACES_PATH = os.path.join(PROJECT, "data", "overlays", "layout_hand.json")
SPACE_TYPES = {"rooms": "rooms", "front": "front", "name": "name", "kind": "kind", "parent": "parent"}
SAID = "said"
FACTS = {name: shape for name, (shape, _optional, _in_view) in found_layer.FACT_SPEC.items()}
TYPES = ("added", "gone", "rooms", "front", "name", "kind", "parent", "said", "moved", "unmoved", "found") + tuple(found_layer.FACT_SPEC)
FOUND_SPACE_FIELDS = {
    "rule": "text", "rule_id": "text", "rules": "texts", "kind": "text", "dark": "bool", "flags": "texts",
    "parent": "text", "name_by": "text", "way": "text", "open": "bool", "notes": "list", "depth": "number",
    "skies": "object", "scores": "object", "placed": "object", "own": "keys", "number": "number", "front": "text", "into": "key",
}
FOUND_ROOM_FIELDS = ("position", "found")


class Refused(RuntimeError):
    pass


def read_diff(path):
    """FoundReview.read_diff() with found_tool.gd read_entries(): the last run's entries, whole numbers as ints."""
    if not os.path.isfile(path):
        raise Refused("No diff at %s: run `found run` first." % path)
    with open(path, encoding="utf-8") as handle:
        try:
            parsed = parse_json(handle.read())
        except ValueError:
            parsed = None
    if not isinstance(parsed, list):
        raise Refused("Invalid found diff: " + path)
    entries = []
    for item in parsed:
        if isinstance(item, dict):
            change = whole_numbers(item)
            change["n"] = int(change.get("n", 0))
            entries.append(change)
    return entries


def open_entries(entries, options):
    """The entries not yet accepted or rejected that every filter given keeps."""
    return [change for change in entries if "done" not in change
            and ("type" not in options or str(change["type"]) == options["type"])
            and ("rule" not in options or str(change.get("rule_id", "")) == options["rule"])
            and ("flag" not in options or options["flag"] in change.get("flags", []))]


def counts_text(entries):
    counts = {}
    for change in entries:
        counts[change["type"]] = counts.get(change["type"], 0) + 1
    return found_fresh.counts_text(counts)


def review_lines(entries):
    """FoundReview.review_lines(): one line an entry, each type under its heading."""
    lines = []
    kind = ""
    for change in entries:
        if change["type"] != kind:
            kind = change["type"]
            lines.append("%s:" % kind)
        if change["type"] == "rooms":
            what = "%s -> %s rooms (+%d -%d)" % (change["before"], change["after"], len(change["added"]), len(change["removed"]))
        elif change["type"] == "added":
            what = "%s rooms" % change["after"]
        elif change["type"] == "gone":
            what = "%s rooms" % change["before"]
        else:
            what = "%s -> %s" % (overlay_load.inline(change["before"]), overlay_load.inline(change["after"]))
        flags = " [%s]" % ", ".join(change["flags"]) if change["flags"] else ""
        hand = "; hand: %s" % "; ".join(change["hand"]) if change["hand"] else ""
        lines.append("%4d  %s %s%s  %s%s" % (change["n"], change["id"], what, flags, change["evidence"], hand))
    return lines


def pick(entries, numbers, unflagged=False):
    return [change for change in entries if int(change["n"]) in numbers or (unflagged and not change["flags"])]


def said_of(space):
    return {field: value for field, value in space.items() if field not in SPACE_TYPES.values()}


def accept(found, entries):
    """Each entry's `value` into `found`, a rejection held for that id and type dropped."""
    spaces = found.setdefault("spaces", {})
    rooms = found.setdefault("rooms", {})
    for change in entries:
        id = change["id"]
        value = change["value"]
        kind = str(change["type"])
        if kind == "added":
            spaces[id] = copy.deepcopy(value)
        elif kind == "gone":
            spaces.pop(id, None)
            retired = found.setdefault("retired", [])
            if id not in retired:
                retired.append(id)
                retired.sort()
        elif kind == "moved":
            rooms.setdefault(id, {})["position"] = copy.deepcopy(value)
        elif kind == "unmoved":
            if isinstance(rooms.get(id), dict):
                rooms[id].pop("position", None)
                if not rooms[id]:
                    rooms.pop(id)
        elif kind == "found":
            if value is not None:
                rooms.setdefault(id, {})["found"] = copy.deepcopy(value)
            elif isinstance(rooms.get(id), dict):
                rooms[id].pop("found", None)
                if not rooms[id]:
                    rooms.pop(id)
        elif kind in FACTS:
            facts = found.setdefault("facts", {})
            if FACTS[kind] == "keyed":
                bucket = facts.setdefault(kind, {})
                if value is None:
                    bucket.pop(id, None)
                else:
                    bucket[id] = copy.deepcopy(value)
            else:
                bucket = facts.setdefault(kind, [])
                if value is None or value is False:
                    bucket[:] = [item for item in bucket if item != id]
                elif id not in bucket:
                    bucket.append(id)
                    bucket.sort()
        elif kind == SAID:
            if not isinstance(spaces.get(id), dict):
                continue
            space = spaces[id]
            for field in said_of(space):
                space.pop(field)
            for field, given in value.items():
                space[field] = copy.deepcopy(given)
        else:
            if not isinstance(spaces.get(id), dict):
                continue
            field = SPACE_TYPES[kind]
            if value is None:
                spaces[id].pop(field, None)
            else:
                spaces[id][field] = copy.deepcopy(value)
        held = found.get("held", {})
        if isinstance(held.get(id), dict):
            held[id].pop(change["type"], None)
            if not held[id]:
                held.pop(id)


def ensure_facts(found, nexts):
    next_facts = nexts.get("facts") or {}
    if not next_facts:
        return False
    facts = found.setdefault("facts", {})
    added = False
    for name in next_facts:
        if name in FACTS and name not in facts:
            facts[name] = {} if FACTS[name] == "keyed" else []
            added = True
    return added


def reject(found, spaces_layer, entries, why, on):
    """An added space turned down in the hand's spaces layer, any other entry held in `found` by id and type."""
    for change in entries:
        id = change["id"]
        if change["type"] == "added":
            spaces_layer.setdefault("spaces", {})[id] = {"state": space_ids.REJECTED, "origin": "hand", "evidence": why}
            continue
        found.setdefault("held", {}).setdefault(id, {})[change["type"]] = {"proposed": str(change["hash"]), "why": why, "on": on}


def moves_census(found):
    counted = {}
    for entry in (found.get("rooms") or {}).values():
        entry = entry if isinstance(entry, dict) else {}
        if isinstance(entry.get("position"), dict):
            rule = str(entry["position"].get("rule", ""))
            counted[rule] = counted.get(rule, 0) + 1
        if isinstance(entry.get("found"), dict) and "banks" in entry["found"]:
            counted["banks"] = counted.get("banks", 0) + 1
    return counted


def recount(found):
    """found_tool.gd recount(): the header's census of spaces, skies, rules and moves as the file holds them."""
    top = found.setdefault("found", {})
    counted = copy.deepcopy(top.get("census") or {})
    counted["spaces"] = len(found.get("spaces") or {})
    counted["skies"] = len((found.get("facts") or {}).get("sky") or {})
    counted.pop("ids", None)
    counted.pop("rules", None)
    by_rule = {}
    for entry in (found.get("spaces") or {}).values():
        rule = str(entry.get("rule", ""))
        by_rule[rule] = by_rule.get(rule, 0) + 1
    counted["rules"] = by_rule
    counted["moves"] = moves_census(found)
    top["census"] = counted


def found_space_error(patch):
    """OverlaySchema.found_space_error()."""
    for key, value in patch.items():
        kind = FOUND_SPACE_FIELDS.get(key, overlay_check.SPACE_FIELDS.get(key, ""))
        if not kind:
            return "Unknown field '%s'" % key
        if kind == "texts":
            valid = isinstance(value, list) and all(isinstance(item, str) for item in value)
        elif kind == "bool":
            valid = isinstance(value, bool)
        elif kind == "list":
            valid = isinstance(value, list)
        elif kind == "object":
            valid = isinstance(value, dict)
        elif kind == "number":
            valid = overlay_check.finite_number(value)
        else:
            valid = overlay_check.valid_space_value(kind, value)
        if not valid:
            return "Invalid value for '%s'" % key
    return ""


def found_room_error(patch):
    """OverlaySchema.found_room_error()."""
    for key, value in patch.items():
        if key not in FOUND_ROOM_FIELDS:
            return "Unknown field '%s'" % key
        if not isinstance(value, dict):
            return "Invalid value for '%s'" % key
    if "position" in patch:
        position = dict(patch["position"])
        if str(position.get("origin", "rule")) != "rule" or not isinstance(position.get("rule", ""), str):
            return "Invalid value for 'position'"
        position.pop("origin", None)
        position.pop("rule", None)
        if not overlay_check.valid_position(position):
            return "Invalid value for 'position'"
    return ""


def fact_error(fact, value):
    if fact not in FACTS:
        return "Unknown fact '%s'" % fact
    if FACTS[fact] == "list":
        if not isinstance(value, list) or not all(overlay_check.valid_room_key(key) for key in value):
            return "Fact '%s' must be a list of room keys" % fact
        return ""
    if not isinstance(value, dict):
        return "Fact '%s' must be an object by room" % fact
    for key, said in value.items():
        if not overlay_check.valid_room_key(key):
            return "Fact '%s' names %s, not a room key" % (fact, key)
        if fact == "sky" and said not in overlay_check.SKY_NAMES:
            return "Fact 'sky' of %s is not a sky" % key
        if fact == "masonry" and not isinstance(said, dict):
            return "Fact 'masonry' of %s must be an object" % key
    return ""


def validate(file):
    """FoundLayer.validate(): "" where `file` is a found layer the load reads, else the first fault."""
    if file.get("world") != "mume":
        return "Found layer is not for the mume world"
    if not overlay_check.finite_number(file.get("schema")) or int(file["schema"]) not in (overlay_schema.SCHEMA_V3, overlay_schema.SCHEMA):
        return "Expected overlay schema %d or %d in the found layer" % (overlay_schema.SCHEMA_V3, overlay_schema.SCHEMA)
    if not overlay_schema.is_found(file):
        return "Found layer has no header"
    form = file["found"].get("format", layout_found.FORMAT)
    if not overlay_check.finite_number(form) or int(form) > layout_found.FORMAT:
        return "Found layer format %s is newer than %d" % (form, layout_found.FORMAT)
    for section in file:
        if section not in layout_found.SECTIONS + ("world", "schema"):
            return "Unknown section '%s'" % section
    retired = file.get("retired", [])
    if not isinstance(retired, list) or not all(isinstance(id, str) for id in retired):
        return "'retired' must be a list of ids"
    for section in ("spaces", "rooms", "facts", "held", "bake"):
        if not isinstance(file.get(section, {}), dict):
            return "Found section '%s' must be an object" % section
    for id, entry in file.get("spaces", {}).items():
        if not isinstance(entry, dict):
            return "Found space %s must be an object" % id
        reason = found_space_error(entry)
        if reason:
            return "%s in spaces/%s" % (reason, id)
    for key, entry in file.get("rooms", {}).items():
        if not overlay_check.valid_room_key(key) or not isinstance(entry, dict):
            return "Found room %s must be a room key and an object" % key
        reason = found_room_error(entry)
        if reason:
            return "%s in rooms/%s" % (reason, key)
    for fact, value in file.get("facts", {}).items():
        reason = fact_error(str(fact), value)
        if reason:
            return reason
    for id, held in file.get("held", {}).items():
        if not isinstance(held, dict):
            return "Held %s must be an object" % id
        for kind, record in held.items():
            if kind not in TYPES or not isinstance(record, dict) or not isinstance(record.get("proposed"), str):
                return "Held %s/%s must be a diff type and {proposed, why, on}" % (id, kind)
    return ""


def read_found(path):
    """FoundLayer.read(): {} where there is none, the file where it checks; Refused where it does not."""
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        try:
            parsed = parse_json(handle.read())
        except ValueError:
            parsed = None
    if not isinstance(parsed, dict):
        raise Refused("Invalid found JSON: " + path)
    problem = validate(whole_numbers(parsed))
    if problem:
        raise Refused("%s (%s)" % (problem, path))
    return parsed


def empty_found():
    """FoundLayer.empty({"tool": TOOL})."""
    return {"world": "mume", "schema": overlay_schema.SCHEMA_V3, "found": {"tool": TOOL, "format": layout_found.FORMAT}, "retired": [],
            "spaces": {}, "rooms": {}, "facts": {}, "held": {}, "bake": {}}


def patch_text(text, section, entries):
    """OverlayIO.patch_text(): the layer's text with `entries` laid into `section`, every other line as it was; "" where the section is not
    there as the layer is laid out."""
    lines = text.split("\n")
    opening = "\t%s: {" % json.dumps(section)
    start = next((index for index, line in enumerate(lines) if line.startswith(opening)), -1)
    if start < 0:
        return ""
    blocks = {}
    end = start
    head = lines[start]
    if (head[:-1] if head.endswith(",") else head) == opening + "}":
        closing = "\t}" + ("," if head.endswith(",") else "")
    else:
        id = ""
        end = start + 1
        while end < len(lines) and not lines[end].startswith("\t}"):
            line = lines[end]
            if line.startswith("\t\t\""):
                cut = line.find("\": ")
                id = str(json.loads(line[2:cut + 1]))
                blocks[id] = []
            if id:
                blocks[id].append(line)
            end += 1
        if end >= len(lines):
            return ""
        closing = lines[end]
        for kept, block in blocks.items():
            block[-1] = block[-1][:-1] if block[-1].endswith(",") else block[-1]
            blocks[kept] = "\n".join(block)
    for id, entry in entries.items():
        blocks[str(id)] = overlay_layer.layout_block(section, str(id), entry)
    body = [blocks[id] for id in sorted(blocks)]
    result = lines[:start]
    if not body:
        result.append(opening + "}" + ("," if closing.endswith(",") else ""))
    else:
        result.append(opening)
        result.append(",\n".join(body))
        result.append(closing)
    result.extend(lines[end + 1:])
    return "\n".join(result)


def _unlink_quiet(path):
    try:
        os.remove(path)
    except FileNotFoundError:
        pass


def _scratch(work_dir, index, path, suffix):
    return os.path.join(work_dir, "write.%d.%s.%s" % (index, os.path.basename(path), suffix))


def commit_bundle(files, work_dir):
    """Write `files` ([(path, text)], the run record first, found.json last) with every scratch file in `work_dir`. An exception or an
    interrupt puts back what was replaced; a kill after the record's replace and before found.json's leaves a record whose md5 is
    not found.json's, which stale_reason() answers with "run again"."""
    os.makedirs(work_dir, exist_ok=True)
    staged = []
    replaced = []
    try:
        for index, (path, text) in enumerate(files):
            part = _scratch(work_dir, index, path, "part")
            kept = _scratch(work_dir, index, path, "kept")
            with open(part, "w", encoding="utf-8", newline="") as handle:
                handle.write(text)
            existed = os.path.isfile(path)
            if existed:
                shutil.copyfile(path, kept)
            staged.append((path, part, kept if existed else ""))
        for path, part, kept in staged:
            os.replace(part, path)
            replaced.append((path, kept))
    except BaseException:
        for path, kept in reversed(replaced):
            if kept:
                shutil.copyfile(kept, path)
            else:
                _unlink_quiet(path)
        raise
    finally:
        for path, part, kept in staged:
            _unlink_quiet(part)
            if kept:
                _unlink_quiet(kept)


STATE_FILES = ("found.next.json", "found.diff.json", "found.run.json")
KEPT_DIR = "kept"
TOKEN_FILE = "token"


def _state_paths(found_path, spaces_path, work_dir):
    return [found_path, spaces_path] + [os.path.join(work_dir, name) for name in STATE_FILES]


def keep(found_path, spaces_path, work_dir):
    """The found state before a refresh, in `work_dir`/kept: found.json, the hand's spaces layer and the last run's files."""
    folder = os.path.join(work_dir, KEPT_DIR)
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder)
    for index, path in enumerate(_state_paths(found_path, spaces_path, work_dir)):
        if os.path.isfile(path):
            shutil.copyfile(path, os.path.join(folder, "%d.%s" % (index, os.path.basename(path))))
    token = uuid.uuid4().hex
    with open(os.path.join(folder, TOKEN_FILE), "w", encoding="utf-8") as handle:
        handle.write(token)
    return token + "\n"


def _kept_for(work_dir, token, verb):
    folder = os.path.join(work_dir, KEPT_DIR)
    if not os.path.isdir(folder):
        raise Refused("found %s: nothing kept in %s" % (verb, folder))
    try:
        with open(os.path.join(folder, TOKEN_FILE), encoding="utf-8") as handle:
            held = handle.read().strip()
    except FileNotFoundError:
        held = ""
    if not token or token != held:
        raise Refused("found %s: the copies in %s were kept by another refresh (token %s, given %s); nothing done"
                      % (verb, folder, held or "none", token or "none"))
    return folder


def put_back(found_path, spaces_path, work_dir, token):
    """The found state as keep() held it, the kept copies dropped; the line names what changed. Where neither found.json nor the
    spaces layer was written since, the last run's files stay as they are, for review by hand."""
    folder = _kept_for(work_dir, token, "put-back")
    pairs = [(path, os.path.join(folder, "%d.%s" % (index, os.path.basename(path))))
             for index, path in enumerate(_state_paths(found_path, spaces_path, work_dir))]

    def same(path, kept):
        if os.path.isfile(kept) != os.path.isfile(path):
            return False
        return not os.path.isfile(kept) or found_fresh.file_md5(path) == found_fresh.file_md5(kept)

    changed = []
    if not all(same(path, kept) for path, kept in pairs[:2]):
        for path, kept in pairs:
            if same(path, kept):
                continue
            if os.path.isfile(kept):
                os.replace(kept, path)
            else:
                os.remove(path)
            changed.append(path)
    shutil.rmtree(folder)
    if not changed:
        return "found put-back: found.json and the spaces layer were not written; the last run's files stay for review\n"
    return "found put-back: %s put back as kept\n" % ", ".join(changed)


def drop(work_dir, token):
    shutil.rmtree(_kept_for(work_dir, token, "drop"))
    return ""


def diff_text(entries):
    """FoundReview.diff_text(): the diff as found.diff.json holds it, an entry to a line."""
    lines = ["\t" + overlay_load.inline(change) for change in entries]
    return "[\n" + ",\n".join(lines) + "\n]\n" if lines else "[]\n"


def review(found_path, work_dir, options):
    entries = read_diff(os.path.join(work_dir, "found.diff.json"))
    opened = open_entries(entries, options)
    if options.get("json"):
        return stringify(opened) + "\n"
    stale = found_fresh.stale_reason(found_path, work_dir)
    lines = review_lines(opened)
    lines.append("%d open entries (%s) of %d in %s%s" % (len(opened), counts_text(opened), len(entries), os.path.join(work_dir, "found.diff.json"),
                                                         "; " + stale if stale else ""))
    return "\n".join(lines) + "\n"


def decide(verb, numbers, options, found_path, spaces_path, work_dir, on=None):
    """`verb` ("accept" or "reject") of the open entries named; the line said."""
    filtered = any(name in options for name in ("type", "rule", "flag"))
    if not numbers and not options.get("all") and not options.get("unflagged") and not filtered:
        raise ValueError("found %s needs entry numbers, --all, --unflagged or a --type, --rule or --flag." % verb)
    stale = found_fresh.stale_reason(found_path, work_dir)
    if stale:
        raise Refused("found %s refused: %s." % (verb, stale))
    diff_path = os.path.join(work_dir, "found.diff.json")
    entries = read_diff(diff_path)
    opened = open_entries(entries, options)
    picked = opened if not numbers and not options.get("unflagged") else pick(opened, numbers, bool(options.get("unflagged")))
    for n in numbers:
        if not any(int(change["n"]) == n for change in picked):
            raise Refused("found %s: entry %d is not an open entry%s." % (verb, n, " of that filter" if filtered else ""))
    if not picked:
        if options.get("allow_empty") and not numbers:
            return "found %s: 0 open entries (nothing to %s)\n" % (verb, verb)
        raise Refused("found %s: no open entry is named." % verb)
    found = read_found(found_path)
    next_path = os.path.join(work_dir, "found.next.json")
    try:
        nexts = read_found(next_path)
    except Refused:
        nexts = {}
    if not nexts:
        raise Refused("The last run's file does not read: %s" % next_path)
    if not found:
        found = empty_found()
    done = {int(change["n"]) for change in picked}
    left = sum(1 for change in entries if "done" not in change and int(change["n"]) not in done)
    spaces_text = ""
    if verb == "accept":
        accept(found, picked)
        if "layers" in (found.get("bake") or {}) and any(change["type"] != "sky" for change in picked):
            found["bake"]["layers"] = ""
    else:
        why = options.get("why", "turned down in review")
        on = on or datetime.date.today().isoformat()
        layer = {}
        adds = any(change["type"] == "added" for change in picked)
        written = ""
        if adds:
            if os.path.isfile(spaces_path):
                with open(spaces_path, encoding="utf-8") as handle:
                    written = handle.read()
            try:
                layer = parse_json(written) if written else None
            except ValueError:
                layer = None
            if not isinstance(layer, dict):
                raise Refused("The spaces layer a rejection is written to does not read: " + spaces_path)
        said_before = copy.deepcopy(layer.get("spaces")) if isinstance(layer.get("spaces"), dict) else {}
        reject(found, layer, picked, why, on)
        if adds:
            turned_down = {}
            for change in picked:
                if change["type"] == "added":
                    entry = copy.deepcopy(said_before[change["id"]]) if isinstance(said_before.get(change["id"]), dict) else {}
                    entry.update(layer["spaces"][change["id"]])
                    turned_down[change["id"]] = entry
            spaces_text = patch_text(written, "spaces", turned_down)
            try:
                reread = parse_json(spaces_text) if spaces_text else None
            except ValueError:
                reread = None
            if not isinstance(reread, dict) or not all(overlay_load.same((reread.get("spaces") or {}).get(id), entry) for id, entry in turned_down.items()):
                raise Refused("found reject could not write the rejections into %s as it is laid out" % spaces_path)
    if left == 0:
        ensure_facts(found, nexts)
        found["found"] = copy.deepcopy(nexts["found"])
    recount(found)
    invalid = validate(whole_numbers(found))
    if invalid:
        raise Refused("found %s would write a file that does not check: %s" % (verb, invalid))
    found_text = layout_found.layout_text(found)
    for change in entries:
        if change["n"] in done:
            change["done"] = "accepted" if verb == "accept" else "rejected"
    diff_out = diff_text(entries)
    record_path = os.path.join(work_dir, "found.run.json")
    with open(record_path, encoding="utf-8") as handle:
        record = parse_json(handle.read())
    record["md5"] = hashlib.md5(found_text.encode("utf-8")).hexdigest()
    record_out = stringify(record, "\t", True) + "\n"
    bundle = [(record_path, record_out)]
    if spaces_text:
        bundle.append((spaces_path, spaces_text))
    bundle.extend([(diff_path, diff_out), (found_path, found_text)])
    commit_bundle(bundle, work_dir)
    return "found %s: %d entries (%s) into %s%s; %d open entries left\n" % (verb, len(picked), counts_text(picked), found_path,
                                                                           " and " + spaces_path if spaces_text else "", left)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The found tool's review: review, accept or reject the last found run's entries.")
    parser.add_argument("verb", choices=("review", "accept", "reject", "keep", "put-back", "drop"))
    parser.add_argument("numbers", nargs="*")
    parser.add_argument("--found", default=found_fresh.FOUND_PATH)
    parser.add_argument("--spaces", default=SPACES_PATH)
    parser.add_argument("--dir", default=found_fresh.WORK_DIR)
    parser.add_argument("--type")
    parser.add_argument("--rule")
    parser.add_argument("--flag")
    parser.add_argument("--why")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--unflagged", action="store_true")
    parser.add_argument("--allow-empty", action="store_true")
    parser.add_argument("--token", default="")
    args = parser.parse_args(argv)
    options = {name: getattr(args, name) for name in ("type", "rule", "flag", "why") if getattr(args, name) is not None}
    options.update({name: True for name in ("json", "all", "unflagged", "allow_empty") if getattr(args, name)})
    try:
        if args.verb in ("review", "keep", "put-back", "drop") and args.numbers:
            raise ValueError("found %s takes no words: %s" % (args.verb, " ".join(args.numbers)))
        if args.verb == "review":
            out = review(args.found, args.dir, options)
        elif args.verb == "keep":
            out = keep(args.found, args.spaces, args.dir)
        elif args.verb == "put-back":
            out = put_back(args.found, args.spaces, args.dir, args.token)
        elif args.verb == "drop":
            out = drop(args.dir, args.token)
        else:
            if not all(word.lstrip("-").isdigit() for word in args.numbers):
                raise ValueError("found %s takes entry numbers, --all or --unflagged: %s" % (args.verb, " ".join(args.numbers)))
            out = decide(args.verb, [int(word) for word in args.numbers], options, args.found, args.spaces, args.dir)
    except ValueError as error:
        print(str(error), file=sys.stderr)
        return USAGE
    except Refused as error:
        print(str(error), file=sys.stderr)
        return REFUSED
    sys.stdout.write(out)
    return DONE


if __name__ == "__main__":
    sys.exit(main())
