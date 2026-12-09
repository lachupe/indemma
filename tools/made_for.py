#!/usr/bin/env python3
"""Made for (FEAT.507, ADR 0254): the one table that binds a mob or a group of mobs to the model made for it.

    python3 tools/made_for.py check        the gate's check (exit 1 on a problem, 75 with no store to read the release)
    python3 tools/made_for.py show [WORD]  the bindings, or those whose model, mob or notable contains WORD
    python3 tools/made_for.py bind MODEL [--mob KEY ...] [--notable KEY ...] [--said WORDS] [--said-on DATE]
            [--pack ID] [--request THING] [--record "SOURCE: QUOTE"]
                                           a line in data/mobs/made_for.json (tools/images/tripo_install.py body and pin
                                           call it); --record cites the history that names the mob (the batch block,
                                           the request row), --said holds the user's own words
    python3 tools/made_for.py name KEY     the file stem a model made for KEY gets (Swarm_Of_Blow_Flies)

The table, data/mobs/made_for.json: `bindings` (model, mobs, notables, on, pack, request, said, said_on, record) and `waiting`
(models made for a mob that no line binds yet, with a guess, for the user; `more`: true for a bound model that waits
for further mobs not met yet). The game (src/runtime/data/made_for.gd) draws a
bound mob with its model before any hand choice, notable, name match, archetype or zone model.

check fails on:
  - a key bound twice, a mob key data/mobs/mobs.json lacks, a notable key data/mobs/notables.json lacks;
  - a bound model that the library lacks or that is not in the release set (the release would draw the generic body);
  - a model also named for a bound key elsewhere: a hand entry's `model` in mobs.json or a bound notable's `models`
    in notables.json or a copy in its form (NOTABLE_COPIES: the demo studio's proposals) (two writers of one fact);
  - a shadow: a notable name that is a mob key whose drawn model (its binding, else its hand entry's) differs from the
    notable's binding, or a bound mob key that a notable with another model names (the hand entry wins in play);
  - a model the user made for a mob (a pack whose provenance author says "made by the user") that neither a binding nor
    `waiting` holds;
  - a waiting model that is also bound, unless its waiting line says `more`: true (more mobs to bind when met).
The Godot smoke tests/made_for_smoke.gd builds each bound mob's figure through RoomOccupants and checks the model.
"""
import argparse
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
TABLE = "data/mobs/made_for.json"
MOBS = "data/mobs/mobs.json"
NOTABLES = "data/mobs/notables.json"
NOTABLE_COPIES = ("data/demo/smob_proposals.json",)
PROVENANCE = "data/asset-provenance.json"
RES = "res://"
MADE_BY_USER = "made by the user"


def load(root, rel):
    with open(os.path.join(root, rel), encoding="utf-8") as f:
        return json.load(f)


def name_key(name):
    """MobDatabase.key_of() for a plain name: lower case, no leading article."""
    return re.sub(r"^(a|an|the)\s+", "", name.strip().lower())


def notable_copies(root):
    """{path: notables} of every table in notables.json's form besides it."""
    return {rel: load(root, rel)["notables"] for rel in NOTABLE_COPIES}


def made_by_user(root):
    """{res path: pack id} of every model of a pack the user made per mob (its provenance author says so)."""
    out = {}
    for p in load(root, PROVENANCE).get("packs", []):
        if str(p.get("author", "")).startswith(MADE_BY_USER):
            for f in p.get("files", []):
                if f.get("path", "").endswith((".glb", ".gltf", ".fbx")):
                    out[RES + f["path"]] = p["id"]
    return out


def table_problems(root, table, mobs, notables, made, released, copies=None):
    """The check's failures, as text lines. `released`: set of checkout paths the release holds, or None (not checked)."""
    fails = []
    by_mob, by_notable = {}, {}
    for b in table.get("bindings", []):
        model = b.get("model", "")
        if not model.startswith(RES):
            fails.append("%s: a model is a res:// path" % model)
            continue
        rel = model[len(RES):]
        if released is not None and rel not in released:
            fails.append("%s: bound (made for %s), but not in the release set (data/release/*.txt): the release would "
                         "draw the generic body" % (rel, ", ".join(b.get("mobs", []) + b.get("notables", []))[:120]))
        if not b.get("mobs") and not b.get("notables"):
            fails.append("%s: a binding with no mob and no notable (move it to waiting)" % rel)
        for k in b.get("mobs", []):
            if k in by_mob:
                fails.append("mob %r bound twice: %s and %s" % (k, by_mob[k], model))
            by_mob[k] = model
            if k not in mobs:
                fails.append("mob %r (bound to %s): no such key in %s" % (k, rel, MOBS))
            elif isinstance(mobs[k].get("model"), dict) and mobs[k]["model"].get("model"):
                fails.append("mob %r: %s names a model (%s) for a mob bound to %s: one writer (drop it there)" % (
                    k, MOBS, mobs[k]["model"]["model"], rel))
        for k in b.get("notables", []):
            if k in by_notable:
                fails.append("notable %r bound twice: %s and %s" % (k, by_notable[k], model))
            by_notable[k] = model
            if k not in notables:
                fails.append("notable %r (bound to %s): no such key in %s" % (k, rel, NOTABLES))
            elif notables[k].get("models"):
                fails.append("notable %r: %s names models %s for a notable bound to %s: one writer (drop them there)" % (
                    k, NOTABLES, notables[k]["models"], rel))
    for rel_copy, rows in sorted((copies or {}).items()):
        for k, e in sorted(rows.items()):
            if k in by_notable and e.get("models"):
                fails.append("notable %r: %s names models %s for a notable bound to %s: one writer (drop them there)" % (
                    k, rel_copy, e["models"], by_notable[k][len(RES):]))
    # Shadows: what play draws for a name a notable gives, against the notable's own model.
    for nk, e in sorted(notables.items()):
        own = by_notable.get(nk) or (e.get("models") or [""])[0]
        if not own:
            continue
        for name in e.get("names", []):
            k = name_key(name)
            if k not in mobs:
                continue
            hand = mobs[k].get("model") if isinstance(mobs[k].get("model"), dict) else None
            # A hand entry with no model still comes before the notable in play: the catalogue's body for its archetype.
            drawn = by_mob.get(k) or (hand or {}).get("model", "") or ("the catalogue's body" if hand else "")
            if drawn and drawn != own and (nk in by_notable or k in by_mob):
                fails.append("shadow: notable %r names %r, drawn with %s (the mob's %s), not its %s: one of the two "
                             "goes" % (nk, k, drawn.split("/")[-1], "binding" if k in by_mob else "hand entry",
                                      own.split("/")[-1]))
    # A bound room line that a notable's name opens ("A black alder looms ..."): the line's binding draws the mob in play
    # (MobDatabase.assignment() before the notables' hook), so the notable's own model never shows for it.
    for k, model in sorted(by_mob.items()):
        if not k.startswith("line:"):
            continue
        subject = name_key(k[len("line:"):])
        for nk, e in sorted(notables.items()):
            own = by_notable.get(nk) or (e.get("models") or [""])[0]
            if not own or own == model:
                continue
            for name in e.get("names", []):
                n = name_key(name)
                if n and (subject == n or subject.startswith(n + " ") or subject.startswith(n + ",")):
                    fails.append("shadow: notable %r (%s) names %r, whose room line %r is bound to %s: one of the two "
                                 "goes" % (nk, own.split("/")[-1], n, k, model.split("/")[-1]))
    # A bound model may also wait for mobs not met yet (`more`: true, the hill trolls of the mountain troll's body).
    waiting = {w.get("model", "") for w in table.get("waiting", [])}
    bound = {b.get("model", "") for b in table.get("bindings", [])}
    more = {w.get("model", "") for w in table.get("waiting", []) if w.get("more")}
    for m in sorted((waiting - more) & bound):
        fails.append("%s: both bound and waiting (a bound model waiting for more mobs says \"more\": true)" % m)
    for m, pack in sorted(made.items()):
        if m not in bound and m not in waiting:
            fails.append("%s: made by the user for a mob (%s), but no binding uses it and it is not waiting: bind it "
                         "(tools/made_for.py bind) or list it under waiting for the user" % (m[len(RES):], pack))
    return fails


def released_files(root):
    """Every checkout path the release holds, or None without a store checkout (no verdict on the release then)."""
    try:
        import store_check
        if not os.path.isdir(store_check.store_paths.store_repo()):
            return None
        out = set()
        for files in store_check.release_set_files(root).values():
            out |= files
        return out
    except Exception as err:  # no store record here
        print("made_for check: release set unreadable: %s" % err, file=sys.stderr)
        return None


def cmd_check(a):
    root = a.root
    table = load(root, TABLE)
    mobs = load(root, MOBS)["mobs"]
    notables = load(root, NOTABLES)["notables"]
    released = released_files(root)
    fails = table_problems(root, table, mobs, notables, made_by_user(root), released, notable_copies(root))
    n_mobs = sum(len(b.get("mobs", [])) for b in table.get("bindings", []))
    n_not = sum(len(b.get("notables", [])) for b in table.get("bindings", []))
    for f in fails:
        print("FAIL " + f)
    print("made_for check: %d models bound to %d mobs and %d notables, %d waiting for the user, %d problems%s" % (
        len(table.get("bindings", [])), n_mobs, n_not, len(table.get("waiting", [])), len(fails),
        "" if released is not None else " (release set not read: no store checkout)"))
    if fails:
        return 1
    return 0 if released is not None else 75


def cmd_show(a):
    table = load(a.root, TABLE)
    word = (a.word or "").lower()
    for b in table.get("bindings", []):
        text = json.dumps(b, ensure_ascii=False)
        if word in text.lower():
            print("%s -> %s" % (b["model"].split("/")[-1], ", ".join(b.get("mobs", []) + ["notable " + n for n in b.get("notables", [])])))
    for w in table.get("waiting", []):
        if word in json.dumps(w, ensure_ascii=False).lower():
            print("WAITING %s (guess %s)" % (w["model"].split("/")[-1], w.get("guess", "")))
    return 0


def bind(root, model, mobs=(), notables=(), said="", said_on="", pack="", on="", request="", record=""):
    """Add (or extend) the binding of `model`; a key bound elsewhere moves here; a waiting line for it goes."""
    path = os.path.join(root, TABLE)
    table = load(root, TABLE)
    if not model.startswith(RES):
        model = RES + model
    for b in table["bindings"]:
        for field, keys in (("mobs", mobs), ("notables", notables)):
            if b["model"] != model:
                b[field] = [k for k in b.get(field, []) if k not in keys]
                if not b[field]:
                    b.pop(field)
    table["bindings"] = [b for b in table["bindings"] if b.get("mobs") or b.get("notables") or b["model"] == model]
    mine = next((b for b in table["bindings"] if b["model"] == model), None)
    if mine is None:
        mine = {"model": model, "on": on or datetime.date.today().isoformat()}
        if pack:
            mine["pack"] = pack
        table["bindings"].append(mine)
    for field, keys in (("mobs", mobs), ("notables", notables)):
        if keys:
            mine[field] = sorted(set(mine.get(field, [])) | set(keys))
    if pack and not mine.get("pack"):
        mine["pack"] = pack
    if request and not mine.get("request"):
        mine["request"] = request
    if said:
        mine["said"] = said
        mine["said_on"] = said_on or datetime.date.today().isoformat()
    if record and record not in mine.get("record", []):
        mine["record"] = mine.get("record", []) + [record]
    table["bindings"].sort(key=lambda b: b["model"])
    table["waiting"] = [w for w in table.get("waiting", []) if w.get("model") != model or w.get("more")]
    with open(path, "w", encoding="utf-8") as f:
        f.write(json.dumps(table, indent=1, ensure_ascii=False) + "\n")
    return mine


def cmd_bind(a):
    b = bind(a.root, a.model, a.mob or (), a.notable or (), a.said or "", a.said_on or "", a.pack or "",
             request=a.request or "", record=a.record or "")
    print(json.dumps(b, ensure_ascii=False))
    return 0


# Words a file name leaves out: the article and joining words carry nothing a reader looks for.
NAME_SKIP = {"a", "an", "the"}
NAME_WORDS = 5


def model_name(key, avoid=()):
    """The file stem for a model made for mob or notable KEY (FEAT.507): its words in title case joined by `_`, ASCII
    only, the article dropped, at most NAME_WORDS words (a room line's subject is its first words). "swarm of
    blow-flies" -> Swarm_Of_Blow_Flies, "line:a partridge attempts to hide ..." -> Partridge_Attempts_To_Hide_In,
    "maranwë" -> Maranwe. A word in `avoid` (an archetype's pool words, data/creature_catalogue.json) is fused with the
    word before it, "grey wolf" -> Greywolf, since the catalogue's scan pools a model by the words of its file name
    (CreatureCatalogue.tokens_of(): `_` and a lower-to-upper step split words) and a made-for body must not turn up on
    other mobs; a name that is one pool word alone gives "" (the caller asks for --pool or a NAME)."""
    import unicodedata
    text = key[len("line:"):] if key.startswith("line:") else key
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    words = [w for w in re.split(r"[^A-Za-z0-9]+", text.lower()) if w]
    while words and words[0] in NAME_SKIP:
        words.pop(0)
    words = words[:NAME_WORDS]
    avoid = {str(w).lower() for w in avoid}
    parts = []
    for w in words:
        if w in avoid:
            if not parts:
                if len(words) == 1:
                    return ""
                parts.append(w.capitalize())
                continue
            parts[-1] += w
        elif parts and parts[-1].lower() in avoid:
            parts[-1] += w
        else:
            parts.append(w.capitalize())
    return "_".join(parts)


def cmd_name(a):
    print(model_name(a.key))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=ROOT, help=argparse.SUPPRESS)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    s = sub.add_parser("show")
    s.add_argument("word", nargs="?", default="")
    b = sub.add_parser("bind")
    b.add_argument("model")
    b.add_argument("--mob", action="append")
    b.add_argument("--notable", action="append")
    b.add_argument("--said")
    b.add_argument("--said-on")
    b.add_argument("--pack", help="the provenance pack id (data/asset-provenance.json), for a new line")
    b.add_argument("--request", help="the request row's thing id (docs/model-requests.md), for a new line")
    b.add_argument("--record", help="the history naming the mob: 'SOURCE: QUOTE' (kept as a list)")
    n = sub.add_parser("name")
    n.add_argument("key")
    a = ap.parse_args(argv)
    return {"check": cmd_check, "show": cmd_show, "bind": cmd_bind, "name": cmd_name}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
