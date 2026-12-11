#!/usr/bin/env python3
# ticket: FEAT.76
"""The entrance census (FEAT.76; the user, 2026-10-23: "a proper list of the instance entrances and how they are formed",
and an entrance's look and place come from both rooms' words): every way into every space, how it is drawn and why, the
clue words of both rooms, and the entries where the look and the words disagree, as one review list the user marks in a
pass. A mark is one hand line.

    # 1. the dump (headless Godot, one slot; on the desktop):
    ./run.sh --headless --script tools/entrance_census.gd -- --map=$(tools/store_paths.py map) --out=DUMP.json
    # 2. the review list: OUT/entrances.json (each entry with its clues and flags), OUT/entrances.md, OUT/entrances.html
    tools/entrance_census.py report DUMP.json --out=OUT [--all]
    # 3. the user's marks (one line each, "<entry id> <mark>", from the page's "Copy marks" or written by hand) as a
    #    place_by_hand spec, then the batch tool (tools/mapedit_batch.py) applies it:
    tools/entrance_census.py spec DUMP.json MARKS.txt --name=entrances-1023 --who="the user, 2026-10-23" \
        --out=tools/place_by_hand/entrances_1023.json

A mark:
    ok                     as drawn; nothing written
    icon=NAME              the way in drawn as PortalIcon's NAME (cave, hut, house, tower, dark_tower, gate, door, ...)
    model=res://...glb     drawn as that model file (OverlaySchema.valid_model())
    none                   nothing drawn there (a crack, a path: the front's `outside: none`, another way's look none)
    show                   a way drawn as a model of its space's own icon (another way's look model)
    ? TEXT                 a question, written into the spec's `questions`, no hand line
Any mark may end with "-- WORDS", the user's reason, which goes into the line's evidence.

The front way's mark is a field of its space (icon, model, `portals[front].look`); another way's is the space's
`portals["<room> <dir>"]`. A space the hand layer already holds is copied whole from the layer into the spec, the mark
added; where an earlier spec wrote that space (its evidence ends "(tools/place_by_hand.py, NAME)"), the mark is listed
as that spec's instead (`owned`): place_by_hand.py refuses another spec's entry, so add the field to that spec.

Flags (FLAGS below) are where the look and the words disagree, or what the user asked to see: a hidden door drawn, a
cave mouth standing free on open ground where the words put it in a cliff or hill, a cave drawn for a building or a
building for a cave, a round door, a tent or a ruin drawn as something else, a way behind a waterfall drawn, a tree
climbed by a stair, a trapdoor or a gate in the door's name drawn otherwise, and a way drawn as nothing.
"""

import hashlib
import html
import json
import os
import re
import sys
from collections import Counter, defaultdict

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
LAYER = os.environ.get("PLACE_BY_HAND_LAYER") or os.path.join(ROOT, "data", "overlays", "layout_hand.json")

# The clue words, each a class and a pattern over the lower-cased name, description and door name.
CLUES = [
    ("cliff", r"\b(?:cliffs?|cliffsides?|cliff-faces?|sheer|precipices?|rock ?faces?|crags?|escarpments?|bluffs?)\b"),
    ("hillside", r"\b(?:hillsides?|mountainsides?|slopes? of the (?:hill|mountain)|side of (?:a|the) (?:hill|mountain)|ridges?|knolls?|mounds?|barrows?)\b"),
    ("wall", r"\b(?:walls?|ramparts?|palisades?|stockades?|battlements?|fortifications?)\b"),
    ("gate", r"\b(?:gates?|gateways?|portcullis|gatehouses?|archways?)\b"),
    ("round door", r"\b(?:round (?:green |wooden |yellow )?doors?|hobbit[- ]holes?|smials?)\b"),
    ("stone door", r"\b(?:stone ?doors?|doors? of stone|slabs?|boulders?)\b"),
    ("trapdoor", r"\b(?:trap ?doors?|hatch(?:es|way)?|grat(?:e|es|ing)|manholes?)\b"),
    ("door", r"\b(?:doors?|doorways?)\b"),
    ("cave", r"\b(?:caves?|caverns?|grottos?|grottoes|tunnels?|burrows?|dens?|lairs?|mines?|crevices?|cracks?|fissures?|clefts?|openings? in the rock)\b"),
    ("building", r"\b(?:houses?|cottages?|huts?|cabins?|shacks?|hovels?|sheds?|barns?|inns?|taverns?|shops?|halls?|buildings?|lodges?|homes?)\b"),
    ("tower", r"\b(?:towers?|turrets?|keeps?|spires?|lighthouses?)\b"),
    ("tent", r"\b(?:tents?|pavilions?|yurts?|canvas)\b"),
    ("ruin", r"\b(?:ruins?|ruined|ruinous|crumbl\w*|rubble|collapsed|toppled)\b"),
    ("tree", r"\b(?:trees?|talans?|flets?|branch(?:es)?|trunks?|boughs?|treetops?)\b"),
    ("waterfall", r"\b(?:waterfalls?|cascades?|falls of)\b"),
    ("stair", r"\b(?:stairs?|stairways?|staircases?|steps|ladders?|ropes?)\b"),
    ("well", r"\b(?:wells?|shafts?|pits?|chutes?)\b"),
]
CLUE_RES = [(name, re.compile(pattern)) for name, pattern in CLUES]
# MUME terrains of open ground, where a cave mouth needs its cliff or hill drawn round it.
OPEN_GROUNDS = {"FIELD", "FOREST", "ROAD", "BRUSH", "CITY", "SHALLOW", "WATER", "UNDEFINED", ""}
BUILT_ICONS = {"house", "hut", "tower", "dark_tower", "gate", "town", "village", "door", "chapel"}
UNDERGROUND = {"TUNNEL", "CAVERN"}
ICONS = {"tower", "dark_tower", "gate", "cave", "stair", "shaft", "door", "town", "village", "ship", "hut", "house",
         "waymark", "thicket", "path", "legend_door", "chapel"}

FLAGS = {
    "hidden-drawn": "the exit's door is HIDDEN, yet a model stands at the way in",
    "cliff-free": "a cave mouth standing free on open ground; the words put the way in a cliff or hillside",
    "cliff-built": "the words put the way in a cliff or hillside; drawn as something built",
    "cave-as-built": "the room inside is underground or its words say a cave; drawn as a building",
    "built-as-cave": "the words say a building, door or tower and the room inside is indoors; drawn as a cave mouth",
    "round-door": "the words say a round door or hobbit-hole; drawn otherwise",
    "tent": "the words say a tent; drawn otherwise",
    "ruin": "the words say a ruin; drawn as a whole building",
    "waterfall": "the words say a waterfall; a way behind one is drawn only inside (outside a real waterfall, a dark opening)",
    "tree": "the way climbs into a tree; drawn as a stair",
    "trapdoor": "the door is a trapdoor or a hatch; drawn on a level way, or as no hatch",
    "gate-name": "the door is named a gate; drawn as a cave or a plain doorway",
    "nothing": "nothing is drawn at this way in",
}


def entry_id(portal):
    """A short id stable across runs: the space and the way it serves."""
    return "e" + hashlib.sha1(("%s|%s" % (portal["space"]["id"], portal["key"])).encode()).hexdigest()[:6]


def clues_of(text):
    lowered = text.lower()
    return [name for name, pattern in CLUE_RES if pattern.search(lowered)]


def drawn_of(portal):
    """What a person sees at the way in, in a word or two."""
    look = portal["look"]
    if look == "model":
        return "%s%s" % (portal["icon"] or portal["space"].get("icon", "?"), " (%s)" % portal["piece"] if portal.get("piece") else "")
    if portal.get("model"):
        return "%s (%s)" % (look, os.path.basename(portal["model"]))
    return {"window": "miniature window", "door": "doorway", "stairwell": "stair", "none": "nothing"}.get(look, look)


def why_of(portal):
    """Why it is drawn so: the hand line, the rule, the way, in short."""
    space = portal["space"]
    parts = []
    if portal["front"]:
        parts.append("front (%s)" % ("hand" if space.get("origin") == "hand" else "rule %s" % space.get("rule", "") if space.get("rule") else "found"))
        for field in ("display_by", "icon_by", "footprint_by"):
            if space.get(field):
                parts.append("%s %s" % (field.replace("_by", ""), space[field]))
    else:
        parts.append(portal["by"])
    if portal.get("evidence"):
        parts.append("hand: " + portal["evidence"][:160])
    elif portal["front"] and space.get("origin") == "hand" and space.get("evidence"):
        parts.append("hand: " + space["evidence"][:160])
    return "; ".join(parts)


def flags_of(portal, clues):
    found = []
    look, icon = portal["look"], portal["icon"] or portal["space"].get("icon", "")
    piece = portal.get("piece", "") or ""
    words = set(clues["outside"]) | set(clues["inside"]) | set(clues["door"])
    door_flags = set(portal["exit"].get("door_flags", [])) | set(portal["exit"].get("flags", []))
    inside_terrain = portal["into"].get("terrain", "")
    outside_terrain = portal["outside"].get("terrain", "")
    hidden_space = portal["space"].get("display") == "hidden"
    if "HIDDEN" in door_flags and look == "model":
        found.append("hidden-drawn")
    if look == "model":
        cave = icon == "cave" and not piece
        if cave and outside_terrain in OPEN_GROUNDS and ({"cliff", "hillside"} & words):
            found.append("cliff-free")
        if (icon in BUILT_ICONS or piece.startswith("entrance_") and "cave" not in piece) and ({"cliff", "hillside"} & set(clues["outside"])) \
                and not ({"building", "tower", "wall", "gate", "door"} & words):
            found.append("cliff-built")
        if (icon in BUILT_ICONS or (piece.startswith("entrance_") and "cave" not in piece)) and \
                (inside_terrain in UNDERGROUND or ("cave" in clues["inside"] and not {"building", "tower"} & set(clues["inside"]))):
            found.append("cave-as-built")
        if icon == "cave" and inside_terrain == "INDOORS" and ({"building", "tower"} & set(clues["inside"])) \
                and "cave" not in clues["inside"]:
            found.append("built-as-cave")
        if "round door" in words and (piece or icon not in ("house", "hut")) and "hobbit" not in piece and "smial" not in piece:
            found.append("round-door")
        if "tent" in words and icon not in ("hut",):
            found.append("tent")
        if "ruin" in set(clues["outside"]) | set(clues["inside"]) and "ruin" not in piece and icon in BUILT_ICONS - {"door"}:
            found.append("ruin")
    if look != "none" and ("waterfall" in clues["inside"] or ("waterfall" in clues["outside"] and
                                                            (inside_terrain in UNDERGROUND or "cave" in clues["inside"]))):
        found.append("waterfall")
    if portal["dir"] == "up" and "tree" in words and look == "stairwell":
        found.append("tree")
    if "trapdoor" in clues["door"] and (portal["dir"] not in ("up", "down") or look not in ("stairwell", "none")):
        found.append("trapdoor")
    if "gate" in clues["door"] and (icon == "cave" or look == "door"):
        found.append("gate-name")
    if look == "none" and not hidden_space and "HIDDEN" not in door_flags:
        found.append("nothing")
    return found


def enrich(portal):
    clues = {"outside": clues_of(portal["outside"].get("name", "") + "\n" + portal["outside"].get("description", "")),
             "inside": clues_of(portal["into"].get("name", "") + "\n" + portal["into"].get("description", "")),
             "door": clues_of(portal["exit"].get("door", ""))}
    out = dict(portal)
    out["id"] = entry_id(portal)
    out["clues"] = clues
    out["flags"] = flags_of(portal, clues)
    out["drawn"] = drawn_of(portal)
    out["why"] = why_of(portal)
    out["kind"] = ("front " if portal["front"] else "other way: ") + (
        portal["look"] if portal["look"] != "model" else "model " + (portal["icon"] or portal["space"].get("icon", "")))
    return out


def highlight(text, html_out):
    """The text with every clue word marked (bold in Markdown, <mark> in HTML)."""
    escaped = html.escape(text) if html_out else text
    for _name, pattern in CLUE_RES:
        escaped = pattern.sub(lambda m: ("<mark>%s</mark>" if html_out else "**%s**") % m.group(0), escaped)
    return escaped


def one_line(text, limit=320):
    text = " ".join(text.split())
    return text if len(text) <= limit else text[:limit].rsplit(" ", 1)[0] + " ..."


def exit_words(portal):
    flags = [f for f in portal["exit"].get("flags", []) if f != "EXIT"] + portal["exit"].get("door_flags", [])
    door = portal["exit"].get("door", "")
    return "%s%s%s" % (portal["dir"], " door '%s'" % door if door else "", " [%s]" % ",".join(flags) if flags else "")


def markdown(entries, everything):
    lines = ["# Entrance census", "",
             "Every way into every space (%d), how it is drawn and why, and the clue words of both rooms. Mark an entry "
             "with one line `<id> <mark>` in a marks file (marks: `ok`, `icon=NAME`, `model=res://...glb`, `none`, `show`, "
             "`? question`; optional `-- reason`), then `tools/entrance_census.py spec`. The HTML page has the same list "
             "with a mark box per entry and a Copy marks button." % len(entries), "", "## Counts", ""]
    for kind, count in Counter(e["kind"] for e in entries).most_common():
        lines.append("- %s: %d (flagged %d)" % (kind, count, sum(1 for e in entries if e["kind"] == kind and e["flags"])))
    lines += ["", "## Flagged, by flag", ""]
    by_flag = defaultdict(list)
    for entry in entries:
        for flag in entry["flags"]:
            by_flag[flag].append(entry)
    for flag in FLAGS:
        if not by_flag[flag]:
            continue
        lines += ["### %s (%d): %s" % (flag, len(by_flag[flag]), FLAGS[flag]), ""]
        for kind in sorted({e["kind"] for e in by_flag[flag]}):
            lines.append("#### %s" % kind)
            lines.append("")
            for e in sorted((e for e in by_flag[flag] if e["kind"] == kind), key=lambda e: (e["space"]["id"], e["key"])):
                lines += entry_markdown(e)
    if everything:
        lines += ["## Not flagged, by kind", ""]
        for kind in sorted({e["kind"] for e in entries}):
            rest = [e for e in entries if e["kind"] == kind and not e["flags"]]
            if not rest:
                continue
            lines += ["### %s (%d)" % (kind, len(rest)), ""]
            for e in sorted(rest, key=lambda e: (e["space"]["id"], e["key"])):
                lines.append("- `%s` %s (%s) %s -> %s %s: %s; %s" % (e["id"], e["space"].get("name", ""), e["space"]["id"],
                             e["outside"].get("name", ""), e["into"].get("name", ""), exit_words(e), e["drawn"],
                             ", ".join(sorted(set(e["clues"]["outside"]) | set(e["clues"]["inside"]))) or "no clue words"))
            lines.append("")
    return "\n".join(lines) + "\n"


def entry_markdown(e):
    space = e["space"]
    return ["- `%s` **%s** (%s, %s, %d rooms): way `%s` %s" % (e["id"], space.get("name", ""), space["id"], space.get("display", ""),
                                                             space.get("members", 0), e["key"], exit_words(e)),
            "  - drawn: %s; flags: %s; why: %s" % (e["drawn"], ", ".join(e["flags"]), e["why"]),
            "  - outside %s %s (%s, %s): %s" % (e["outside"].get("id", ""), e["outside"].get("name", ""), e["outside"].get("terrain", ""),
                                               e["outside"].get("area", ""), highlight(one_line(e["outside"].get("description", "")), False)),
            "  - inside %s %s (%s): %s" % (e["into"].get("id", ""), e["into"].get("name", ""), e["into"].get("terrain", ""),
                                          highlight(one_line(e["into"].get("description", "")), False)),
            ""]


def page(entries, title):
    rows = []
    for e in sorted(entries, key=lambda e: (not e["flags"], e["flags"][:1], e["kind"], e["space"]["id"], e["key"])):
        space = e["space"]
        rows.append(
            "<tr data-flags='%s' data-kind='%s'><td><code>%s</code><br><input class=mark data-id='%s' size=16 placeholder='mark'></td>"
            "<td><b>%s</b><br><small>%s<br>%s, %s rooms</small></td><td>%s<br><small>%s</small></td><td>%s<br><small>%s</small></td>"
            "<td>%s</td><td><details><summary>%s %s <small>(%s)</small></summary>%s</details></td>"
            "<td><details><summary>%s %s <small>(%s)</small></summary>%s</details></td></tr>" % (
                html.escape(" ".join(e["flags"])), html.escape(e["kind"]), e["id"], e["id"], html.escape(space.get("name", "")),
                html.escape(space["id"]), html.escape(space.get("display", "")), space.get("members", 0), html.escape(e["key"]),
                html.escape(exit_words(e)), html.escape(e["drawn"]), html.escape(e["why"]),
                "<br>".join("<span class=flag title='%s'>%s</span>" % (html.escape(FLAGS[f]), f) for f in e["flags"]),
                e["outside"].get("id", ""), html.escape(e["outside"].get("name", "")), html.escape(e["outside"].get("terrain", "")),
                highlight(e["outside"].get("description", ""), True).replace("\n", " "),
                e["into"].get("id", ""), html.escape(e["into"].get("name", "")), html.escape(e["into"].get("terrain", "")),
                highlight(e["into"].get("description", ""), True).replace("\n", " ")))
    flag_options = "".join("<option value='%s'>%s (%d)</option>" % (f, f, sum(1 for e in entries if f in e["flags"])) for f in FLAGS)
    kind_options = "".join("<option>%s</option>" % html.escape(k) for k in sorted({e["kind"] for e in entries}))
    return PAGE % {"title": html.escape(title), "count": len(entries), "flagged": sum(1 for e in entries if e["flags"]),
                   "flag_options": flag_options, "kind_options": kind_options, "rows": "\n".join(rows),
                   "legend": "".join("<li><b>%s</b>: %s</li>" % (f, html.escape(t)) for f, t in FLAGS.items())}


PAGE = """<!doctype html><html><head><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1">
<title>%(title)s</title><style>
:root{--bg:#f6f4ef;--fg:#2b2a27;--line:#d8d3c7;--flag:#8a3b2a;--mark:#efe0a8}
@media (prefers-color-scheme: dark){:root{--bg:#1f1e1c;--fg:#e8e4da;--line:#44413b;--flag:#e39a84;--mark:#5a4d1e}}
body{background:var(--bg);color:var(--fg);font:14px/1.4 system-ui,sans-serif;margin:16px}
table{border-collapse:collapse;width:100%%}td{border-top:1px solid var(--line);padding:4px 6px;vertical-align:top}
mark{background:var(--mark);color:inherit}.flag{color:var(--flag);font-weight:600}details summary{cursor:pointer}
input.mark{font:inherit;background:transparent;color:inherit;border:1px solid var(--line)}
.bar{position:sticky;top:0;background:var(--bg);padding:6px 0;border-bottom:1px solid var(--line)}
</style></head><body><h1>%(title)s</h1>
<p>%(count)s ways in, %(flagged)s flagged. Type a mark per entry (<code>ok</code>, <code>icon=cave</code>, <code>model=res://...glb</code>,
<code>none</code>, <code>show</code>, <code>? question</code>; optional <code>-- reason</code>), then Copy marks into a marks file for
<code>tools/entrance_census.py spec</code>. Marks are kept in this browser only.</p>
<details><summary>Flags</summary><ul>%(legend)s</ul></details>
<div class=bar>Flag <select id=flag><option value=''>all</option><option value='*'>any flag</option>%(flag_options)s</select>
Kind <select id=kind><option value=''>all</option>%(kind_options)s</select>
Find <input id=find size=18> <button id=copy>Copy marks</button> <span id=shown></span></div>
<table><tbody id=rows>%(rows)s</tbody></table>
<script>
const rows=[...document.querySelectorAll('#rows tr')];
function store(k,v){try{v?localStorage.setItem(k,v):localStorage.removeItem(k)}catch(e){}}
function load(k){try{return localStorage.getItem(k)||''}catch(e){return ''}}
function filter(){const f=document.getElementById('flag').value,k=document.getElementById('kind').value,t=document.getElementById('find').value.toLowerCase();let n=0;
for(const r of rows){const fl=r.dataset.flags;const ok=(!f||(f==='*'?fl!=='':fl.split(' ').includes(f)))&&(!k||r.dataset.kind===k)&&(!t||r.textContent.toLowerCase().includes(t));r.style.display=ok?'':'none';if(ok)n++}
document.getElementById('shown').textContent=n+' shown'}
for(const id of ['flag','kind','find'])document.getElementById(id).addEventListener('input',filter);
for(const i of document.querySelectorAll('input.mark')){i.value=load('mark:'+i.dataset.id);i.addEventListener('input',()=>store('mark:'+i.dataset.id,i.value.trim()))}
document.getElementById('copy').addEventListener('click',()=>{const text=[...document.querySelectorAll('input.mark')].filter(i=>i.value.trim()).map(i=>i.dataset.id+' '+i.value.trim()).join('\\n');
navigator.clipboard.writeText(text).then(()=>alert(text.split('\\n').filter(Boolean).length+' marks copied'),()=>prompt('Marks',text))});
filter();
</script></body></html>
"""


def report(dump_path, out, everything):
    with open(dump_path) as handle:
        dump = json.load(handle)
    entries = [enrich(portal) for portal in dump["portals"]]
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "entrances.json"), "w") as handle:
        json.dump({"map": dump.get("map", ""), "flags": FLAGS, "entries": entries}, handle, indent=1)
    with open(os.path.join(out, "entrances.md"), "w") as handle:
        handle.write(markdown(entries, everything))
    with open(os.path.join(out, "entrances.html"), "w") as handle:
        handle.write(page(entries, "Entrance census"))
    counts = Counter(flag for e in entries for flag in e["flags"])
    print("entrance_census: %d ways in, %d flagged -> %s/entrances.{json,md,html}" % (len(entries), sum(1 for e in entries if e["flags"]), out))
    for flag in FLAGS:
        if counts[flag]:
            print("  %-14s %d" % (flag, counts[flag]))


MARK = re.compile(r"^(e[0-9a-f]{6})\s+(.+?)\s*$")


def parse_marks(path):
    marks = []
    with open(path) as handle:
        for number, raw in enumerate(handle, 1):
            text = raw.strip()
            if not text or text.startswith("#"):
                continue
            match = MARK.match(text)
            if not match:
                sys.exit("%s:%d: not '<id> <mark>': %s" % (path, number, text))
            mark, _, reason = match.group(2).partition(" -- ")
            marks.append((match.group(1), mark.strip(), reason.strip(), number))
    return marks


def owner_of(entry):
    """The spec that wrote a layer entry: NAME of an evidence ending "(tools/place_by_hand.py, NAME)", else ""."""
    found = re.search(r"\(tools/place_by_hand\.py, ([^)]+)\)\s*$", str(entry.get("evidence", "")))
    return found.group(1) if found else ""


def spec_file(name):
    """The spec of tools/place_by_hand/ whose `name` is `name`, as a path from the root, or a guess from the name."""
    folder = os.path.join(ROOT, "tools", "place_by_hand")
    for file in sorted(os.listdir(folder)):
        if file.endswith(".json"):
            try:
                with open(os.path.join(folder, file)) as handle:
                    if json.load(handle).get("name") == name:
                        return "tools/place_by_hand/" + file
            except (ValueError, AttributeError):
                continue
    return "tools/place_by_hand/%s.json (not found)" % name


def map_key(key):
    """A way key of the census ("<room id> <dir>") as a spec says it ("map:<room id> <dir>")."""
    room, _, direction = key.partition(" ")
    return "map:%s %s" % (room, direction) if room.isdigit() else key


def spec(dump_path, marks_path, name, who, out):
    with open(dump_path) as handle:
        dump = json.load(handle)
    with open(LAYER) as handle:
        layer = json.load(handle).get("spaces", {})
    entries = {entry_id(p): p for p in dump["portals"]}
    spaces, questions, owned, kept, watch = {}, [], [], 0, []
    for id, mark, reason, number in parse_marks(marks_path):
        portal = entries.get(id)
        if portal is None:
            sys.exit("%s:%d: no entry %s in %s (the map or the layers changed: make the census again)" % (marks_path, number, id, dump_path))
        space_id = portal["space"]["id"]
        what = "%s (%s), way %s" % (portal["space"].get("name", ""), space_id, portal["key"])
        if mark == "ok":
            kept += 1
            continue
        if mark.startswith("?"):
            questions.append({"entry": id, "space": space_id, "way": portal["key"], "question": mark[1:].strip()})
            continue
        field = {}
        if mark.startswith("icon="):
            icon = mark[len("icon="):]
            if icon not in ICONS:
                sys.exit("%s:%d: no icon %s (%s)" % (marks_path, number, icon, ", ".join(sorted(ICONS))))
            field = {"icon": icon}
        elif mark.startswith("model="):
            model = mark[len("model="):]
            if not (model.startswith("res://") and model.endswith(".glb")) or not os.path.exists(os.path.join(ROOT, model[len("res://"):])):
                sys.exit("%s:%d: no model file %s" % (marks_path, number, model))
            field = {"model": model}
        elif mark == "none":
            field = {"look": "none"}
        elif mark == "show":
            field = {"look": "model"}
        else:
            sys.exit("%s:%d: unknown mark %s" % (marks_path, number, mark))
        held = layer.get(space_id)
        if held is not None and owner_of(held) and owner_of(held) != name:
            owned.append({"entry": id, "space": space_id, "way": portal["key"], "mark": mark, "spec": spec_file(owner_of(held))})
            continue
        if portal["outside"].get("id", "").isdigit() and int(portal["outside"]["id"]) not in watch:
            watch.append(int(portal["outside"]["id"]))  # check and the batch tool's captures look at the way in
        words = "%s: the way in %s drawn %s, marked %s%s" % (what, portal["key"], drawn_of(portal), mark, " (%s)" % reason if reason else "")
        entry = spaces.get(space_id)
        if entry is None:
            entry = {key: value for key, value in (held or {}).items() if key not in ("origin", "evidence")}
            entry["evidence"] = "entrance census marks: "
            spaces[space_id] = entry
        entry["evidence"] += ("; " if not entry["evidence"].endswith(": ") else "") + words
        if portal["front"] and "look" not in field:
            entry.update(field)
        else:
            key = entry.setdefault("front", map_key(portal["key"])) if portal["front"] else map_key(portal["key"])
            portals = entry.setdefault("portals", {})
            way = dict(portals.get(key, {}))
            way.update(field)
            if not portal["front"]:
                way["evidence"] = words
            portals[key] = way
    written = {"name": name, "who": who, "queries": [], "spaces": spaces, "watch": watch}
    if questions:
        written["questions"] = questions
    if owned:
        written["owned"] = owned
    with open(out, "w") as handle:
        json.dump(written, handle, indent=1)
        handle.write("\n")
    print("entrance_census: %d spaces in %s; %d marks ok, %d questions, %d for their own spec" % (len(spaces), out, kept, len(questions), len(owned)))
    for item in owned:
        print("  %s %s %s: %s -> add to %s" % (item["entry"], item["space"], item["way"], item["mark"], item["spec"]))


def main(arguments):
    if not arguments or arguments[0] not in ("report", "spec"):
        sys.exit(__doc__)
    options = {a.split("=", 1)[0]: (a.split("=", 1)[1] if "=" in a else True) for a in arguments[1:] if a.startswith("--")}
    names = [a for a in arguments[1:] if not a.startswith("--")]
    if arguments[0] == "report" and len(names) == 1 and options.get("--out"):
        report(names[0], options["--out"], bool(options.get("--all")))
    elif arguments[0] == "spec" and len(names) == 2 and options.get("--name") and options.get("--out"):
        spec(names[0], names[1], options["--name"], options.get("--who", ""), options["--out"])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
