#!/usr/bin/env python3
"""The site per space (FEAT.224 package 5; the instances build plan, "1. The data spine"): every space with a way in gets its
site(s): what the place is (type, variant, culture, state), how the bake lays it (recipe), its generic symbol (icon) and its
entrances [{room, side, kind, set_into, facing, group, ...}]. Written by the bake as sites.json beside the edge table it read
(one writer: this module, called at the start of world_bake.py's planes stage, so the land and side steps after it can read it).

Precedence, per space: the hand (data/overlays/instances_hand.json, read through bake/hand_layers.py) > the instances group
reading (data/overlays/readings_instances.json, written by tools/readings_instances_group.py merge) > the rule pass
(bake/instance_rules.py rule_row()) > nothing here: the edge step's own portal fields (DoorLook's mouth rule) stay what the game
draws. A rule row with doubts and no hand row or reading is NOT a site: it is listed under `undecided` with the rule's guess (and
the reading's, when one was not taken), and counted.

The reading is taken like the rule (Fable gri-3b review 7.1): a row whose type is below conf 0.4 or that has a doubt on its type or
its sites is not taken (the rule decides, or the space is undecided); a way the reading answered below 0.4, or with a doubt of its
own, keeps the rule's fields for that way (`by: rule` on the entrance). A crawl kind (culvert, burrow) is taken only at conf 0.7:
below it the way keeps the rule's kind (`kind_not_taken` notes the reading's). A taken site is `by: reading` with its `conf`, the rule's
type, recipe and type_why beside it (`rule`), its member `rooms` and `land` from the reader's `site_land.behind`. The reader's
`show` is never applied (a list for the user, plan E12).

The census (two reds, tests/test_sites.py holds them as counts that may only fall):
  no_site        spaces with a way in and no site: the rule's doubtful rows that no hand row settles. Places whose recipe is a
                 path or water (track, water, ent_place: a worn path or an eddy, E10) are sites that lay paint, never this red.
  lays_nothing   sites the bake lays nothing for today: a place drawn apart (a portal) whose every way in has no mouth stamp
                 (the land step), no model or door (the edge step's look) and is no paint place: an icon on unchanged land.

    python3 -m bake.sites [--map M] [--edges E] [--out FILE]     the table (default: print the census only), from the project
"""
from __future__ import annotations

import argparse
import collections
import datetime
import gzip
import json
import os
import sys

from bake import hand_layers
from bake import instance_rules as ir

FILE = "sites.json"
READING = os.path.join("data", "overlays", "readings_instances.json")    # under the project: tools/readings_instances_group.py merge
READING_CONF = 0.4                          # below it a reading's type or way is not taken (the scale 0.9, 0.7, 0.4, 0.2)
CRAWL = ("culvert", "burrow")               # crawl-sized kinds: a reading's is taken only at CRAWL_CONF (gri-3c pilot, 4979 W)
CRAWL_CONF = 0.7                            # below it the way keeps the rule's kind (a laid cave mouth is never shrunk on a guess)
LAND_OF_BEHIND = {"rock_face": "rock", "hillside": "hillside", "mound": "mound", "bank": "bank"}   # site_land.behind -> `land`
WAY_FIELDS = ("kind", "set_into", "door", "leaf", "frame", "size", "closed_side")
LOOK_FIELDS = ("words", "seen")             # the reader's words of a place and of a way (what it looks like): the bake's look steps read them
                                            # (bake/mouth_frames.py: a dwarven gate, a carved door), never a rule's or a hand's
LAYER = "instances"                         # hand_layers.LAYERS: data/overlays/instances_hand.json
PAINT = ("track", "water", "ent_place")    # E10: a worn path into a wood or a dark eddy; `lays: paint`, never a red
SIDES = ("n", "e", "s", "w", "u", "d")
LANDS = ("hillside", "plinth", "knoll", "bank", "mound", "rock")     # the land step's stamp values a hand may ask for
MOUTHS = ("rock_face", "outcrop", "hump", "fissure", "bank", "hole")
SITE_FIELDS = ("name", "type", "variant", "culture", "state", "recipe", "icon", "show", "land", "parts", "why", "source", "entrances")
ENTRANCE_FIELDS = ("room", "side", "kind", "set_into", "facing", "door", "leaf", "frame", "size", "closed_side", "group", "inner",
                   "mouth", "lintel", "land", "why")
ROW_FIELDS = ("why", "source", "by", "date", "rest", "sites") + SITE_FIELDS
CLOSED = {"type": ir.TYPES, "culture": ir.CULTURES, "state": ir.STATES, "recipe": tuple(ir.RECIPES), "show": ir.SHOW,
          "land": LANDS, "kind": ir.SITE_KINDS, "set_into": ir.SITE_SET_INTO, "door": ir.DOORS, "leaf": ir.LEAVES,
          "frame": ir.FRAMES, "size": ir.SIZES, "side": SIDES, "mouth": MOUTHS, "rest": ("rule", "none")}


def facing_of(side):
    return ir.OPPOSITE[side] if side in "nesw" else ("up" if side == "d" else "down")


def entrance_lays(e):
    """What the bake lays today for one gathered way in: `world` (a way into a place whose rooms stand in the world: no portal),
    `land` (the land step's mouth stamp), `piece` (the edge step names a model the game places), `door` (a door in a side)."""
    if e["way_kind"] != "portal" and not e["now"]:
        return ["world"]
    now = e["now"]
    out = []
    if now.get("mouth"):
        out.append("land")
    if now.get("look") == "model" or now.get("model") or now.get("entrance_model") or now.get("piece") not in (None, "", "none"):
        out.append("piece")
    if now.get("look") == "door":
        out.append("door")
    return out


def hand_problems(rows, gathered, members):
    """Every way a hand row is wrong: an unknown space or field, a word outside its closed vocabulary, no why or source, an
    entrance that is no way in of the space (unless `inner`: a way between two rooms of the space)."""
    out = []
    for space, row in sorted(rows.items()):
        where = "instances_hand %s" % space
        if space not in gathered:
            out.append("%s: no such space with a way in" % where)
            continue
        if not isinstance(row, dict):
            out.append("%s: not an object" % where)
            continue
        out += ["%s: unknown field %r" % (where, k) for k in row if k not in ROW_FIELDS]
        if not str(row.get("why") or "").strip() or not str(row.get("source") or "").strip():
            out.append("%s: needs a `why` in plain words and a `source`" % where)
        ways = {(e["outside"]["id"], e["side"]) for e in gathered[space]["entrances"]}
        claimed = set()
        for n, site in enumerate(row.get("sites") or [row]):
            at = "%s site %d" % (where, n + 1)
            if "sites" in row:
                out += ["%s: unknown field %r" % (at, k) for k in site if k not in SITE_FIELDS]
            out += ["%s: %s %r is not one of the words" % (at, k, site[k]) for k in CLOSED if k in site and k != "side"
                    and site[k] not in CLOSED[k]]
            for m, ent in enumerate(site.get("entrances") or []):
                pin = "%s entrance %d" % (at, m + 1)
                out += ["%s: unknown field %r" % (pin, k) for k in ent if k not in ENTRANCE_FIELDS]
                out += ["%s: %s %r is not one of the words" % (pin, k, ent[k]) for k in CLOSED if k in ent and ent[k] not in CLOSED[k]]
                key = (ent.get("room"), ent.get("side"))
                if key in claimed:
                    out.append("%s: %s:%s claimed twice" % (pin, key[0], key[1]))
                claimed.add(key)
                if ent.get("inner"):
                    if ent.get("room") not in members.get(space, ()):
                        out.append("%s: an inner way from %s, which is no room of the space" % (pin, ent.get("room")))
                elif key not in ways:
                    out.append("%s: %s:%s is no way into the space (an inner way says `inner`)" % (pin, key[0], key[1]))
    return out


def rule_entrance(row, e):
    # `bank`, `sill`: where a way up out of a river into a cave stands (FIX.636, ir.bank_of()): the rule's always, no reader gives them
    return dict({k: row[k] for k in ("way", "room", "side", "kind", "set_into", "facing", "door", "leaf", "frame", "size",
                                     "closed_side", "group") + tuple(k for k in ("bank", "sill") if row.get(k))})


def site_of(fields, rec, rule, entrances, by, n):
    """A site record: `fields` (the hand's or the rule's) over the rule row, with `entrances` (rows) and what is laid."""
    typ = fields.get("type") or rule["type"]
    rows = [r for r, _e in entrances]
    recipe = fields.get("recipe") or (rule["recipe"] if typ == rule["type"] and by == "rule" else ir.recipe_of(typ, rows))
    lays = sorted({x for _r, e in entrances if e is not None for x in entrance_lays(e)} | ({"paint"} if recipe in PAINT else set()))
    site = {"site": n, "name": fields.get("name") or rec["name"], "type": typ,
            "variant": fields.get("variant", rule["variant"] if typ == rule["type"] else ""),
            "culture": fields.get("culture", rule["culture"]), "recipe": recipe,
            "icon": fields.get("icon") or rec["icon"] or ir.ICON_OF.get(typ, "waymark"), "by": by, "lays": lays,
            "entrances": rows}
    for k in ("state", "land", "parts", "why", "source"):
        if fields.get(k):
            site[k] = fields[k]
    show = fields.get("show") or ("instance" if typ in ir.UNDER + ("cellar",) else "")      # E8: underground = instance
    if show:
        site["show"] = show
    return site


def hand_sites(rec, rule, row):
    """The sites of a space a hand row speaks for: its `sites` (or the row itself as one site), each entrance the hand's fields
    over the rule's row for that way (or an inner way the rule never saw); the ways no hand site names keep the rule's site
    (`rest`: "rule", the default) or none ("none")."""
    by_key = {(r["room"], r["side"]): (r, e) for r, e in zip(rule["entrances"], rec["entrances"])}
    sites, claimed = [], set()
    whole = "sites" not in row
    for site in row.get("sites") or [row]:
        named = {(h["room"], h["side"]): h for h in site.get("entrances") or []}
        keys = list(by_key) if whole else list(named)
        entrances = []
        for key in keys:
            base, e = by_key.get(key, ({"way": "", "room": key[0], "side": key[1], "kind": "", "set_into": "", "door": "none",
                                         "leaf": "", "frame": "", "size": "door", "closed_side": True, "group": 1}, None))
            h = named.get(key, {})
            ent = dict(base, facing=facing_of(key[1]), **{k: v for k, v in h.items() if k != "why"})
            if h.get("why"):
                ent["why"] = h["why"]
            ent.setdefault("group", 1)
            if not whole:
                ent["group"] = h.get("group", 1)
            entrances.append((ent, e))
            claimed.add(key)
        sites.append(site_of(site, rec, rule, entrances, "hand", len(sites) + 1))
    rest = [(dict(r), e) for key, (r, e) in by_key.items() if key not in claimed]
    if rest and row.get("rest", "rule") == "rule":
        sites.append(site_of({}, rec, rule, rest, "rule", len(sites) + 1))
    return sites


def read_reading(path=None):
    """{space: the checked reading row} of data/overlays/readings_instances.json; {} where there is none."""
    if path is None:
        from bake import paths
        path = os.path.join(paths.ROOT, READING)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("rows") or {}


def snap(conf):
    return conf if isinstance(conf, (int, float)) and not isinstance(conf, bool) else 0.0


def reading_refused(row):
    """Why a reading row is not taken ([] when it is): a type off the list or below READING_CONF, a doubt on its type or sites."""
    out = []
    if row.get("type") not in ir.TYPES or row.get("type") == "ruin":
        out.append("type %r" % (row.get("type"),))
    if snap(row.get("conf")) < READING_CONF:
        out.append("type conf %s" % row.get("conf"))
    on = row.get("doubt_on")
    if on is None:      # a table of the checker before gri-3c: its doubt lines start with the question id
        on = [str(d).split(":", 1)[0] for d in row.get("doubt") or []]
    out += [d for d in row.get("doubt") or [] if str(d).split(":", 1)[0] in ("type", "sites")]
    if not out and any(q in ("type", "sites") for q in on):
        out.append("a doubt on its type or sites")
    return out


def way_taken(x):
    return bool(x) and x.get("answered", True) and snap(x.get("conf")) >= READING_CONF and not x.get("doubt") and not x.get("unknown")


def reading_sites(rec, rule, row):
    """The sites of a space its reading speaks for: the reader's `sites` (or the row's type as one site), each way the rule's
    entrance with the reading's fields over it where the reading of that way is taken."""
    read = {(x.get("room"), x.get("side")): x for x in row.get("entrances") or [] if x.get("dir") != "out"}
    defs = [d for d in row.get("sites") or [] if isinstance(d, dict)] or [{"site": 1, "type": row["type"], "recipe": ""}]
    numbers = [d.get("site") for d in defs]
    groups = collections.OrderedDict((n, []) for n in numbers)
    for base, e in zip(rule["entrances"], rec["entrances"]):
        ent = rule_entrance(base, e)
        x = read.get((ent["room"], ent["side"]))
        if way_taken(x):
            crawl_unsure = x.get("kind") in CRAWL and snap(x.get("conf")) < CRAWL_CONF
            ent.update({f: x[f] for f in WAY_FIELDS if f in x and not (f == "kind" and crawl_unsure)})
            ent.update({f: x[f] for f in LOOK_FIELDS if x.get(f)})
            ent.update(by="reading", conf=x.get("conf"))
            if crawl_unsure:
                ent["kind_not_taken"] = {"kind": x["kind"], "conf": x.get("conf")}
        else:
            ent["by"] = "rule"
        n = (x or {}).get("site")
        groups[n if n in groups else numbers[0]].append((ent, e))
    lands = {x.get("site"): x for x in row.get("site_land") or [] if isinstance(x, dict)}
    reader = row.get("reader") or {}
    sites = []
    for d in defs:
        entrances = groups[d.get("site")]
        if not entrances:
            continue        # a site the reader saw with no way in of the place: nothing to lay it by (kept in the reading)
        typ = d.get("type") if d.get("type") in ir.TYPES else row["type"]
        fields = {"type": typ, "recipe": d.get("recipe") or "", "variant": row.get("variant", "") if typ == row["type"] else "",
                  "culture": row.get("culture", ""), "state": row.get("state", "") if typ == row["type"] else ""}
        land = LAND_OF_BEHIND.get((lands.get(d.get("site")) or {}).get("behind"), "")
        if land:
            fields["land"] = land
        site = site_of(fields, rec, rule, entrances, "reading", len(sites) + 1)
        site.update({f: row[f] for f in LOOK_FIELDS if row.get(f)})
        site.update(conf=row.get("conf"), sites_conf=row.get("sites_conf"), rooms=list(d.get("rooms") or []),
                    rule={"type": rule["type"], "recipe": rule["recipe"], "type_why": rule["type_why"]},
                    reader={k: reader[k] for k in ("prompt", "run", "request") if reader.get(k)})
        if rule["doubt"]:
            site["rule"]["doubt"] = rule["doubt"]
        sites.append(site)
    return sites


def decide(rec, rule, hand_row=None, reading_row=None):
    """(sites, None) or (None, the undecided guess) for one space: hand > reading > rule."""
    if isinstance(hand_row, dict):
        return hand_sites(rec, rule, hand_row), None
    refused = reading_refused(reading_row) if isinstance(reading_row, dict) else None
    if refused == []:
        out = reading_sites(rec, rule, reading_row)
        if out:
            return out, None
        refused = ["no site with a way in"]
    note = {"type": reading_row.get("type"), "conf": reading_row.get("conf"), "not_taken": refused} if refused else None
    if rule["doubt"] and rule["recipe"] not in PAINT:
        guess = {"name": rec["name"], "type": rule["type"], "recipe": rule["recipe"], "doubt": rule["doubt"]}
        if note:
            guess["reading"] = note
        return None, guess
    site = site_of({}, rec, rule, list(zip([rule_entrance(r, e) for r, e in zip(rule["entrances"], rec["entrances"])],
                                           rec["entrances"])), "rule", 1)
    if note:
        site["reading"] = note
    return [site], None


def build(map_path, edges=None, hand=None, mm=None, reading=None, gathered_out=None):
    """The table: {"sites": {space: [site]}, "undecided": {space: guess}, "census": ..., "hand_problems": [...]}. `reading`:
    {space: row} (default: data/overlays/readings_instances.json). `gathered_out`: a list that takes the gathered spaces (their
    `members`), for the people of a place (bake/folk.py write_people(), which reads the sites this writes and never decides them)."""
    gathered = ir.gather(None, map_path, edges=edges, mm=mm)
    if gathered_out is not None:
        gathered_out.extend(gathered)
    hand = hand_layers.read(LAYER) if hand is None else hand
    reading = read_reading() if reading is None else reading
    rows = (hand or {}).get("spaces") or {}
    by_space = {rec["space"]: rec for rec in gathered}
    members = {rec["space"]: set(rec["members"]) for rec in gathered}
    problems = hand_problems(rows, by_space, members)
    sites, undecided = {}, {}
    for rec in gathered:
        got, guess = decide(rec, ir.rule_row(rec), rows.get(rec["space"]), reading.get(rec["space"]))
        if got is not None:
            sites[rec["space"]] = got
        else:
            undecided[rec["space"]] = guess
    document = {"schema": 1, "made": datetime.date.today().isoformat(), "tool": "bake/sites.py",
                "what": "per space with a way in, its sites (hand > reading > rule); `undecided`: the rule's doubtful rows no hand "
                        "or reading settles",
                "census": census(sites, undecided), "hand_problems": problems,
                "sites": dict(sorted(sites.items())), "undecided": dict(sorted(undecided.items()))}
    document["census"]["reading_rows"] = len(reading)
    document["census"]["reading_unused"] = len(set(reading) - set(by_space))
    return document


def census(sites, undecided):
    flat = [s for rows in sites.values() for s in rows]
    nothing = [s for s in flat if not s["lays"]]
    return {"spaces": len(sites) + len(undecided), "sites": len(flat),
            "by": dict(collections.Counter(s["by"] for s in flat).most_common()),
            "types": dict(collections.Counter(s["type"] for s in flat).most_common()),
            "recipes": dict(collections.Counter(s["recipe"] for s in flat).most_common()),
            "no_site": len(undecided), "no_site_types": dict(collections.Counter(u["type"] for u in undecided.values()).most_common()),
            "lays_nothing": len(nothing), "lays_nothing_types": dict(collections.Counter(s["type"] for s in nothing).most_common())}


def load_edges(path):
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def write(map_path, edges_path, out, say=print, gathered_out=None, mm=None):
    """OUT/sites.json from the edge table at `edges_path` (the bake's --edges); an empty table where there is none. `gathered_out`,
    `mm`: as build()."""
    if os.path.exists(edges_path):
        document = build(map_path, load_edges(edges_path), mm=mm, gathered_out=gathered_out)
    else:
        say("  warning: no %s: sites.json holds no site" % edges_path)
        document = {"schema": 1, "tool": "bake/sites.py", "census": census({}, {}), "hand_problems": [], "sites": {}, "undecided": {}}
    with open(os.path.join(out, FILE), "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"), sort_keys=False)
        handle.write("\n")
    c = document["census"]
    say("  sites: %d sites of %d spaces (%s); no site %d, laying nothing %d; hand problems %d" % (
        c["sites"], c["spaces"], ", ".join("%s %d" % kv for kv in c["by"].items()), c["no_site"], c["lays_nothing"],
        len(document["hand_problems"])))
    return document


def main(argv=None):
    from bake import paths
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--map", default=paths.map_path())
    p.add_argument("--edges", default=os.path.join(paths.ROOT, "data", "world", "edges.json.gz"))
    p.add_argument("--out", help="write the table here (a file)")
    a = p.parse_args(argv)
    document = build(a.map, load_edges(a.edges))
    if a.out:
        paths.write_json(a.out, document)
    print(json.dumps(document["census"], indent=1))
    for line in document["hand_problems"]:
        print("hand:", line)
    return 1 if document["hand_problems"] else 0


if __name__ == "__main__":
    sys.exit(main())
