"""Which props a room shows, decided once (MapOverlay.collect_items and _shown_items): the room's listed or baked props, each reading
replacing the prop of its kind (a span the span), the hand's props, then numbered, fingerprinted, and left out when removed, suppressed
or seeded. A doorway a place draws is left out where the caller gives `draws_doorway(rid, name)`."""
from __future__ import annotations

import hashlib

from bake.room_rules.room_facts.world import is_span, kind_of

LISTED = "listed"
NOTE_PREFIX = "props: "
SEEDED = "seeded"


def numbered(origin_list, name, counted):
    ordinal = counted.get(name, 0)
    counted[name] = ordinal + 1
    return "%s:%s#%d" % (origin_list, name, ordinal)


def listed_items(origin_list, values, default_origin):
    result, counted = [], {}
    for value in values:
        item = dict(value) if isinstance(value, dict) else {"prop": str(value)}
        item["source"] = value if isinstance(value, dict) else {}
        item["id"] = numbered(origin_list, str(item["prop"]), counted)
        if "origin" not in item:
            item["origin"] = default_origin
        item["authored"] = origin_list in ("list", "hand")
        result.append(item)
    return result


def baked_items(rid, patch, draws_doorway):
    items, counted = [], {}
    for value in patch.get("baked_props", ()):
        item = dict(value)
        item["source"] = value
        item["id"] = numbered("baked", str(item["prop"]), counted)
        item["authored"] = False
        if draws_doorway is not None and draws_doorway(rid, str(item["prop"])):
            item["by_place"] = True
        items.append(item)
    return items


def fingerprint(item):
    where = str(item.get("at", [])) if item.get("origin") == SEEDED else ""
    return hashlib.md5(("%s|%s|%s" % (item["prop"], item.get("evidence", ""), where)).encode("utf-8")).hexdigest()[:8]


def collect_items(rid, patch, draws_doorway=None):
    items = listed_items("list", patch["props"], LISTED) if "props" in patch else baked_items(rid, patch, draws_doorway)
    note = str(patch.get("note", ""))
    listed = []
    for added in listed_items("reading", patch.get("add", ()), "reading"):
        kind = kind_of(added["prop"])
        kept = []
        for item in items:
            other = kind_of(item["prop"])
            if (other == kind or (is_span(kind) and is_span(other))) and item not in listed:
                continue
            kept.append(item)
        items = kept
        if "evidence" not in added and note and not note.startswith(NOTE_PREFIX):
            added["evidence"] = note
        items.append(added)
        listed.append(added)
    items.extend(listed_items("hand", patch.get("hand", ()), "hand"))
    named = {}
    for item in items:
        ordinal = named.get(str(item["prop"]), 0)
        named[str(item["prop"])] = ordinal + 1
        item["place_key"] = "%s#%d" % (item["prop"], ordinal)
        if not item["authored"]:
            item["print"] = fingerprint(item)
    return items


def shown_items(rid, patch, draws_doorway=None):
    removed = patch.get("remove", ())
    suppressed = patch.get("suppress", ())
    places = patch.get("place", {})
    prints = patch.get("fingerprints", {})
    shown = []
    for item in collect_items(rid, patch, draws_doorway):
        name = item["prop"]
        stale = item["id"] in prints and str(prints[item["id"]]) != str(item.get("print", ""))
        hand = item.get("origin") == "hand"
        if not hand and ((item["id"] in removed and not stale) or name in suppressed or kind_of(name) in suppressed):
            continue
        if bool(item.get("by_place", False)):
            continue
        if not item["authored"]:
            item.update({} if stale else places.get(item["id"], {}))
        if item.get("origin") != SEEDED:
            shown.append(item)
    return shown


def shown_names(rid, patch, draws_doorway=None):
    return [str(item["prop"]) for item in shown_items(rid, patch, draws_doorway)]
