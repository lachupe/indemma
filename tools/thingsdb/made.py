"""The inventory of everything generated (FEAT.746, ADR 0540): what each made model shows, its one state and what uses it,
worked out from the records that own those facts, never kept as a list of its own.

    tools/assets.py made    inventory (a): every generation job and picture, one state each
    tools/assets.py used    inventory (b): every model file the game uses, and what draws it
    tools/assets.py find    the search over both

Where each fact comes from:
  the jobs         keep/meshy, keep/tripo, keep/tripo-studio, keep/hi3d (scan_keep()): a folder with a tasks.jsonl or a model;
                   a Tripo Studio batch with a finished/ folder counts each GLB in it
  what it shows    the thing record's model row (`shows`, `names`, tools/thingsdb/core.py) or a piece's `what`
                   (data/props/imported_pieces.json)
  its files        the record's `installed`, a kit catalogue's `source_file` (data/props/meshy_kits), the texture tiers' `source`
                   (data/character_texture_tiers.json), a provenance file row's `source`
  used or not      the asset census (tools/asset_census.py): `used` is a chain from the game's code or data to the file
  which mobs       data/mobs/made_for.json, a hand entry of mobs.json or notables.json, or the archetype pool that picks it
  weapons          data/weapons.json `sources`, whose `from` names the job and ends with what the weapon is
  pictures         data/images/library.json, the picture files of keep/images and of the Tripo Studio batches (the views of one figure count once)

States (one each, the first that holds):
  used             a file made from it is reached by the game
  installed        a file made from it is in the library or the release (the row says which), and nothing draws it: a table that
                   only lists models (asset_list.CATALOGUE_FILES) is no use
  rejected         the record rejects it, a kit catalogue retired it, it lies in a rejected/ folder, or no model came back
  deleted          its files are gone from keep/ by the user's word; the record says when and why
  earlier          the record names a better take (`take_of`), or another take of the same record is the installed one
  kept             recorded, good or not judged, never installed
  picture          a picture no model was made from
  unrecorded       no record names it
"""
from __future__ import annotations

import collections
import glob
import hashlib
import json
import os
import re
import subprocess

import asset_list
import plain_words

from bake.shared import paths
from thingsdb import core

STORES = tuple(s.rstrip("/") for s in core.STORES)
STATES = ("used", "installed", "kept", "earlier", "rejected", "deleted", "picture", "unrecorded")
STATE_WORDS = {"used": "used in the game", "installed": "installed, drawn by nothing", "unknown": "installed, use not known on this machine", "kept": "kept, not installed",
               "earlier": "earlier take or duplicate", "rejected": "rejected or broken", "deleted": "deleted from keep/", "picture": "picture, never a model",
               "unrecorded": "unrecorded"}
MODEL_FILES = (".glb", ".gltf", ".fbx", ".obj")
JOB_FILES = (*MODEL_FILES, ".zip")
PICTURE_FILES = (".png", ".jpg", ".jpeg", ".webp")
PICTURE_STEPS = {"image", "image2image"}
NOT_JOBS = {"rejected", "tools", "scripts", "raw", "finished", "superseded", "pictures", "installed", "models", "split", "repair"}
BODIES = ("assets/creatures/meshy/", "assets/creatures/tripo/")
RENDER = "render"
WORKING = {".thumbs", "raw", "up", "views", "_inbox", "tripo-input", "first-tries"}
VIEW = re.compile(r"(-(front|back|left|right|head|fronthead)\d*(-grey|-asdrawn)?|-take\d+)+$")
DERIVED = re.compile(r"(_LOD\d+|_Lod|_Far|_Leaves|_Leaned|_Fallen|_Broken)$")
RES = "res://"
PIECES = "data/props/imported_pieces.json"
KITS = "data/props/meshy_kits/*.json"
TIERS = "data/character_texture_tiers.json"
PROVENANCE = "data/asset-provenance.json"
WEAPONS = "data/weapons.json"
LIBRARY = "data/images/library.json"
CATALOGUE = "data/creature_catalogue.json"
MADE_FOR = "data/mobs/made_for.json"
MOBS = "data/mobs/mobs.json"
NOTABLES = "data/mobs/notables.json"


def read(root, rel, default=None):
    try:
        with open(os.path.join(root, rel), encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return {} if default is None else default


def bare(path):
    return path[len(RES):] if path.startswith(RES) else path


def is_body(asset):
    return asset.startswith(BODIES) and asset.endswith(MODEL_FILES) and "/low/" not in asset



def tasks_of(folder):
    out = []
    try:
        with open(os.path.join(folder, "tasks.jsonl"), encoding="utf-8") as handle:
            for line in handle:
                try:
                    out.append(json.loads(line))
                except ValueError:
                    continue
    except OSError:
        pass
    return out


def files_under(folder):
    return [os.path.join(where, name) for where, _dirs, names in os.walk(folder) for name in names]


def plain_stem(path):
    """A model file's name without its extension and its working suffix: barn.raw.glb is the raw take of barn.glb."""
    return re.sub(r"(\.raw|\.cut-for-parts|_double|-raw)$", "", os.path.splitext(os.path.basename(path))[0])


def beside(whole):
    """The pictures that belong to a model file that is a job by itself: its own name in theirs, or its code before a dash."""
    folder, stem = os.path.dirname(whole), plain_stem(whole)
    near = [n for n in glob.glob(os.path.join(glob.escape(folder), "*")) if stem in os.path.basename(n)]
    near += glob.glob(os.path.join(glob.escape(os.path.dirname(folder)), "pictures", glob.escape(stem) + "-*"))
    return near


def job_row(keep, store, path):
    whole = os.path.join(keep, path)
    single = os.path.isfile(whole)
    names = [whole, *beside(whole)] if single else files_under(whole)
    tasks = [] if single else tasks_of(whole)
    steps = {str(t.get("step")) for t in tasks}
    models = [n for n in names if n.lower().endswith(JOB_FILES)]
    if not models and (not steps or steps <= PICTURE_STEPS):
        return None
    pictures = sorted({os.path.relpath(n, keep) for n in names if n.lower().endswith(PICTURE_FILES)})
    sent = [str(v) for t in tasks for v in (t.get("sent") or {}).values() if isinstance(v, str) and v.lower().endswith(PICTURE_FILES)]
    words = " ".join(str((t.get("sent") or {}).get(k, "")) for t in tasks for k in ("prompt", "texture_prompt"))
    return {"source": path, "tool": "meshy-page" if store == "meshy" and not tasks else store, "models": len(models),
            "pictures": pictures, "tasks": [str(t.get("id") or t.get("task_id")) for t in tasks if t.get("id") or t.get("task_id")],
            "at": str(tasks[0].get("at", ""))[:10] if tasks else "", "sent": sent, "words": words.strip()}


def job_paths(folder):
    """The jobs under one folder of a store: itself when it holds one job, the folders below that hold one, or, for a folder of
    loose downloads, each model file (its finished take before its raw one)."""
    def holds(names):
        return "tasks.jsonl" in names or "model.glb" in names
    names = os.listdir(folder)
    if holds(names):
        return [folder]
    below = sorted(where for where, _dirs, inside in os.walk(folder) if holds(inside))
    if below:
        return below
    loose = {}
    for name in sorted(names, key=lambda n: (plain_stem(n) != os.path.splitext(n)[0], n)):
        if name.endswith(".glb"):
            loose.setdefault(plain_stem(name), os.path.join(folder, name))
    if len(loose) > 1 and "download.glb" not in names and os.path.basename(os.path.dirname(folder)) == "meshy":
        return sorted(loose.values())
    parts = [os.path.join(folder, n) for n in sorted(names) if os.path.isdir(os.path.join(folder, n)) and not n.startswith("_")]
    parts = [p for p in parts if os.path.basename(p) not in NOT_JOBS and any(f.lower().endswith(JOB_FILES) for f in files_under(p))]
    return [folder] if loose or not parts else parts


def loose_files(top):
    """The first model of each of the oldest jobs, which lie in a store's own folder and not in one per job: soldier2.glb, not
    its soldier2_rigged.glb."""
    names = sorted(n for n in os.listdir(top) if n.endswith(".glb"))
    stems = [n[:-4] for n in names]
    return [os.path.join(top, n + ".glb") for n in stems if not n.startswith("finished-") and not any(n.startswith(o + "_") for o in stems)]


def other_takes(folder):
    """The downloads of a batch no finished body came from: each zip of _inbox/ is one generated body, and of those with one
    code (C31, C31b) the last is the one that was finished."""
    def code(name):
        return re.sub(r"^tc\d+[a-z]?-", "", os.path.splitext(name)[0]).split("-")[0].lower()
    done = {re.sub(r"[a-z]$", "", code(n)) for n in os.listdir(os.path.join(folder, "finished")) if n.endswith(".glb")}
    inbox = os.path.join(folder, "_inbox")
    zips = collections.defaultdict(list)
    for name in sorted(os.listdir(inbox), key=lambda n: (code(n), n)) if os.path.isdir(inbox) else ():
        if name.lower().endswith(".zip"):
            zips[re.sub(r"[a-z]$", "", code(name))].append(os.path.join(inbox, name))
    return [path for key, group in sorted(zips.items()) for path in (group[:-1] if key in done else group)]


def scan_keep(keep):
    """[job row] of every generation job in keep/, by source path."""
    found = []
    for store in STORES:
        top = os.path.join(keep, store)
        found += [(store, f) for f in (loose_files(top) if os.path.isdir(top) else ())]
        for name in sorted(os.listdir(top)) if os.path.isdir(top) else ():
            folder = os.path.join(top, name)
            if not os.path.isdir(folder) or name == "tools":
                continue
            if store != "tripo-studio":
                found += [(store, f) for f in job_paths(folder)]
            elif os.path.isdir(os.path.join(folder, "finished")):
                found += [(store, f) for f in sorted(glob.glob(os.path.join(glob.escape(folder), "finished", "*.glb")))]
                found += [(store, f) for f in other_takes(folder)]
            else:
                found += [(store, os.path.join(folder, n)) for n in sorted(os.listdir(folder))
                          if os.path.isdir(os.path.join(folder, n)) and n not in NOT_JOBS and not n.startswith(("_", "installed-"))]
    rows = (job_row(keep, store, os.path.relpath(path, keep)) for store, path in found)
    return [r for r in rows if r]



def retired_words(item):
    """Why a kit's piece was taken out of the game, in the catalogue's words; '' for a piece that is in."""
    target = item.get("target")
    return str(target.get("none") or "") if item.get("skip") and isinstance(target, dict) else ""


class Links:
    """What the committed records say of each source path and each installed file."""

    def __init__(self, root, sources, tasks):
        self.root = root
        self.sources = set(sources)
        self.by_plain = {s: s for s in sources}
        self.by_plain.update({os.path.join(os.path.dirname(s), plain_stem(s)): s for s in sources if s.endswith(".glb")})
        self.tasks = tasks
        self.rows = collections.defaultdict(list)
        self.assets = collections.defaultdict(set)
        self.asset_rows = {}
        self.asset_source = {}
        self.named = collections.defaultdict(set)
        self.folders = {}
        self.retired = {}
        self.pieces = read(root, PIECES).get("pieces", {})
        self.piece_of = {bare(str(p.get("path", ""))): key for key, p in self.pieces.items()}
        self.records = core.records(root=os.path.join(root, "data", "things"))
        self.read_records()
        self.read_kits()
        self.read_tiers()
        self.read_provenance()
        self.read_weapons()
        self.read_pieces()

    def resolve(self, ref):
        """The job a record's `job`, `source` or file path means: the path itself or the nearest folder above it that is one."""
        ref = re.sub(r"^(keep|storage)/", "", str(ref or "").strip().strip("/"))
        if not ref:
            return None
        if not self.sources:
            return ref if ref.startswith(tuple(s + "/" for s in STORES)) else None
        for start in (ref, *(store + "/" + ref for store in STORES)):
            path = os.path.join(os.path.dirname(start), plain_stem(start)) if start.endswith(".glb") and start not in self.sources else start
            while "/" in path:
                if path in self.by_plain:
                    return self.by_plain[path]
                path = os.path.dirname(path)
        return self.fitted(ref)

    def fitted(self, ref):
        """The job beside a file cut from its model by hand: great-gates/fitted/gate.glb is great-gates/gate, and
        props/statue-bear-states/fallen.glb is props/statue-bear."""
        parts = os.path.splitext(ref)[0].split("/")
        for store in ("", *(s + "/" for s in STORES)):
            if len(parts) < 3 - bool(store):
                continue
            group = store + "/".join(parts[:-2])
            if group + "/" + parts[-1] in self.sources:
                return group + "/" + parts[-1]
            near = [s for s in self.sources if os.path.dirname(s) == group and parts[-2].startswith(os.path.basename(s) + "-")]
            if near:
                return max(near, key=len)
        return None

    def link(self, source, asset):
        if source and asset:
            self.assets[source].add(asset)
            self.asset_source.setdefault(asset, source)

    def read_records(self):
        for tid, record in self.records.items():
            for row in record.get("models", []):
                asset = core.installed_file(row)
                source = self.resolve(row.get("source")) or self.tasks.get(str(row.get("task"))) or \
                    self.resolve("%s/%s" % (row.get("job"), row.get("file")) if row.get("file") else row.get("job"))
                if asset:
                    self.asset_rows[asset] = (tid, row)
                if source:
                    self.rows[source].append((tid, row))
                    self.link(source, asset)
            for job in record.get("jobs", []):
                source = self.tasks.get(str(job.get("task"))) or self.resolve(job.get("job"))
                if source:
                    self.named[source].add(tid)

    def read_kits(self):
        for path in sorted(glob.glob(os.path.join(self.root, KITS))):
            kit = read(self.root, os.path.relpath(path, self.root))
            for item in (kit.get("items") or {}).values():
                where = item.get("source_file") or kit.get("source_file")
                source = self.resolve(where.get("path") if isinstance(where, dict) else where)
                piece = self.pieces.get(kit.get("piece_prefix", "") + str(item.get("piece", "")))
                asset = bare(str((piece or {}).get("path", ""))) or "%s/%s.glb" % (str(kit.get("dest", "")).rstrip("/"), item.get("name", ""))
                if source:
                    self.named[source].add("kit:" + str(kit.get("kit", "")))
                    self.link(source, asset)
                words = retired_words(item)
                if words:
                    self.retired[asset] = words
                    if source:
                        self.retired.setdefault(source, words)
            whole = kit.get("source_file")
            if whole and kit.get("dest"):
                self.folders[kit["dest"].rstrip("/")] = self.resolve(whole.get("path") if isinstance(whole, dict) else whole)

    def read_tiers(self):
        for model, body in read(self.root, TIERS).get("bodies", {}).items():
            self.link(self.resolve(body.get("source")), bare(model))

    def read_provenance(self):
        for pack in read(self.root, PROVENANCE).get("packs", []):
            for row in pack.get("files", []):
                asset = str(row.get("path", ""))
                if asset.endswith(MODEL_FILES) and "texture_variants" not in asset and asset not in self.asset_source:
                    self.link(self.tasks.get(str(row.get("task_id"))) or self.resolve(row.get("source")), asset)



    def read_weapons(self):
        self.weapons = {}
        for model, row in read(self.root, WEAPONS).get("sources", {}).items():
            told = str(row.get("from", ""))
            place = re.search(r"storage/meshy/([^\s;]+)", told)
            if place:
                self.link(self.resolve("meshy/" + place.group(1)), bare(model))
                last = told.rsplit("; ", 1)[-1]
                self.weapons[bare(model)] = "" if "storage/" in last else last

    def read_pieces(self):
        """A piece no catalogue gives a source: the file its door leaves were cut from, else its name in its kit's own folder."""
        for piece in self.pieces.values():
            asset = bare(str(piece.get("path", "")))
            if asset in self.asset_source or not self.sources:
                continue
            leaves = (piece.get("gem") or {}).get("leaves") if isinstance(piece.get("gem"), dict) else None
            source = self.resolve((leaves or {}).get("source"))
            name = os.path.splitext(os.path.basename(asset))[0].lower().replace("_", "-")
            if not source:
                near = [s for s in self.sources if os.path.dirname(s) == "meshy/" + str(piece.get("kit"))
                        and re.sub(r"^\d+-", "", plain_stem(s)) == name]
                source = near[0] if len(near) == 1 else None
            self.link(source, asset)


def git_line(root, *args):
    try:
        return subprocess.run(["git", "-C", root, *args], capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def read_bytes(path):
    with open(path, "rb") as handle:
        return handle.read()


def current_list(listed, pieces):
    """The asset list without what is no use: a piece only a catalogue names, and one taken out of the pieces since it was built."""
    kept = {name: row for name, row in listed.get("pieces", {}).items() if name in pieces
            and not (row.get("status") == "named" and set(row.get("named_by") or ["?"]) <= asset_list.CATALOGUE_ONLY)}
    return {**listed, "pieces": kept}


def stamp_of(root):
    import asset_census
    listed = asset_census.default_asset_list()
    code = [read_bytes(os.path.join(os.path.dirname(core.__file__), "..", n)) for n in ("asset_census.py", "asset_list.py", "thingsdb/made.py")]
    changed = git_line(root, "diff", "HEAD", "--", "data", "src", "bake", "scenes", ":!data/things")
    parts = [git_line(root, "rev-parse", "HEAD:data", "HEAD:src", "HEAD:bake", "HEAD:scenes"), changed,
             str(os.path.getmtime(listed)) if os.path.exists(listed) else ""]
    return hashlib.sha256("\n".join(parts).encode() + b"".join(code)).hexdigest()


def census_uses(root):
    """({model file: (census status, reason)}, "") of the library's models; a table that lists models without placing them
    (asset_list.CATALOGUE_FILES) is no use of one. Kept beside the scratch files until the data or the
    code changes; ({}, why not) without a store checkout or the asset list a verdict needs."""
    import asset_census
    kept = os.path.join(paths.storage(), "tmp", "made-inventory", "uses-%s.json" % os.path.basename(root))
    stamp = stamp_of(root)
    old = read("", kept)
    if old.get("stamp") == stamp:
        return {k: tuple(v) for k, v in old["files"].items()}, ""
    lacking = asset_census.missing_manifests(root)
    listed = asset_census.default_asset_list()
    if lacking is None or lacking:
        return {}, "no store checkout with the packs data/store.json names (tools/store.sh pull)"
    if not os.path.exists(listed):
        return {}, "no asset list on this machine (tools/asset_list.py build)"
    packs, world, not_in = asset_census.store_packs()
    rows, _notes = asset_census.census_of(root, packs, world, not_in, asset_list=current_list(asset_census.json_of(listed), read(root, PIECES).get("pieces", {})),
                                          library=asset_census.library_files(root), unread=asset_list.CATALOGUE_FILES)
    files = {rel: (row["status"], str(row.get("reason") or "")) for rel, row in rows.items()
             if rel.endswith((*MODEL_FILES, ".tscn")) and "texture_variants" not in rel}
    os.makedirs(os.path.dirname(kept), exist_ok=True)
    with open(kept + ".new", "w", encoding="utf-8") as handle:
        json.dump({"stamp": stamp, "files": files}, handle)
    os.replace(kept + ".new", kept)
    return files, ""


class Drawn:
    """Which mobs a creature body is drawn for."""

    def __init__(self, root):
        self.bound = collections.defaultdict(list)
        taken = set()
        for row in read(root, MADE_FOR).get("bindings", []):
            asset = bare(row["model"])
            self.bound[asset] += row.get("mobs", []) + ["notable " + n for n in row.get("notables", [])]
            taken.update(row.get("mobs", []))
        mobs = read(root, MOBS).get("mobs", {})
        for key, mob in mobs.items():
            hand = mob.get("model") if isinstance(mob.get("model"), dict) else {}
            if hand.get("model"):
                self.bound[bare(hand["model"])].append(key)
                taken.add(key)
        for key, notable in read(root, NOTABLES).get("notables", {}).items():
            for model in notable.get("models") or []:
                self.bound[bare(model)].append("notable " + key)
        self.free = {key: (set(re.findall(r"[a-z'-]+", key.lower())), (mob.get("model") or {}).get("archetype") if isinstance(mob.get("model"), dict) else "")
                     for key, mob in mobs.items() if key not in taken}
        self.archetypes = read(root, CATALOGUE).get("archetypes", {})

    def pool(self, name):
        entry = self.archetypes.get(name) or {}
        words = {str(w).lower() for k in ("names", "plain_names", "weak_names") for w in entry.get(k, [])}
        return sorted(key for key, (said, kind) in self.free.items() if kind == name or (not kind and words & said))

    def of(self, asset, reason=""):
        """(mobs bound to the body, the pool that may pick it, that pool's mobs)."""
        pool = re.search(r"archetype '([^']+)'", reason)
        return sorted(set(self.bound.get(asset, []))), pool.group(1) if pool else "", self.pool(pool.group(1)) if pool else []



def tool_of(asset):
    if asset.startswith("assets/creatures/tripo/") or "/tripo" in asset or "_Tripo" in asset:
        return "tripo-studio"
    if "/hi3d" in asset:
        return "hi3d"
    return "meshy" if "/meshy" in asset or "_Meshy" in asset else ""


def state_of(entry, uses):
    """The one state of an entry: STATES, the first that holds."""
    if any(uses.get(a, ("",))[0] == "used" for a in entry["files"]):
        return "used"
    if entry["retired"]:
        return "rejected"
    if entry["files"]:
        return "installed"
    rows = [row for _tid, row in entry["rows"]]
    if "/rejected/" in entry["source"] or entry["models"] == 0 or (rows and all(r.get("retired") or str(r.get("verdict")).startswith(("rejected", "deleted")) for r in rows)):
        return "rejected"
    if any(r.get("take_of") for r in rows) or entry["replaced"]:
        return "earlier"
    return "kept" if entry["record"] else "unrecorded"


def described(entry, links):
    """Fills what the entry shows, its search names and its picture from the first record that says so."""
    rows = [links.asset_rows[a] for a in entry["files"] if a in links.asset_rows] + entry["rows"]
    pieces = [links.pieces[links.piece_of[a]] for a in entry["files"] if a in links.piece_of]
    for tid, row in rows:
        entry["record"] = entry["record"] or tid
        for key in ("shows", "names", "picture", "why", "note"):
            entry[key] = entry[key] or row.get(key) or entry[key]
        entry["why"] = entry["why"] or row.get("deleted", "")
    whats = list(dict.fromkeys(str(p.get("what", "")) for p in pieces if p.get("what")))
    whats += [links.weapons[a] for a in entry["files"] if links.weapons.get(a)]
    entry["shows"] = entry["shows"] or "; ".join(whats)
    retired = [links.retired[a] for a in entry["files"] if a in links.retired]
    if not entry["files"] and entry["source"] in links.retired:
        retired = [links.retired[entry["source"]]]
    entry["retired"] = retired[0] if retired and len(retired) >= len(entry["files"]) else ""
    entry["why"] = entry["retired"] or entry["why"]
    entry["pieces"] = sorted(links.piece_of[a] for a in entry["files"] if a in links.piece_of)
    entry["piece_picture"] = next((p["picture"] for p in pieces if p.get("picture")), "")
    return entry


def entry_of(source, tool, models=1):
    return {"source": source, "tool": tool, "models": models, "files": [], "rows": [], "record": "", "replaced": False, "retired": "",
            "shows": "", "names": [], "picture": "", "why": "", "note": "", "released": [], "use_known": True, "pictures": [], "tasks": [], "at": "", "sent": [], "words": "", "library": []}


def model_entries(root, keep, uses):
    """One entry per job, and one per installed generated model whose job no record names."""
    jobs = scan_keep(keep) if keep else []
    links = Links(root, [j["source"] for j in jobs], {t: j["source"] for j in jobs for t in j["tasks"]})
    installed = {tid for tid, r in links.records.items() if any(m.get("installed") for m in r.get("models", []))}
    out = []
    for job in jobs:
        entry = {**entry_of(job["source"], job["tool"]), **job}
        entry["rows"] = links.rows.get(job["source"], [])
        entry["files"] = sorted(a for a in links.assets.get(job["source"], ()) if links.asset_source[a] == job["source"] and (not uses or a in uses))
        named = {tid for tid, _row in entry["rows"]} | links.named.get(job["source"], set())
        entry["record"] = next(iter(sorted(named)), "")
        entry["replaced"] = bool(named & installed)
        out.append(described(entry, links))
    for tid, record in links.records.items():
        for row in record.get("models", []):
            if row.get("verdict") == "deleted" and row.get("was"):
                entry = {**entry_of(row["was"], row["was"].split("/")[0]), "rows": [(tid, row)], "state": "deleted"}
                out.append(described(entry, links))
    by_source = {e["source"]: e for e in out}
    by_stem = {os.path.splitext(os.path.basename(a))[0]: e for e in out for a in e["files"]}
    linked = {a for e in out for a in e["files"]}
    loose = {a for a in (*uses, *links.asset_rows, *links.piece_of) if a.endswith(MODEL_FILES) and tool_of(a) and "/low/" not in a}
    for asset in sorted(loose - linked):
        if uses and asset not in uses:
            continue
        stem = os.path.splitext(os.path.basename(asset))[0]
        owner = by_stem.get(DERIVED.sub("", stem)) or by_source.get(links.folders.get(os.path.dirname(asset)))
        if owner:
            owner["files"].append(asset)
            continue
        entry = entry_of(links.asset_source.get(asset, ""), tool_of(asset))
        entry["files"] = [asset]
        out.append(described(entry, links))
    drawn = Drawn(root)
    for entry in out:
        entry["state"] = entry.get("state") or state_of(entry, uses)
        entry["mobs"], entry["pool"], entry["pool_mobs"] = [], "", []
        for asset in entry["files"]:
            if is_body(asset):
                mobs, pool, more = drawn.of(asset, uses.get(asset, ("", ""))[1])
                entry["mobs"] += mobs
                entry["pool"], entry["pool_mobs"] = entry["pool"] or pool, entry["pool_mobs"] or more
    return out, links


def picture_entries(root, keep, models, links):
    """One entry per generated picture no model was made from, and the library's words added to the models made from the others."""
    library = read(root, LIBRARY).get("images", [])
    by_source = {e["source"]: e for e in models if e["source"]}
    by_name = collections.defaultdict(set)
    for e in models:
        for sent in e["sent"]:
            by_name[os.path.basename(sent)].add(e["source"])
    recorded = collections.defaultdict(set)
    for tid, record in links.records.items():
        for picture in record.get("pictures", []):
            if record.get("models") or record.get("jobs"):
                recorded[str(picture.get("id"))].add(tid)
    shown = {p["picture"]: key for key, p in links.pieces.items() if p.get("picture")}
    parents = {str(p.get("id") if isinstance(p, dict) else p) for i in library for p in i.get("from", [])}
    out, hashes = [], set()
    for image in library:
        pid = image["id"]
        hashes.add(image.get("sha256"))
        if image.get("how") == RENDER:
            continue
        jobs = {links.resolve(u.get("job")) for u in image.get("used_by", []) if isinstance(u, dict)} | by_name.get(str(image.get("file")), set())
        jobs = [by_source[j] for j in jobs if j in by_source]
        for entry in jobs:
            entry["library"].append(pid)
            entry["words"] = " ".join([entry["words"], str(image.get("subject", "")), str(image.get("subject_prompt") or image.get("prompt", ""))]).strip()
        if jobs or pid in recorded or image.get("used_by"):
            continue
        entry = {**entry_of("images/" + pid, "picture", 0), "record": "image:" + pid, "library": [pid], "shows": str(image.get("subject", "")),
                 "words": str(image.get("subject_prompt") or image.get("prompt", "")), "at": str(image.get("made", "")),
                 "why": str(image.get("verdict", "")), "mobs": [], "pool": "", "pool_mobs": [], "pieces": []}
        entry["state"] = "used" if pid in shown else "rejected" if entry["why"].lower().startswith("rejected") else "earlier" if pid in parents else "picture"
        if pid in shown:
            entry["pieces"], entry["files"] = [shown[pid]], [bare(links.pieces[shown[pid]]["path"])]
        out.append(entry)
    seen = set()
    for rel in loose_pictures(keep, {i["id"] for i in library}, hashes) if keep else ():
        subject = VIEW.sub("", os.path.splitext(rel)[0]) if rel.startswith("tripo-studio/") else os.path.splitext(rel)[0]
        if subject in seen or made_from(subject, models):
            continue
        seen.add(subject)
        entry = {**entry_of(rel, "picture", 0), "picture": rel, "shows": re.sub(r"[-_]+", " ", os.path.basename(subject)), "mobs": [], "pool": "",
                 "pool_mobs": [], "pieces": []}
        entry["state"] = "rejected" if "/rejected/" in rel else "earlier" if "-take" in subject else "picture"
        out.append(entry)
    return out


def made_from(subject, models):
    """Whether a Tripo Studio body was made from this picture subject: the finished body has its name, its code (P2 for
    P2-wolf-cub, which a later batch finished), or, in the same batch, its code and another name."""
    if not subject.startswith("tripo-studio/"):
        return False
    batch, name = os.path.dirname(os.path.dirname(subject)), os.path.basename(subject)
    code = name.split("-")[0]
    for entry in models:
        stem = os.path.splitext(os.path.basename(entry["source"]))[0]
        if entry["tool"] == "tripo-studio" and (stem in (name, code) or (stem.startswith(code + "-") and entry["source"].startswith(batch + "/"))):
            return True
    return False


def loose_pictures(keep, ids, hashes):
    """The picture files of keep/images the library does not name (by id or content), and the Tripo Studio batches' pictures."""
    out, seen = [], set(hashes)
    tops = [os.path.join(keep, "images"), *sorted(glob.glob(os.path.join(glob.escape(keep), "tripo-studio", "*", "pictures")))]
    for top in tops:
        for where, dirs, names in os.walk(top):
            dirs[:] = sorted(d for d in dirs if d not in WORKING)
            for name in sorted(names):
                whole = os.path.join(where, name)
                rel = os.path.relpath(whole, keep)
                if not name.lower().endswith(PICTURE_FILES) or os.path.splitext(rel)[0][len("images/"):] in ids:
                    continue
                with open(whole, "rb") as handle:
                    digest = hashlib.sha256(handle.read()).hexdigest()
                if digest not in seen:
                    seen.add(digest)
                    out.append(rel)
    return out


def keep_folder():
    keep = paths.keep()
    return keep if keep and os.path.isdir(os.path.join(keep, "meshy")) else ""


def inventory(root, keep=None, uses=None):
    """([entry], note): every generated thing this machine can see; `note` says what is missing here."""
    keep = keep_folder() if keep is None else keep
    note = ""
    if uses is None:
        uses, note = census_uses(root)
    models, links = model_entries(root, keep, uses)
    pictures = picture_entries(root, keep, models, links)
    held = released_models(root)
    for entry in models + pictures:
        entry["use_known"] = bool(uses)
        entry["released"] = None if held is None else [a for a in entry["files"] if a in held]
    return models + pictures, note


def released_models(root):
    """The model files the release holds, None without a store checkout."""
    import made_for
    held = made_for.released_files(root)
    return None if held is None else {f for f in held if f.endswith(MODEL_FILES)}



FIELDS = (("names", 8), ("shows", 5), ("mobs", 4), ("file", 3), ("pool", 2), ("words", 1))


def fields_of(entry):
    return {"names": " | ".join(entry["names"]), "shows": entry["shows"], "mobs": " | ".join(entry["mobs"]),
            "file": " ".join([entry["record"], *entry["files"], *entry["pieces"], *([] if worded(entry) else [entry["source"]])]),
            "pool": " | ".join([entry["pool"], *entry["pool_mobs"]]), "words": entry["words"] + " " + entry["source"]}


def worded(entry):
    """Whether somebody said what the thing shows, so that its folder's name need not speak for it."""
    return bool(entry["shows"])


def score(entry, words):
    """How well an entry answers the words: every word must stand whole (tools/plain_words.py) in one of its fields; 0 for no."""
    fields = {k: plain_words.spoken(v) for k, v in fields_of(entry).items()}
    whole = plain_words.pattern(" ".join(words))
    total = 12 if any(whole.fullmatch(plain_words.spoken(n)) for n in entry["names"]) else 0
    for word in words:
        find = plain_words.pattern(word)
        best = max((weight for name, weight in FIELDS if find.search(fields[name])), default=0)
        if not best:
            return 0
        total += best
    return total


def search(entries, words, deep=False):
    """The entries that answer the words, best first; those that only a prompt matches come only with `deep`."""
    words = [w.lower() for w in words]
    order = {s: n for n, s in enumerate(STATES)}
    hits = [(score(e, words), e) for e in entries]
    least = 1 if deep else len(words) + 1
    return [e for s, e in sorted(((s, e) for s, e in hits if s >= least), key=lambda h: (-h[0], order[h[1]["state"]], h[1]["source"]))]



RENDERS = ("model-rendered", "render", "preview", "still", "sheet", "view")


def picture_file(entry, keep):
    """The best picture of an entry on this machine: the one it was judged by, a render of the model, the picture it was made from."""
    if not keep:
        return ""
    images = os.path.join(keep, "images")
    told = [entry["picture"], *("images/%s%s" % (entry["picture"], ext) for ext in PICTURE_FILES)] if entry["picture"] else []
    named = [*told, *(p for word in RENDERS for p in entry["pictures"] if word in os.path.basename(p).lower())]
    ids = [*entry["library"], entry.get("piece_picture", "")]
    named += ["images/%s%s" % (i, ext) for i in ids if i for ext in PICTURE_FILES] + entry["pictures"][:1]
    for stem in (os.path.splitext(os.path.basename(e))[0] for e in entry["files"]):
        named += ["images/things/mob/%s-model.png" % stem.replace("_Tripo", "").replace("_Meshy", "").lower().replace("_", "-")]
    for name in named:
        if name and os.path.isfile(os.path.join(keep, name)):
            return os.path.join(keep, name)
        if name and os.path.isfile(os.path.join(images, name)):
            return os.path.join(images, name)
    return ""


def contact_sheet(tiles, out, columns=6, size=256):
    """Writes the tiles [(label, second line, picture file)] as one sheet; a tile without a picture says so. Returns how many had one."""
    from PIL import Image, ImageDraw
    head = 32
    rows = max(1, (len(tiles) + columns - 1) // columns)
    sheet = Image.new("RGB", (columns * size, rows * (size + head)), "white")
    draw, drawn = ImageDraw.Draw(sheet), 0
    for n, (label, second, picture) in enumerate(tiles):
        x, y = (n % columns) * size, (n // columns) * (size + head)
        draw.text((x + 3, y + 3), label[:42], fill="black")
        draw.text((x + 3, y + 17), second[:42], fill="dimgray")
        if not picture:
            draw.text((x + 60, y + head + size // 2), "no picture here", fill="gray")
            continue
        with Image.open(picture) as image:
            tile = image.convert("RGB")
        tile.thumbnail((size, size))
        sheet.paste(tile, (x, y + head))
        drawn += 1
    sheet.save(out, quality=85)
    return drawn



def title(entry):
    if entry["names"]:
        return entry["names"][0]
    return entry["shows"].split(";")[0][:60] or os.path.basename(entry["source"]) or os.path.basename(entry["files"][0])


def state_words(entry):
    return STATE_WORDS["unknown" if entry["state"] == "installed" and not entry["use_known"] else entry["state"]]


def where_words(entry, asset):
    """Whether a file is in the release, or only in the library beside it."""
    return "" if entry["released"] is None else "released" if asset in entry["released"] else "library only"


def used_for(entry):
    if entry["mobs"]:
        return "drawn for " + short(entry["mobs"], 6)
    if entry["pool_mobs"]:
        return "pool '%s', may draw %s" % (entry["pool"], short(entry["pool_mobs"], 8))
    return "piece " + short(entry["pieces"], 4) if entry["pieces"] else ""


def short(names, most):
    return ", ".join(names[:most]) + (" and %d more" % (len(names) - most) if len(names) > most else "")


def lines_of(entry, keep=""):
    out = ["%s  [%s, %s]" % (title(entry), entry["tool"], state_words(entry))]
    if entry["shows"]:
        out.append("    shows: " + entry["shows"][:200])
    out += ["    file: %s%s" % (f, "  (%s)" % where_words(entry, f) if where_words(entry, f) else "") for f in entry["files"][:4]]
    if len(entry["files"]) > 4:
        out.append("    ... and %d more files" % (len(entry["files"]) - 4))
    use = used_for(entry)
    if use:
        out.append("    use: " + use)
    if entry["source"]:
        out.append("    %s: keep/%s%s" % ("was" if entry["state"] == "deleted" else "source", entry["source"], "" if not entry["record"] else "  record: " + entry["record"]))
    if entry["why"] and (entry["retired"] or entry["state"] not in ("used", "picture")):
        out.append("    why: " + entry["why"][:240])
    if entry["note"]:
        out.append("    note: " + entry["note"][:240])
    picture = picture_file(entry, keep)
    if picture:
        out.append("    picture: keep/" + os.path.relpath(picture, keep))
    return out


LACKS = ("no record", "no words")


def totals(entries):
    return {tool: dict(collections.Counter(e["state"] for e in entries if e["tool"] == tool)) for tool in sorted({e["tool"] for e in entries})}


def show_totals(entries):
    print("%-14s" % "tool" + "".join("%11s" % s for s in (*STATES, "total", *LACKS)))
    for tool in (*totals(entries), "all"):
        rows = [e for e in entries if tool in (e["tool"], "all")]
        states, lacks = collections.Counter(e["state"] for e in rows), lacking(rows)
        print("%-14s" % tool + "".join("%11d" % n for n in (*(states[s] for s in STATES), len(rows), *(lacks[k] for k in LACKS))))


def lacking(entries):
    """How many, whatever their state, no record or catalogue names, and how many have no words for what they show."""
    return {"no record": sum(not e["record"] for e in entries), "no words": sum(not worded(e) for e in entries)}


def plain(entry):
    keys = ("source", "tool", "state", "record", "shows", "names", "files", "pieces", "mobs", "pool", "at", "why", "note", "released", "library", "picture")
    return {k: entry[k] for k in keys if entry.get(k)}


def used_files(entries, uses):
    """Inventory (b): one row per model file the game uses, with what made it, what it shows and what draws it."""
    by_file = {a: e for e in entries for a in e["files"]}
    out = []
    for asset, (status, reason) in sorted(uses.items()):
        if status != "used" or "/low/" in asset:
            continue
        entry = by_file.get(asset)
        out.append({"file": asset, "made_by": entry["tool"] if entry else "not generated", "shows": entry["shows"] if entry else "",
                    "names": entry["names"] if entry else [], "source": entry["source"] if entry else "", "record": entry["record"] if entry else "",
                    "where": where_words(entry, asset) if entry else "", "use": (used_for(entry) if entry else "") or reason})
    return out


def undescribed_bodies(root, released):
    """The released creature bodies we generated that no record describes (`shows` and `names`): the gate's failures."""
    rows = {}
    for tid, record in core.records(root=os.path.join(root, "data", "things")).items():
        for row in record.get("models", []):
            if row.get("shows") and row.get("names"):
                rows[core.installed_file(row)] = tid
    return sorted(a for a in released if is_body(a) and a not in rows)
