#!/usr/bin/env python3
"""The model census: for every installed prop piece (data/props/imported_pieces.json), is it drawn, picked, only named,
dropped or never used. tools/model_usage.gd counts what room building draws (NatureKit pieces); the models picked elsewhere
(mouth frames, tower and gate picks, bridges, ways, cover plants, hand lines, portals, entrances, desolation...) it never sees.

    tools/model_census.py --usage=PART.json [--usage=PART.json ...] [--out=census.json] [--md=census.md] [--no-history]

--usage is the output of tools/model_usage.gd (not re-run here: it takes a long time); its --from/--limit parts, one --usage each, are added up. Per piece the census writes:
  rooms       rooms drawing it (usage 'pieces', 'files' by .glb name, 'ways', 'space_models', 'towns');
  picked_by   labels of the game or bake files that name it (piece name, .glb basename, or basename without extension, inside a
              quoted string): code (src/ bake/ .gd .py), data/props pick lists, data/world baked rows, data/overlays hand lines;
              pure registries and records (see EXCLUDED) never count;
  baked_count how many times data/world/*.json(.gz) carries it;
  history     from one `git log -p` stream over those files: the first commit naming it, and the last that REMOVED a line naming it;
  status      drawn | picked | named-only | dropped | never (classify()).
"""
import argparse, collections, gzip, json, os, re, subprocess, sys, time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
PIECES = "data/props/imported_pieces.json"

# What is not a use: registries and records of the models themselves, research, tests, tools, docs.
EXCLUDED_PREFIXES = ("data/things/", "data/props/meshy_kits/", "data/props/prompts/", "data/model_writeups/", "data/imports/",
                     "data/overlays/drafts/", "data/world/readings/", "data/world/discovery/", "data/world/cloud/",
                     "docs/", "tests/", "tools/")
EXCLUDED_FILES = ("data/props/imported_pieces.json", "data/meshy_texture_variants.json", "asset-provenance.json")
CODE_ROOTS = ("src/", "bake/")
DATA_ROOTS = ("data/",)
# Data files that only say which piece a room kind may take: reached only through room building (the usage count).
RULE_FILES = ("data/props/rules.json", "data/props/contents_kinds.json", "data/props/registry.json", "data/props/kit_styles.json",
              "data/overlays/house_census.json")     # FIX.797 H1: the models a rule chose, under the hand layer
# Short names of the systems whose code picks models.
CODE_LABELS = {
    "cave_mouth": "cave mouth knobs", "mouth_frame": "mouth frames", "building_fronts": "tower/gate picks", "cover_plan": "cover plants",
    "side_draw": "side pieces", "town_kit": "town kit", "entrance_models": "entrance models", "desolation": "desolation picks",
    "stair": "stairs", "bridge": "bridges", "mural": "murals",
}

STRING = re.compile(r'"[^"\n]*"|\'[^\'\n]*\'')
TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_\-]*(?:\.(?:glb|gltf|fbx|obj))?")
EXT = re.compile(r"\.(?:glb|gltf|fbx|obj)$")


def is_source(path):
    """Whether a tracked path is read by the game or the bake as models are picked (not a registry or a record)."""
    if path.startswith(EXCLUDED_PREFIXES) or path in EXCLUDED_FILES or os.path.basename(path) == "asset-provenance.json":
        return False
    if path.startswith(CODE_ROOTS):
        return path.endswith((".gd", ".py"))
    if path.startswith(DATA_ROOTS):
        return path.endswith((".json", ".json.gz"))
    return False


def lookup_of(pieces):
    """lower-case token -> piece name, for the piece name, the .glb basename and the basename without extension."""
    out = {}
    for name, row in pieces.items():
        base = os.path.basename(str(row.get("path", "")))
        for key in (name, base, EXT.sub("", base)):
            if key:
                out.setdefault(key.lower(), name)
    return out


def line_names(line, lookup):
    """The pieces a line names inside its quoted strings (a full-line comment names nothing)."""
    s = line.lstrip()
    if s.startswith(("#", "//")):
        return set()
    out = set()
    for q in STRING.findall(line):
        for tok in TOKEN.findall(q):
            low = tok.lower()
            name = lookup.get(low) or lookup.get(EXT.sub("", low))
            if name:
                out.add(name)
    return out


def text_names(text, lookup):
    out = collections.Counter()
    for line in text.splitlines():
        for n in line_names(line, lookup):
            out[n] += 1
    return out


def code_label(path):
    stem = os.path.splitext(os.path.basename(path))[0]
    for key, label in CODE_LABELS.items():
        if key in stem:
            return label
    return "code " + stem


def json_label(path, trail):
    stem = os.path.basename(path).replace(".json.gz", "").replace(".json", "")
    keys = [k for k in trail if isinstance(k, str)]
    if stem == "layout_hand":
        return "hand line " + ":".join(keys[:2])
    if path in RULE_FILES:
        return "rules kind " + (keys[1] if len(keys) > 1 and keys[0] == "kinds" else stem)
    if path.startswith("data/world/"):
        return "baked " + stem
    return stem + (":" + keys[0] if keys else "")


def names_of(text, lookup):
    found = (lookup.get(t) or lookup.get(EXT.sub("", t)) for t in map(str.lower, TOKEN.findall(text)))
    return [n for n in found if n]


def walk_json(node, path, lookup, out, trail=(), named=None):
    """Every string (key or value) of a parsed JSON that is a name: out[label] counts. `named` holds the names each text of this walk gave."""
    named = {} if named is None else named
    if isinstance(node, dict):
        for k, v in node.items():
            names = named.get((k,))
            if names is None:
                names = named[(k,)] = {lookup[t.lower()] for t in TOKEN.findall(k) if t.lower() in lookup}
            for n in names:
                out[(n, json_label(path, trail + (k,)))] += 1
            kind = type(v)
            if kind is str:
                names = named.get(v)
                if names is None:
                    names = named[v] = names_of(v, lookup)
                for n in names:
                    out[(n, json_label(path, trail + (k,) if len(trail) < 2 else trail))] += 1
            elif (kind is dict or kind is list) and v:
                walk_json(v, path, lookup, out, trail + (k,) if len(trail) < 2 else trail, named)
    elif isinstance(node, list):
        if set(map(type, node)).isdisjoint((str, dict, list)):
            return
        for v in node:
            kind = type(v)
            if kind is str:
                names = named.get(v)
                if names is None:
                    names = named[v] = names_of(v, lookup)
                for n in names:
                    out[(n, json_label(path, trail))] += 1
            elif kind is dict or kind is list:
                walk_json(v, path, lookup, out, trail, named)
    elif isinstance(node, str):
        for n in names_of(node, lookup):
            out[(n, json_label(path, trail))] += 1


def kind_of(path):
    """code | rule | baked | hand | data: how a naming file places a model."""
    if path.startswith(CODE_ROOTS):
        return "code"
    if path in RULE_FILES:
        return "rule"
    if path.startswith("data/world/"):
        return "baked"
    if path.startswith("data/overlays/"):
        return "hand"
    return "data"


def tracked_sources():
    files = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\0")
    return [f for f in files if f and is_source(f)]


def scan_current(lookup, paths, root=ROOT):
    """picks[name] = {label: {"kind": k, "n": count}}"""
    picks = collections.defaultdict(dict)

    def add(name, label, kind, n):
        e = picks[name].setdefault(label, {"kind": kind, "n": 0})
        e["n"] += n
    for p in paths:
        full = os.path.join(root, p)
        try:
            if p.endswith(".gz"):
                raw = gzip.open(full, "rt", encoding="utf-8").read()
            else:
                raw = open(full, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        kind = kind_of(p)
        if p.endswith((".json", ".json.gz")):
            try:
                doc = json.loads(raw)
            except ValueError:
                continue
            found = collections.Counter()
            walk_json(doc, p, lookup, found)
            for (name, label), n in found.items():
                add(name, label, kind, n)
        else:
            label = code_label(p)
            for name, n in text_names(raw, lookup).items():
                add(name, label, kind, n)
    return picks


def scan_history(lookup, since=None, root=ROOT):
    """One `git log -p` stream (newest first). history[name] = {"first": commit, "removed": commit}: first = the oldest commit adding a
    line that names it, removed = the newest commit removing one without adding it back in the same file (a plain edit is no removal)."""
    cmd = ["git", "log", "-p", "-U0", "--no-color", "--no-renames", "--format=@@C%H|%cs|%s", "--", "src", "bake", "data"]
    proc = subprocess.Popen(cmd, cwd=root, stdout=subprocess.PIPE, text=True, encoding="utf-8", errors="replace", bufsize=1 << 20)
    hist = {}
    commit = None
    state = {"file": None, "add": set(), "rem": set()}

    def flush():
        if commit and state["file"]:
            for n in state["rem"] - state["add"]:
                hist.setdefault(n, {}).setdefault("removed", commit)
            for n in state["add"]:
                hist.setdefault(n, {})["first"] = commit      # newest first: the last write is the oldest add
        state["add"], state["rem"] = set(), set()

    skip = False
    for line in proc.stdout:
        if line.startswith("@@C"):
            flush()
            sha, date, subject = line[3:].rstrip("\n").split("|", 2)
            commit = {"sha": sha, "date": date, "subject": subject}
            state["file"] = None
            skip = True
        elif line.startswith("diff --git "):
            flush()
            path = line.rstrip("\n").split(" b/", 1)[-1]
            state["file"] = path
            skip = not is_source(path) or path.endswith(".gz")
        elif skip or line.startswith(("+++", "---")):
            continue
        elif line[:1] == "+":
            state["add"] |= line_names(line[1:], lookup)
        elif line[:1] == "-":
            state["rem"] |= line_names(line[1:], lookup)
    flush()
    proc.wait()
    return hist


def added_up(parts):
    """The parts of one map's usage as one: rooms and counts add; the entrances and the spaces' models are the same in every part."""
    total = parts[0]
    for part in parts[1:]:
        total["rooms"] += part["rooms"]
        for table in ("pieces", "cave", "ways", "files", "kinds"):
            for name, row in part[table].items():
                have = total[table].setdefault(name, {"rooms": 0, "count": 0})
                have["rooms"] += row["rooms"]
                have["count"] += row["count"]
        for kit, rooms in part["wall_kits"].items():
            total["wall_kits"][kit] = total["wall_kits"].get(kit, 0) + rooms
    return total


def rooms_of(name, row, usage):
    base = os.path.basename(str(row.get("path", "")))
    n = int(usage.get("pieces", {}).get(name, {}).get("rooms", 0))
    n += int(usage.get("ways", {}).get(name, {}).get("rooms", 0)) if isinstance(usage.get("ways", {}).get(name), dict) else 0
    for path, v in usage.get("files", {}).items():
        if os.path.basename(path) == base:
            n += int(v.get("rooms", 0)) if isinstance(v, dict) else 0
    for path, v in usage.get("space_models", {}).items():
        if os.path.basename(path) == base:
            n += len(v)
    for t in usage.get("towns", []):
        if isinstance(t, dict) and os.path.basename(str(t.get("model", ""))) == base:
            n += 1
    return n


def classify(rooms, picks, history):
    """The status. picks: {label: {"kind": code|rule|baked|hand|data, "n": int}}; history: {"first": c, "removed": c} (either may be missing).
    drawn: rooms draw it. picked: baked data or a hand line places it, or a system's own code or pick list names it.
    named-only: only a rule or kind file names it (a name in a rule no room reaches is dead). dropped: named no more, was before.
    never: never named in a game or bake file."""
    if rooms > 0:
        return "drawn"
    kinds = {v["kind"] for v in picks.values()}
    if kinds & {"baked", "hand", "code", "data"}:
        return "picked"
    if kinds:
        return "named-only"
    if history.get("first") or history.get("removed"):
        return "dropped"
    return "never"


def build(pieces, usage, picks, hist):
    out = {}
    for name, row in sorted(pieces.items()):
        mine = picks.get(name, {})
        baked = sum(v["n"] for v in mine.values() if v["kind"] == "baked")
        h = hist.get(name, {})
        rooms = rooms_of(name, row, usage)
        status = classify(rooms, mine, h)
        history = {"first_named": h.get("first"), "last_removed": h.get("removed") if status in ("dropped",) or not mine else None}
        out[name] = {"rooms": rooms, "picked_by": sorted(mine) if len(mine) <= 12 else sorted(mine)[:12] + ["+%d more" % (len(mine) - 12)],
                     "baked_count": baked, "history": history, "status": status,
                     "kit": row.get("kit", "")}
    return out


def markdown(census, date=""):
    counts = collections.Counter(v["status"] for v in census.values())
    lines = ["# Model census %s" % date, "",
             "Pieces of data/props/imported_pieces.json: %d. " % len(census) +
             ", ".join("%s %d" % (k, counts[k]) for k in ("drawn", "picked", "named-only", "dropped", "never")) + ".", "",
             "- drawn: room building draws it (usage count). picked: baked data or a hand line places it, or a system's own code or pick list names it.",
             "- named-only: only a rules kind names it. dropped: no longer named, was before (history). never: never named in game or bake files.", ""]
    dropped = [(v["history"]["last_removed"] or v["history"]["first_named"], n, v) for n, v in census.items() if v["status"] == "dropped"]
    dropped.sort(key=lambda t: (t[0] or {}).get("date", ""), reverse=True)
    lines += ["## Dropped (newest removal first)", ""]
    for c, n, v in dropped:
        lines.append("- `%s` (%s): %s %s %s" % (n, v["kit"], (c or {}).get("date", "?"), (c or {}).get("sha", "")[:9], (c or {}).get("subject", "")))
    for status in ("named-only", "picked"):
        lines += ["", "## %s (kit: count)" % status.capitalize(), ""]
        by = collections.Counter(v["kit"] for v in census.values() if v["status"] == status)
        lines.append(", ".join("%s %d" % kv for kv in sorted(by.items())))
    lines += ["", "## Never (by kit)", ""]
    by = collections.Counter(v["kit"] for v in census.values() if v["status"] == "never")
    lines.append(", ".join("%s %d" % kv for kv in sorted(by.items())))
    return "\n".join(lines) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--usage", required=True, action="append")
    ap.add_argument("--out", default="model-census.json")
    ap.add_argument("--md", default="")
    ap.add_argument("--no-history", action="store_true")
    a = ap.parse_args()
    pieces = json.load(open(os.path.join(ROOT, PIECES)))["pieces"]
    usage = added_up([json.load(open(path, encoding="utf-8")) for path in a.usage])
    lookup = lookup_of(pieces)
    t = time.time()
    picks = scan_current(lookup, tracked_sources())
    print("scanned files in %.0fs" % (time.time() - t), file=sys.stderr)
    hist = {} if a.no_history else scan_history(lookup)
    print("history in %.0fs" % (time.time() - t), file=sys.stderr)
    census = build(pieces, usage, picks, hist)
    json.dump(census, open(a.out, "w"), indent=1, sort_keys=True)
    md = markdown(census, time.strftime("%Y-%m-%d"))
    if a.md:
        open(a.md, "w").write(md)
    print(md.split("\n")[2])


if __name__ == "__main__":
    main()
