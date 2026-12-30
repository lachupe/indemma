#!/usr/bin/env python3
"""The asset census (FEAT.440 step 1, ADR 0193): for every file of the store packs, whether some code path of the game
may need it, and why. "In use" is the user's: "the game has a code path, which might need this texture, model, music
or image"; rare paths (time of day, season, weather, rare mobs, a graphics setting) count, and over-counting is the
safe side. A report only: nothing is moved or deleted. Static reach in pure Python, no Godot run.

    tools/asset_census.py build [--out=DIR] [--asset-list=FILE]   census.json and census.md (default <storage>/tmp/asset-census)
    tools/asset_census.py why PATH [--census=FILE]                one file's status and reason chain, back to a root
    tools/asset_census.py unused [--pack=P] [--census=FILE]       the unreferenced and listed-only files, largest first
    tools/asset_census.py check [--add-missing]                   the release set against the census (FEAT.440 step 2):
        fails on a used file the release set (data/release/) lacks, a listed file the library lacks, and in a release
        checkout a pack file the set does not hold; --add-missing first lists the used files the set lacks

The files: every file of the store packs (data/store.json "packs", tools/store_check.py PACKS) as the library holds them
(their manifests in the store checkout; a release checkout has only the release set here, so the others are read there),
the `world` pack apart:
the bake's output, always shipped, and a root here.

Roots: the game's code from git (src/, scenes/, the git part of assets/: scripts, scenes, resources, shaders; project.godot,
export_presets.cfg) and the world pack's data files. A data file of git (data/**/*.json, .json.gz, .txt) is not a root:
it counts once a reached file names it (a data file no game file names is a tool's input or a record). Records are never
read for uses (REGISTRY_PREFIXES, REGISTRY_FILES).

References (one rule for the roots and every reached text file):
  - a quoted string that is a file's path (res:// or not), the path without its extension, or a tail of it (`kit/Piece`,
    `props/kit/Piece.glb`); a path-like token inside a longer string (with a `/` or a file extension) counts too;
  - as a whole string, a file's name with its extension; a model's or scene's stem when it is distinctive (it has a `_`,
    `-`, digit or inner capital: `Bat_Tripo`, not `tree`); any stem of a folder that a reached file names as a folder
    (ICON_FOLDER + icon + ".png"); a prop piece's name (data/props/imported_pieces.json), never from a rules file;
  - a reached pack file's strings relative to its own folder (a .gltf's buffers and images);
  - a format string of a script (`"res://assets/nature/%s/%s.glb"`) with a fixed word of its own: a file matching it whose
    every %s part is a whole string of a reached file;
  - a derived sibling: a script's suffix string (`".jpg"`) put on a used file's path without its extension
    (PropWallArt);
  - a reached model (.glb .gltf .fbx .obj): the files of its folder whose name begins with its stem and `_` (the import's
    extracted textures, which Graphics > Full-quality textures reads from the disk: FullTextures) and those whose name its
    bytes carry; a reached binary resource (.res .scn): the res:// paths it carries;
  - a texture tier: data/meshy_texture_variants.json (the Low copy) and data/character_texture_tiers.json (the Medium and
    High copies, capped by class as ModelTextures.character_tier() caps them) follow their canonical body.
Resolvers (RESOLVERS): the creature catalogue's pick (archetype words, stand-ins, silhouettes, the townsfolk), the zone
book's paintings, and the asset list's prop pieces (tools/asset_list.py, FEAT.398: `drawn`, `may` and `named`).

Status per file:
  used            some chain reaches it (reason: the first chain found);
  listed-only     only a folder lister reaches it (named): the Mob panel (F7) and the creature gallery offer every body
                  the catalogue lists for a hand choice, which no archetype's own pick reaches;
  unreferenced    nothing reaches it;
  import-sidecar  a .import: goes with its source;
  licence/readme  a README, licence, credit or .gdignore: goes with its folder.
"""
from __future__ import annotations

import argparse
import collections
import datetime
import gzip
import json
import os
import re
import signal
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
from bake.shared import paths  # noqa: E402
import release_set  # noqa: E402
from asset_list import CATALOGUE_FILES  # noqa: E402

SCHEMA = 1
STATUSES = ("used", "listed-only", "unreferenced", "import-sidecar", "licence/readme")
MODEL_EXTS = (".glb", ".gltf", ".fbx", ".obj")
NAMED_BY_STEM = MODEL_EXTS + (".tscn", ".tres", ".res", ".scn")
BINARY_RES_EXTS = (".res", ".scn")
TEXT_EXTS = (".tscn", ".tres", ".gdshader", ".gdshaderinc", ".json", ".json.gz", ".jsonl", ".cfg", ".txt", ".gltf")
FILE_EXT = re.compile(r"\.(glb|gltf|fbx|obj|bin|png|jpe?g|webp|svg|tga|exr|hdr|ktx|mp3|ogg|wav|tscn|tres|res|scn|"
                      r"gdshader|json|txt|ttf|otf|woff2?)$")
CODE_PREFIXES = ("src/", "scenes/", "assets/", "bake/", "tools/import/")
CODE_EXTS = (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".json", ".cfg", ".py")
ROOT_FILES = ("project.godot", "export_presets.cfg")
DATA_PREFIX = "data/"
DATA_EXTS = (".json", ".json.gz", ".jsonl", ".txt")
# Records, registries and research: never read for uses (tools/model_census.py EXCLUDED_PREFIXES, its data part, and more).
REGISTRY_PREFIXES = ("data/things/", "data/props/meshy_kits/", "data/props/prompts/", "data/model_writeups/", "data/imports/",
                     "data/overlays/drafts/", "data/world/readings/", "data/world/discovery/", "data/world/cloud/",
                     "data/captures/", "data/schemas/")
REGISTRY_FILES = ("data/store.json", "data/asset-provenance.json", "data/model_doors.json")
PIECES = "data/props/imported_pieces.json"
LOW_VARIANTS = "data/meshy_texture_variants.json"
CHARACTER_TIERS = "data/character_texture_tiers.json"
CREATURE_TABLE = "data/creature_catalogue.json"
ZONES = "data/zones/zones.json"
SOUNDS = "data/audio/sound_catalogue.json"
SOUND_FILES = "assets/sounds"
MOBS = "data/mobs/mobs.json"
# Read by a resolver of their own, never as plain references (they name every file of their kind).
RESOLVED_FILES = (PIECES, LOW_VARIANTS, CHARACTER_TIERS, CREATURE_TABLE)
# Which piece a room kind may take: a piece name there is a use only through a room (the asset list).
PROP_RULES = "data/props/rules.json"
RULE_FILES = (PROP_RULES, "data/props/contents_kinds.json", "data/props/registry.json", "data/props/kit_styles.json")
# JSON keys whose values are records of how a file was made, not uses (an item index's "record", a prompt, provenance).
# "evidence": a hand entry's history in prose (the user's words, an undo note naming a retired model) is no use.
RECORD_KEYS = {"record", "records", "prompt", "prompts", "reference", "references", "draft", "drafts", "provenance", "sources",
               "about", "_comment", "evidence"}
# ModelTextures.CHARACTER_CAPS and GraphicsSettings.CHARACTER_TEXTURE_CHOICES.
TIER_CAPS = {"player": "high", "big": "medium"}
TIER_ORDER = ("low", "medium", "high")
CREATURE_ROOT = "assets/creatures"
ZONE_PAINTINGS = "assets/zones/areas"
# Every folder lister of the game (DirAccess listings) and what the census does with it.
LISTERS = {
    "creature_catalogue": ("src/runtime/data/creature_catalogue.gd", "assets/creatures, every model",
                           "resolver: archetype words, stand-ins, silhouettes, townsfolk; the rest listed-only (the Mob panel F7 "
                           "and the creature gallery offer every listed body for a hand choice)"),
    "full_textures": ("src/runtime/render/full_textures.gd", "a model's folder, for the .glb stems beside a picture",
                      "resolver: a model's pictures (stem_) follow the model"),
    "shader_catalogue": ("src/runtime/render/shader_catalogue.gd", "src, every .gdshader", "no pack file (shaders are in git)"),
    "space_rules_load": ("tools/found_gd/layout/space_rules_load.gd", "user://cache/spaces", "no pack file (a user cache)"),
    "quit_exit": ("src/runtime/core/quit_exit.gd", "the pipeline cache", "no pack file"),
}
RESOLVERS = {
    "zone_book": ("src/runtime/map/zone_book.gd", "assets/zones/areas/<key or painting>.jpg and <key>.mp3 from "
                  "data/zones/zones.json (the painting on the Zone card, the music by MusicPlayer)"),
    "sound_catalogue": ("src/runtime/audio/sound_catalogue.gd", "assets/sounds/<file> of every sound id's `files` in "
                        "data/audio/sound_catalogue.json (the beds and weather by BedPlayer)"),
    "asset_list": ("tools/asset_list.py", "prop pieces drawn, may or named (the release bake's list)"),
}
STRING_DQ = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
STRING_SQ = re.compile(r"'((?:[^'\\\n]|\\.)*)'")
PATH_TOKEN = re.compile(r"[A-Za-z0-9_\-./:]+")
RES_BYTES = re.compile(rb"res://[A-Za-z0-9_\-./ ]+")
FORMAT = re.compile(r"%[sd]")
SUFFIX = re.compile(r"^[_\-][A-Za-z0-9_\-]*\.[a-z0-9]{2,5}$")


# ------------------------------------------------------------------------------------------------------------------------------
# strings
# ------------------------------------------------------------------------------------------------------------------------------
def model_document(full):
    """A glTF model's JSON: a .gltf's own, a .glb's JSON chunk; {} when it cannot be read."""
    import struct
    try:
        with open(full, "rb") as handle:
            if full.lower().endswith(".gltf"):
                return json.loads(handle.read())
            head = handle.read(20)
            if head[:4] == b"glTF" and len(head) == 20:
                return json.loads(handle.read(struct.unpack("<I", head[12:16])[0]))
    except (OSError, ValueError):
        pass
    return {}


def model_images(full):
    return [image for image in model_document(full).get("images", []) or [] if isinstance(image, dict)]


def own_pictures(full, stem, names):
    """Of `names`, the pictures Godot took out of the model at import (its stem, _, the embedded picture's name), when every
    embedded picture has its file there; else None. A model made anew under its old name leaves the old one's pictures in
    the library: they share the stem and are not its own (FEAT.662). A model that holds no picture owns none (FIX.1395)."""
    document = model_document(full)
    if document and not document.get("images"):
        return set()
    inside = [(str(image.get("name", "")).lower(), str(image.get("mimeType", ""))) for image in model_images(full)
              if "bufferView" in image]
    kinds = {"image/png": (".png",), "image/jpeg": (".jpg", ".jpeg"), "image/webp": (".webp",)}
    if not inside or not all(name and kind in kinds for name, kind in inside):
        return None
    by_name = {n.lower(): n for n in names}
    own = set()
    for name, kind in inside:
        found = [by_name[w] for w in ("%s_%s%s" % (stem, name, end) for end in kinds[kind]) if w in by_name]
        if not found:
            return None
        own.update(found)
    return own


def model_image_uris(full):
    """The external images a glTF model names (images[].uri, data: URIs left out): a .gltf's JSON, a .glb's JSON chunk.
    A model's texture can sit in another folder (Kenney's kits: Textures/colormap.png beside the models; the release split
    of 2026-11-30 missed six of them), so these are followed by their own relative path, not by the model's folder."""
    import urllib.parse
    return [urllib.parse.unquote(image["uri"]) for image in model_images(full)
            if isinstance(image.get("uri"), str) and not image["uri"].startswith("data:")]


def names_in(full, names):
    if not names:
        return set()
    try:
        with open(full, "rb") as handle:
            blob = handle.read()
    except OSError:
        return set()
    held = {end: end in blob for end in {os.path.splitext(name)[1] for name in names}}
    return {name for name in names if held[os.path.splitext(name)[1]] and name in blob}


def norm(text):
    """A string as a lookup key: lower case, no res://, no ./, no .import/.remap, no trailing /."""
    s = text.strip().replace("\\/", "/").lower()
    if s.startswith("res://"):
        s = s[6:]
    while s.startswith("./"):
        s = s[2:]
    for tail in (".import", ".remap"):
        if s.endswith(tail):
            s = s[: -len(tail)]
    return s.rstrip("/") if len(s) > 1 else s


def strip_ext(path):
    base, ext = os.path.splitext(path)
    return base if ext and "/" not in ext else path


def is_licence(path):
    return release_set.is_licence(path)


def distinctive(name):
    """A file stem that names one file, not a common word: it has a _, -, digit or an inner capital."""
    return bool(re.search(r"[_\-0-9]", name) or re.search(r"[a-z][A-Z]", name))


def read_text(full):
    try:
        if full.endswith(".gz"):
            with gzip.open(full, "rt", encoding="utf-8", errors="replace") as handle:
                return handle.read()
        with open(full, encoding="utf-8", errors="replace") as handle:
            return handle.read()
    except (OSError, EOFError):
        return ""


def json_of(full, default=None):
    """A JSON input: bake.shared.paths.read_json() (strict, ARCH.21), a .gz one through gzip; `default` where it is missing."""
    if not full.endswith(".gz"):
        return paths.read_json(full, missing_ok=True, default=default)
    if not os.path.exists(full):
        return default
    with gzip.open(full, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def cut_comment(line):
    """A script line without its trailing comment (a # outside a string)."""
    quote = None
    for i, ch in enumerate(line):
        if quote:
            if ch == quote and line[i - 1] != "\\":
                quote = None
        elif ch in "\"'":
            quote = ch
        elif ch == "#":
            return line[:i]
    return line


def json_strings(node, out):
    """Every key and string value of parsed JSON as a key of the dict `out`, the values under RECORD_KEYS left out."""
    if isinstance(node, dict):
        for name, v in node.items():
            out[name] = None
            kind = type(v)
            if (kind is str or kind is dict or kind is list) and name not in RECORD_KEYS and not name.startswith("_comment"):
                if kind is str:
                    out[v] = None
                elif v:
                    json_strings(v, out)
    elif isinstance(node, list):
        kinds = set(map(type, node))
        if kinds == {str}:
            out.update(dict.fromkeys(node))
        elif not kinds.isdisjoint((str, dict, list)):
            for v in node:
                kind = type(v)
                if kind is str:
                    out[v] = None
                elif kind is dict or kind is list:
                    json_strings(v, out)
    elif isinstance(node, str):
        out[node] = None
    return out


def strings_of(path, text):
    """The strings of a text file. JSON: every distinct key and string value in the order they first stand, those under
    RECORD_KEYS (records, prompts, provenance) left out. Else the quoted strings: full-line comments skipped; a script's trailing comments cut and its
    single-quoted strings taken too."""
    if path.endswith((".json", ".json.gz", ".gltf")):
        try:
            return list(json_strings(json.loads(text), {}))
        except ValueError:
            pass
    if path.endswith(".jsonl"):
        out = {}
        for line in text.splitlines():
            try:
                json_strings(json.loads(line), out)
            except ValueError:
                out.update(dict.fromkeys(STRING_DQ.findall(line)))
        return list(out)
    gd = path.endswith((".gd", ".gdshader", ".gdshaderinc"))
    out = []
    for line in text.splitlines():
        s = line.lstrip()
        if s.startswith(("#", "//", ";")) or s.startswith(('"_comment', '"about"')):
            continue
        if gd and "#" in line:
            line = cut_comment(line)
        out += STRING_DQ.findall(line)
        if gd:
            out += STRING_SQ.findall(line)
    return out


def candidates(string):
    """(key, whole) pairs a string may name: itself whole, and its path-like tokens (with a / or a file extension)."""
    whole = norm(string)
    out = [(whole, True)] if whole else []
    if " " in string or "," in string or ";" in string:
        for tok in PATH_TOKEN.findall(string) if "/" in string or "." in string else ():
            if "/" not in tok and "." not in tok:
                continue
            t = norm(tok.strip(".:"))
            if t and t != whole and ("/" in t or FILE_EXT.search(t)):
                out.append((t, False))
    return out


# ------------------------------------------------------------------------------------------------------------------------------
# the files
# ------------------------------------------------------------------------------------------------------------------------------
def store_packs():
    """The store packs from tools/store_check.py: (packs, the world pack, NOT_IN_PACKS)."""
    import store_check
    return ([p for p in store_check.PACKS if p[0] != "world"], [p for p in store_check.PACKS if p[0] == "world"],
            store_check.NOT_IN_PACKS)


def pack_files(root, packs, not_in=()):
    """{rel path: (pack, bytes)} of every plain file of the packs (dot folders, links and NOT_IN_PACKS skipped)."""
    out = {}
    for name, folder, names in packs:
        base = os.path.join(root, folder)
        if names is not None:
            for n in names:
                f = os.path.join(base, n)
                if os.path.isfile(f) and not os.path.islink(f):
                    out[f"{folder}/{n}"] = (name, os.path.getsize(f))
            continue
        for d, dirs, files in os.walk(base):
            dirs[:] = sorted(x for x in dirs if not x.startswith(".") and not os.path.islink(os.path.join(d, x)))
            for f in sorted(files):
                full = os.path.join(d, f)
                rel = os.path.relpath(full, root).replace(os.sep, "/")
                if os.path.islink(full) or rel.startswith(tuple(not_in)) or rel.endswith((".part", ".before-pull")):
                    continue
                out[rel] = (name, os.path.getsize(full))
    return out


def library_files(root=ROOT):
    """(files {rel: (pack, bytes)}, where {rel: file in the store checkout}) of every file of the library's packs as
    data/store.json names their versions (FEAT.440): a release checkout holds only the release set, the census reaches
    over all of them. ({}, {}) without a store checkout or record."""
    import store_check
    record, repo = store_check.load_record(root) or {}, store_check.store_paths.store_repo()
    if not os.path.isdir(repo):
        return {}, {}
    files, where = {}, {}
    for name, e in sorted(record.get("packs", {}).items()):
        if name == "world":
            continue
        manifest = store_check.manifest_of(repo, e) or {}
        for p, v in manifest.items():
            rel = "%s/%s" % (e["folder"], p)
            if rel.startswith(tuple(store_check.NOT_IN_PACKS)):
                continue
            files[rel] = (name, v["bytes"])
            if not os.path.isfile(os.path.join(root, rel)):
                tree = os.path.join(repo, e["store"], p)
                if os.path.isfile(tree):
                    where[rel] = tree
    return files, where


def missing_manifests(root=ROOT):
    """The library packs data/store.json names whose manifest the store checkout does not hold (a main merged in with a
    newer pack version and no `tools/store.sh pull` yet): such a pack contributes no library files, so the check cannot see
    what it lacks (FEAT.440 review, finding 5). [] where there is no store checkout; None where there is a record of
    packs but no store checkout to read them from."""
    import store_check
    record, repo = store_check.load_record(root) or {}, store_check.store_paths.store_repo()
    packs = {n: e for n, e in record.get("packs", {}).items() if n != "world"}
    if not packs:
        return []
    if not os.path.isdir(repo):
        return None
    return sorted(n for n, e in packs.items() if store_check.manifest_of(repo, e) is None)


def git_files(root, tracked):
    """(code roots, data nodes) of git: the game's code, and the data files the game may read."""
    code, data = [], []
    for f in tracked:
        if not f:
            continue
        if f in ROOT_FILES or (f.startswith(CODE_PREFIXES) and f.endswith(CODE_EXTS)):
            code.append(f)
        elif f.startswith(DATA_PREFIX) and f.endswith(DATA_EXTS) and not f.startswith(REGISTRY_PREFIXES) \
                and f not in REGISTRY_FILES and f not in RESOLVED_FILES and os.path.basename(f) != "asset-provenance.json":
            data.append(f)
    return code, data


def world_roots(root, world):
    """The world pack's data files on disk (the bake's output, always shipped)."""
    out = []
    for _name, folder, names in world:
        base = os.path.join(root, folder)
        if not os.path.isdir(base):
            continue
        for n in (names if names is not None else sorted(os.listdir(base))):
            rel = f"{folder}/{n}"
            if rel.endswith((".json", ".json.gz", ".jsonl")) and os.path.isfile(os.path.join(root, rel)):
                out.append(rel)
    return out


# ------------------------------------------------------------------------------------------------------------------------------
# the reach
# ------------------------------------------------------------------------------------------------------------------------------
class Census:
    """The reach over `files` (pack files) and `nodes` (git data files: reached, scanned, never reported)."""

    def __init__(self, root, files, nodes=(), where=None):
        self.root = root
        self.files = files
        self.where = where or {}                        # rel -> the file to read where it is not in the checkout
        self.nodes = set(nodes)
        self.parent = {}                                # rel -> (source, label)
        self.listed = {}                                # rel -> listed-only reason
        self.queue = collections.deque()
        self.keys = collections.defaultdict(set)        # key -> rels
        self.whole_only = set()                         # keys only a whole string names
        self.piece_keys = set()                         # prop piece names
        self.variants = collections.defaultdict(list)   # canonical rel -> [(variant rel, label)]
        self.folders = collections.defaultdict(list)    # folder -> rels directly in it
        self.named_folders = {}                         # folder (lower) -> the file naming it
        self.strings = set()                            # every whole string of a scanned file (lower)
        self.templates = []                             # (source, format string)
        self.suffixes = {}                              # derived suffix -> source
        self.lowered = {}
        # Godot imports nothing under a .gdignore: such a file is named only by its path (FileAccess), never by its name.
        ignored = tuple(os.path.dirname(r) + "/" for r in files if os.path.basename(r) == ".gdignore")
        for rel in list(files) + sorted(self.nodes):
            self.folders[os.path.dirname(rel).lower()].append(rel)
            if rel.endswith(".import") or is_licence(rel):
                continue
            low = rel.lower()
            self.lowered[low] = rel
            parts = low.split("/")
            for i in range(len(parts) - 1):
                tail = "/".join(parts[i:])
                self.keys[tail].add(rel)
                self.keys[strip_ext(tail)].add(rel)
            if rel.startswith(ignored):
                continue
            self.keys[parts[-1]].add(rel)
            self.whole_only.add(parts[-1])
            stem = strip_ext(parts[-1])
            if low.endswith(NAMED_BY_STEM) and distinctive(os.path.splitext(os.path.basename(rel))[0]):
                self.keys[stem].add(rel)
                self.whole_only.add(stem)

    def known(self, rel):
        return rel in self.files or rel in self.nodes

    def use(self, rel, source, label):
        if not self.known(rel) or rel in self.parent:
            return False
        self.parent[rel] = (source, label)
        self.queue.append(rel)
        return True

    def lookup(self, key, whole, rule_file=False):
        if key not in self.keys or (key in self.whole_only and not whole):
            return ()
        if rule_file and (key in self.piece_keys or "/" not in key):
            return ()
        return self.keys[key]

    def scan_strings(self, source, strings, relative_to=None):
        rule_file = source in RULE_FILES
        for s in strings:
            for key, whole in candidates(s):
                if whole and len(key) < 200:
                    self.strings.add(key)
                if relative_to is not None and ("/" in key or FILE_EXT.search(key)):
                    # a pack file's own reference (a .gltf's image) is to its folder first
                    joined = os.path.normpath(os.path.join(relative_to, key)).replace(os.sep, "/")
                    if joined in self.lowered:
                        self.use(self.lowered[joined], source, "names '%s' beside it" % s[:80])
                        continue
                for rel in self.lookup(key, whole, rule_file):
                    self.use(rel, source, "names '%s'" % s[:80])
                if "/" in key and (key in self.folders or (key.startswith(DATA_PREFIX) and any(
                        f.startswith(key + "/") for f in self.folders))):
                    self.name_folder(key, source)

    def name_folder(self, folder, source):
        """A reached file names a folder: a data folder is read whole; a pack folder's stems count as names."""
        if folder in self.named_folders:
            return
        self.named_folders[folder] = source
        if folder.startswith(DATA_PREFIX):
            for sub, rels in list(self.folders.items()):
                if sub == folder or sub.startswith(folder + "/"):
                    for rel in rels:
                        if rel in self.nodes:
                            self.use(rel, source, "reads the folder %s" % folder)

    def scan_code(self, rel):
        text = read_text(self.full(rel))
        if not text:
            return
        strings = strings_of(rel, text)
        if rel.endswith(".gd"):
            for s in strings:
                t = norm(s)
                fixed = re.sub(r"\.[a-z0-9]+$", "", FORMAT.sub("", t)).replace("assets/", "")
                if FORMAT.search(s) and re.search(r"[a-z]{3}", fixed) \
                        and ("/" in t or FILE_EXT.search(FORMAT.sub("x", t))):
                    self.templates.append((rel, s))
                elif SUFFIX.match(s) and FILE_EXT.search(s.lower()):
                    self.suffixes.setdefault(s.lower(), rel)
        self.scan_strings(rel, strings)

    def full(self, rel):
        return self.where.get(rel) or os.path.join(self.root, rel)

    def follow(self, rel):
        full = self.full(rel)
        low = rel.lower()
        folder = os.path.dirname(low)
        for variant, label in self.variants.get(rel, ()):
            self.use(variant, rel, label)
        if low.endswith((".glb", ".gltf")):
            for uri in model_image_uris(full):
                image = os.path.normpath(os.path.join(os.path.dirname(rel), uri)).replace(os.sep, "/")
                if self.known(image):
                    self.use(image, rel, "image the model names (images[].uri)")
        if low.endswith(MODEL_EXTS):
            # What the model's own .import names (use_external/path: a material beside it; ADR 0196 point 2, the import
            # half): a release checkout without it loses the material, and a fresh import falls back to the embedded one.
            if rel + ".import" in self.files:
                for path in set(re.findall(r'res://[^"\n\]]+', read_text(self.full(rel + ".import")) or "")):
                    if not path.startswith("res://.godot/"):
                        for target in self.lookup(norm(path), True):
                            self.use(target, rel, "named by the model's .import")
            stem = os.path.splitext(os.path.basename(low))[0]
            pictures = [name for name in (os.path.basename(other) for other in self.folders.get(folder, ()))
                        if name.lower().startswith(stem + "_") and name.lower().endswith((".jpg", ".jpeg", ".png", ".webp"))]
            own = own_pictures(full, stem, pictures) if pictures and low.endswith(".glb") else None
            inside = []
            for other in self.folders.get(folder, ()):
                if other in self.parent or other == rel or other.endswith(".import") or other.lower().endswith(MODEL_EXTS):
                    continue
                name = os.path.basename(other)
                if name.lower().startswith(stem + "_") and (own is None or name not in pictures or name in own):
                    inside.append((other, None))
                else:
                    inside.append((other, name.encode()))
            carried = names_in(full, [name for _other, name in inside if name]) if not low.endswith(".gltf") else ()
            for other, name in inside:
                if name is None:
                    self.use(other, rel, "texture of the model (%s_*)" % stem)
                elif name in carried:
                    self.use(other, rel, "named inside the model")
        if low.endswith(BINARY_RES_EXTS):
            try:
                with open(full, "rb") as handle:
                    blob = handle.read()
            except OSError:
                blob = b""
            for m in set(RES_BYTES.findall(blob)):
                for target in self.lookup(norm(m.decode("utf-8", "replace")), True):
                    self.use(target, rel, "res:// path inside the resource")
        if low.endswith(TEXT_EXTS):
            text = read_text(full)
            if text:
                self.scan_strings(rel, strings_of(rel, text), relative_to=folder)

    def drain(self):
        while self.queue:
            self.follow(self.queue.popleft())

    def late_rules(self):
        """The rules that need every string: named folders' stems, format strings, derived siblings. True if any marked."""
        before = len(self.parent)
        for folder, source in sorted(self.named_folders.items()):
            if folder.startswith(DATA_PREFIX):
                continue
            for rel in self.folders.get(folder, ()):
                stem = strip_ext(os.path.basename(rel).lower())
                if not rel.endswith(".import") and stem in self.strings:
                    self.use(rel, source, "'%s' in the folder %s it names" % (stem, folder))
        for source, template in self.templates:
            t = norm(template)
            pattern = "".join("(.+?)" if p == "%s" else r"(\d+)" if p == "%d" else re.escape(p)
                              for p in re.split(r"(%[sd])", t))
            anchored = re.compile(("^" if t.startswith("assets/") else "(?:^|/)") + pattern + r"(?:\.[a-z0-9]+)?$")
            for low, rel in self.lowered.items():
                m = anchored.search(low)
                # every part a whole string of a reached file: the part itself, or each of its folders and name (kit/piece)
                if m and all(g.isdigit() or g in self.strings or all(x in self.strings for x in g.split("/"))
                             for g in m.groups()):
                    self.use(rel, source, "format '%s' with %s" % (template[:80], "/".join(m.groups())))
        for rel in list(self.parent):
            base = strip_ext(rel.lower())
            for suffix, source in self.suffixes.items():
                sibling = self.lowered.get(base + suffix)
                if sibling and sibling != rel:
                    self.use(sibling, rel, "derived '%s' (%s)" % (suffix, source))
        return len(self.parent) > before

    def run(self):
        self.drain()
        while self.late_rules():
            self.drain()


# ------------------------------------------------------------------------------------------------------------------------------
# resolvers
# ------------------------------------------------------------------------------------------------------------------------------
def res_rel(path):
    return path[6:] if path.startswith("res://") else path


def add_variant_maps(census, root):
    low = json_of(os.path.join(root, LOW_VARIANTS), {}) or {}
    for canonical, variant in low.items():
        if isinstance(variant, str):
            census.variants[res_rel(canonical)].append((res_rel(variant), "Low texture tier (%s)" % LOW_VARIANTS))
    tiers = (json_of(os.path.join(root, CHARACTER_TIERS), {}) or {}).get("bodies", {})
    for canonical, entry in tiers.items():
        if not isinstance(entry, dict):
            continue
        cap = TIER_CAPS.get(str(entry.get("class", "")), "low")
        for tier in TIER_ORDER[1: TIER_ORDER.index(cap) + 1]:
            if isinstance(entry.get(tier), str):
                census.variants[res_rel(canonical)].append(
                    (res_rel(entry[tier]), "%s texture tier, class %s (%s)" % (tier, entry.get("class"), CHARACTER_TIERS)))


def add_piece_aliases(census, root):
    """data/props/imported_pieces.json: a piece's name names its file (as a whole string, never from a rules file)."""
    pieces = (json_of(os.path.join(root, PIECES), {}) or {}).get("pieces", {})
    models = (json_of(os.path.join(root, PROP_RULES), {}) or {}).get("model_set", {})
    pairs = models.get("light_pairs", {})
    for name, row in pieces.items():
        rel = res_rel(str(row.get("path", "")))
        if census.known(rel):
            key = name.lower()
            census.keys[key].add(rel)
            census.piece_keys.add(key)
            census.whole_only.add(key)
            full = models.get("replaced", {}).get(name, name)
            placed = models.get("light_of", {}).get(full, full)
            target = pairs.get(full, pairs.get(placed))
            if target in pieces:
                variant = res_rel(pieces[target]["path"])
                census.variants[rel].append((variant, "Light pair of piece %s" % name))
        lods = row.get("lod")
        if isinstance(lods, dict):
            lods = list(lods.values())
        if isinstance(lods, str):
            lods = [lods]
        for lod in lods or ():
            lod_rel = res_rel(str(lod))
            if census.known(lod_rel):
                label = "lod of piece %s" % name
                if row.get("light_levels"):
                    census.variants[rel].append((lod_rel, label))
                else:
                    census.use(lod_rel, "imported_pieces:" + name, label)
        prepared = res_rel(str(row.get("on_rock", "")))
        if census.known(prepared):
            census.use(prepared, "imported_pieces:" + name, "piece %s on rock" % name)
    return pieces


def apply_asset_list(census, pieces, asset_list):
    """The asset list's statuses: drawn, may and named are uses."""
    n = 0
    for name, row in (asset_list or {}).get("pieces", {}).items():
        status = row.get("status")
        path = res_rel(str(row.get("path") or pieces.get(name, {}).get("path", "")))
        if status in ("drawn", "may"):
            label = "asset list: %s, %s rooms%s" % (status, row.get("rooms", 0) or row.get("may_rooms", 0),
                                                     (" (" + ", ".join(sorted(row.get("by", {}))[:3]) + ")") if row.get("by") else "")
        elif status == "named":
            label = "asset list: named by %s" % ", ".join(row.get("named_by", [])[:3])
        else:
            continue
        n += census.use(path, "asset-list:" + name, label)
    return n


def apply_zones(census, root):
    zones = (json_of(os.path.join(root, ZONES), {}) or {}).get("zones", {})
    n = 0
    for key, entry in zones.items():
        named = str(entry.get("painting", key + ".jpg")) if isinstance(entry, dict) else key + ".jpg"
        n += census.use("%s/%s" % (ZONE_PAINTINGS, named), "resolver:zone_book", "painting of zone '%s' (%s)" % (key, ZONES))
        n += census.use("%s/%s.mp3" % (ZONE_PAINTINGS, key), "resolver:zone_book", "music of zone '%s' (%s)" % (key, ZONES))
    return n


def apply_sounds(census, root):
    sounds = (json_of(os.path.join(root, SOUNDS), {}) or {}).get("sounds", {})
    n = 0
    for sid, entry in sounds.items():
        for name in (entry.get("files") or []) if isinstance(entry, dict) else []:
            n += census.use("%s/%s" % (SOUND_FILES, name), "resolver:sound_catalogue", "file of sound '%s' (%s)" % (sid, SOUNDS))
    return n


def tokens_of(path):
    """CreatureCatalogue.tokens_of(): the words of the folder's and the file's names, runs of capitals starting a word."""
    source = os.path.basename(os.path.dirname(path)) + " " + os.path.splitext(os.path.basename(path))[0]
    tokens, current, prev_lower = [], "", False
    for ch in source:
        letter = ch.upper() != ch.lower()
        if not letter and not ch.isdigit():
            if current:
                tokens.append(current.lower())
                current = ""
            prev_lower = False
            continue
        if letter and ch == ch.upper() and prev_lower and current:
            tokens.append(current.lower())
            current = ""
        current += ch
        prev_lower = letter and ch == ch.lower()
    if current:
        tokens.append(current.lower())
    return tokens


class Creatures:
    """The bodies CreatureCatalogue (src/runtime/data/creature_catalogue.gd) can pick for some creature's name."""

    def __init__(self, table, models):
        self.table = table
        self.community = set(table.get("community_models", []))
        self.by_token = collections.defaultdict(list)
        for path in sorted(models):
            if "/players/" in path:
                continue
            for tok in tokens_of(path):
                if path not in self.by_token[tok]:
                    self.by_token[tok].append(path)

    @staticmethod
    def carries_any(path, words):
        toks = tokens_of(path)
        return any((str(w).startswith("/") and str(w) in path) or str(w).lower() in toks for w in words)

    def pool(self, wanted, excluded=()):
        out = []
        for w in wanted or ():
            for path in self.by_token.get(str(w).lower(), ()):
                if path not in out and not self.carries_any(path, excluded):
                    out.append(path)
        return out

    def rank(self, path):
        if "/tripo/" in path:
            return 2
        return 1 if "/meshy/" in path and os.path.splitext(os.path.basename(path))[0] not in self.community else 0

    def best(self, pool):
        """best_made(): only the best source of a pool (Tripo, then our Meshy, then the rest)."""
        if not pool:
            return []
        top = max(self.rank(p) for p in pool)
        return [p for p in pool if self.rank(p) == top]

    def reach(self, wanted, excluded, named_first, sexed=True):
        """Every body pick_sexed() (or, unsexed, pick_model()) can return for some name, a woman's or not."""
        if not sexed:
            pool = self.pool(wanted, excluded)
            return list(pool) if named_first else self.best(pool)
        women = [p for p in self.pool(wanted, excluded) if "female" in tokens_of(p)]
        men = self.pool(wanted, list(excluded) + ["female"])
        out = []
        for pool in (women, men, [] if men else self.pool(wanted, excluded)):
            out += list(pool) if named_first else self.best(pool)
        return out

    def resolve(self):
        """{model path: label} of every body the catalogue's own pick can reach."""
        out = {}
        for name, entry in self.table.get("archetypes", {}).items():
            if not isinstance(entry, dict):
                continue
            ex, nf = entry.get("exclude", []), bool(entry.get("named_first", False))
            own = self.reach(entry.get("female_models", []), ex, nf) + self.reach(entry.get("models", []), ex, nf)
            for p in own:
                out.setdefault(p, "archetype '%s'" % name)
            if own:
                continue
            stand = entry.get("stand_in") if isinstance(entry.get("stand_in"), dict) else {}
            borrowed = self.reach(stand.get("models", []), stand.get("exclude", []), False, sexed=False)
            for p in borrowed:
                out.setdefault(p, "archetype '%s' stand-in" % name)
        neutral = self.table.get("neutral", {})
        for p in self.pool(neutral.get("models", []), neutral.get("exclude", [])):
            out.setdefault(p, "townsfolk (neutral)")
        return out


def mob_example(mobs, entry):
    """A mob of mobs.json whose name says one of the archetype's words, for the reason."""
    words = {str(w).lower() for k in ("names", "plain_names", "weak_names") for w in entry.get(k, [])}
    for key in mobs:
        if words & set(re.split(r"[^a-z'-]+", key.lower())):
            return key
    return ""


def apply_creatures(census, root):
    table = json_of(os.path.join(root, CREATURE_TABLE), {}) or {}
    models = [rel for rel in census.files if rel.startswith(CREATURE_ROOT + "/") and not rel.endswith(".import")
              and rel.lower().endswith(MODEL_EXTS)]
    reached = Creatures(table, models).resolve()
    mobs = (json_of(os.path.join(root, MOBS), {}) or {}).get("mobs", {})
    archetypes = table.get("archetypes", {})
    for rel, label in sorted(reached.items()):
        name = re.findall(r"'([^']+)'", label)
        example = mob_example(mobs, archetypes.get(name[0], {})) if name and name[0] in archetypes else ""
        census.use(rel, "lister:creature_catalogue", label + (" (e.g. mob '%s')" % example if example else ""))
    for rel in models:
        census.listed[rel] = ("creature_catalogue", "listed by the catalogue's scan, offered by the Mob panel (F7) and the "
                                                    "creature gallery for a hand choice; no archetype's pick reaches it")
    return len(reached)


# ------------------------------------------------------------------------------------------------------------------------------
# build
# ------------------------------------------------------------------------------------------------------------------------------
def chain_of(census, rel, limit=12):
    out, seen = [], set()
    while rel in census.parent and rel not in seen and len(out) < limit:
        seen.add(rel)
        source, label = census.parent[rel]
        out.append("%s: %s" % (source, label))
        rel = source
    return out


def census_of(root, packs, world=(), not_in=(), tracked=None, asset_list=None, library=None, unread=CATALOGUE_FILES):
    """The rows {rel: {pack, path, bytes, status, reason, chain}} of every pack file, and the run's notes. `library`:
    (files, where) of library_files(), the library's files beside this checkout's (a release checkout lacks most).
    `unread`: data files whose naming of a model does not count (asset_list.CATALOGUE_FILES: lists of all models)."""
    files, where = pack_files(root, packs, not_in), {}
    if library:
        lib_files, where = library
        files = {**lib_files, **files}
    if tracked is None:
        tracked = subprocess.run(["git", "ls-files", "-z"], cwd=root, capture_output=True, text=True,
                                 check=True).stdout.split("\0")
    code, data = git_files(root, tracked)
    data = [f for f in data if f not in unread]
    c = Census(root, files, data, where)
    pieces = add_piece_aliases(c, root)
    add_variant_maps(c, root)
    for canonical in sorted(set(c.variants) & set(tracked)):
        for variant, label in c.variants[canonical]:
            c.use(variant, canonical, label)
    roots = code + world_roots(root, world)
    for rel in roots:
        c.scan_code(rel)
    notes = {"roots": len(roots), "templates": len(c.templates), "suffixes": sorted(c.suffixes)}
    notes["asset_list"] = apply_asset_list(c, pieces, asset_list)
    notes["zones"] = apply_zones(c, root)
    notes["sounds"] = apply_sounds(c, root)
    notes["creatures"] = apply_creatures(c, root)
    c.run()
    primary = set(c.parent)
    # Second reach: what only a lister's listing reaches (and what follows from it: its textures, its tiers).
    for rel, (lister, label) in sorted(c.listed.items()):
        c.use(rel, "lister:" + lister, label)
    c.run()
    notes["data_reached"] = sum(1 for r in data if r in primary)
    notes["data_unreached"] = sorted(r for r in data if r not in primary)
    rows = {}
    for rel, (pack, size) in sorted(files.items()):
        row = {"pack": pack, "path": rel, "bytes": size}
        if rel in primary:
            chain = chain_of(c, rel)
            row.update(status="used", reason=chain[0] if chain else "", chain=chain)
        elif rel in c.parent:
            chain = chain_of(c, rel)
            lister = c.listed.get(rel, ("",))[0] or next(
                (step.split(":")[1] for step in chain if step.startswith("lister:")), "?")
            row.update(status="listed-only", reason="listed-only (%s): %s" % (lister, chain[0] if chain else ""), chain=chain)
        elif rel.endswith(".import"):
            row.update(status="import-sidecar", reason="")
        elif is_licence(rel):
            row.update(status="licence/readme", reason="")
        else:
            row.update(status="unreferenced", reason="")
        rows[rel] = row
    used_folders = collections.Counter()
    for rel, row in rows.items():
        if row["status"] == "used":
            parts = rel.split("/")
            for i in range(1, len(parts)):
                used_folders["/".join(parts[:i])] += 1
    for rel, row in rows.items():
        if row["status"] == "import-sidecar":
            src = rows.get(rel[: -len(".import")])
            row["follows"] = src["status"] if src else "unreferenced"
            row["reason"] = "source %s: %s" % (rel[: -len(".import")], src["status"] if src else "missing")
        elif row["status"] == "licence/readme":
            n = used_folders.get(os.path.dirname(rel), 0)
            row["follows"] = "used" if n else "unreferenced"
            row["reason"] = "folder %s: %d used files" % (os.path.dirname(rel), n)
    gdignored = [os.path.dirname(r) for r in files if os.path.basename(r) == ".gdignore"]
    for rel, row in rows.items():
        hit = next((g for g in gdignored if rel.startswith(g + "/")), None)
        if hit and row["status"] == "used":
            row["gdignored"] = hit
    return rows, notes


def shipped(row):
    """Whether a row stays in a release that ships only `used` (sidecars and licences follow)."""
    return row["status"] == "used" or row.get("follows") == "used"


def mb(n):
    return "%.1f" % (n / 1e6)


def summary(rows):
    """{pack: {status: [files, bytes]}, plus "kept" and "all" bytes}."""
    out = {}
    for row in rows.values():
        p = out.setdefault(row["pack"], {s: [0, 0] for s in STATUSES} | {"kept": 0, "all": 0})
        p[row["status"]][0] += 1
        p[row["status"]][1] += row["bytes"]
        p["all"] += row["bytes"]
        p["kept"] += row["bytes"] if shipped(row) else 0
    return out


def markdown(rows, notes, made=""):
    s = summary(rows)
    lines = ["# Asset census %s" % made, "",
             "Every file of the store packs (the world pack apart): does a code path of the game reach it (ADR 0193, "
             "tools/asset_census.py)? Sizes are the store's raw bytes; a .import and a licence go with their source and "
             "folder. Roots %d; data files reached %d, not reached %d; format strings %d; asset-list pieces %d (list %s); "
             "zone paintings %d; catalogue bodies %d." % (
                 notes.get("roots", 0), notes.get("data_reached", 0), len(notes.get("data_unreached", [])),
                 notes.get("templates", 0), notes.get("asset_list", 0), notes.get("asset_list_release") or "none",
                 notes.get("zones", 0), notes.get("creatures", 0)), "",
             "## Per pack (MB, files)", "",
             "| pack | used | listed-only | unreferenced | sidecars | licence | total | release if only used | leaves |",
             "|---|---|---|---|---|---|---|---|---|"]
    tot = {"all": 0, "kept": 0, "listed": 0}
    for pack in sorted(s):
        p = s[pack]
        cell = {k: "%s (%d)" % (mb(p[k][1]), p[k][0]) for k in STATUSES}
        tot["all"] += p["all"]
        tot["kept"] += p["kept"]
        tot["listed"] += p["listed-only"][1]
        lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            pack, cell["used"], cell["listed-only"], cell["unreferenced"], cell["import-sidecar"], cell["licence/readme"],
            mb(p["all"]), mb(p["kept"]), mb(p["all"] - p["kept"])))
    lines += ["", "Total %s MB. A release shipping only `used` (with their sidecars and licences): %s MB; %s MB would leave, "
              "%s MB of it listed-only (the user's call)." % (mb(tot["all"]), mb(tot["kept"]), mb(tot["all"] - tot["kept"]),
                                                             mb(tot["listed"])), "",
              "## Folder listers and resolvers", ""]
    for name, (code, folder, what) in LISTERS.items():
        lines.append("- %s (`%s`) lists %s: %s." % (name, code, folder, what))
    for name, (code, what) in RESOLVERS.items():
        lines.append("- %s (`%s`): %s." % (name, code, what))
    lines.append("- Derived sibling suffixes from scripts: %s." % ", ".join("`%s`" % x for x in notes.get("suffixes", [])))
    unreached = notes.get("data_unreached", [])
    if unreached:
        lines += ["", "Data files of git no game file names (not roots: tool inputs or records): " +
                  ", ".join("`%s`" % x for x in unreached[:60]) + (" ..." if len(unreached) > 60 else "") + "."]
    gd = sorted((r for r in rows.values() if r.get("gdignored")), key=lambda r: -r["bytes"])
    if gd:
        lines += ["", "## Used, but under a .gdignore folder (%d files, %s MB)" % (len(gd), mb(sum(r["bytes"] for r in gd))), "",
                  "Godot does not import these: a load() of them fails, only FileAccess reads them.", ""]
        lines += ["- `%s` (%s MB): %s" % (r["path"], mb(r["bytes"]), r["reason"]) for r in gd[:15]]
    sidecars = collections.defaultdict(int)
    for row in rows.values():
        if row["status"] == "import-sidecar":
            sidecars[row["path"][: -len(".import")]] += row["bytes"]
    for pack in sorted(s):
        for status in ("unreferenced", "listed-only"):
            sel = sorted((r for r in rows.values() if r["pack"] == pack and r["status"] == status), key=lambda r: -r["bytes"])
            if not sel:
                continue
            lines += ["", "## %s, %s: the 30 largest (of %d, %s MB)" % (pack, status, len(sel), mb(sum(r["bytes"] for r in sel))), ""]
            lines += ["- `%s` %s MB" % (r["path"], mb(r["bytes"] + sidecars.get(r["path"], 0))) for r in sel[:30]]
    return "\n".join(lines) + "\n"


def default_out():
    return os.path.join(paths.storage(), "tmp", "asset-census")


def default_asset_list():
    return os.path.join(paths.storage(), "asset-list", "latest.json.gz")


def cmd_build(a):
    out = a.out or default_out()
    packs, world, not_in = store_packs()
    al_path = a.asset_list or default_asset_list()
    asset_list = json_of(al_path) if os.path.exists(al_path) else None
    if asset_list is None:
        print("asset census: no asset list at %s (tools/asset_list.py build): prop pieces by their names only" % al_path,
              file=sys.stderr)
    rows, notes = census_of(ROOT, packs, world, not_in, asset_list=asset_list, library=library_files(ROOT))
    notes["asset_list_file"] = al_path if asset_list else ""
    notes["asset_list_release"] = (asset_list or {}).get("release", "")
    made = datetime.date.today().isoformat()
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "census.json"), "w") as handle:
        json.dump({"schema": SCHEMA, "made": made, "notes": notes, "files": rows}, handle, indent=0, sort_keys=True)
    with open(os.path.join(out, "census.md"), "w") as handle:
        handle.write(markdown(rows, notes, made))
    s = summary(rows)
    print("asset census: %d files, %s MB; release if only used %s MB; %s" % (
        len(rows), mb(sum(p["all"] for p in s.values())), mb(sum(p["kept"] for p in s.values())), out))
    for pack in sorted(s):
        p = s[pack]
        print("  %-16s used %7s  listed-only %6s  unreferenced %7s  (MB)" % (pack, mb(p["used"][1]), mb(p["listed-only"][1]),
                                                                            mb(p["unreferenced"][1])))
    return 0


def load_census(path):
    path = path or os.path.join(default_out(), "census.json")
    if not os.path.exists(path):
        print("asset census: no census at %s (tools/asset_census.py build)" % path, file=sys.stderr)
        sys.exit(2)
    with open(path) as handle:
        return json.load(handle)["files"]


def cmd_why(a):
    rows = load_census(a.census)
    rel = res_rel(a.path)
    if os.path.isabs(rel) and rel.startswith(ROOT + "/"):
        rel = rel[len(ROOT) + 1:]
    row = rows.get(rel)
    if row is None:
        print("%s: not a file of the packs" % rel)
        return 1
    print("%s (%s, %s MB): %s" % (rel, row["pack"], mb(row["bytes"]), row["status"]))
    for step in row.get("chain") or ([row["reason"]] if row.get("reason") else []):
        print("  <- " + step)
    return 0


def cmd_unused(a):
    rows = load_census(a.census)
    sel = sorted((r for r in rows.values() if r["status"] in ("unreferenced", "listed-only") and (not a.pack or r["pack"] == a.pack)),
                 key=lambda r: -r["bytes"])
    for r in sel:
        print("%8s MB  %-13s %s" % (mb(r["bytes"]), r["status"], r["path"]))
    print("%d files, %s MB" % (len(sel), mb(sum(r["bytes"] for r in sel))))
    return 0


def release_problems(rows, root, packs, release_mode, library=None):
    """The release set against the census (FEAT.440, ADR 0196): (failures, notes). Fails: a used file the release set
    lacks; a listed file the library lacks; in a release checkout, a pack file here the release set does not hold; a
    released file nothing reaches that no `# reserved: PURPOSE` keeps (FEAT.507: an unused model cannot ship unnoticed,
    the user, 2026-12-04: "do not push the models into the release"). `library`: the store's files ({rel: ...}); a file
    on disk that neither it nor a release list holds is a leftover of an older pull (FEAT.507: the meshy-rustic
    *_Image_1.jpg), noted, never a release failure (tools/store.sh pull takes it away)."""
    fails, notes, retire, extra, stray = [], [], [], [], []
    by_pack = collections.defaultdict(dict)
    for rel, row in rows.items():
        by_pack[row["pack"]][rel] = row
    for name, folder, _names in packs:
        chosen = release_set.listed(root, name)
        if chosen is None:
            notes.append("pack %s has no list (%s/%s.txt): a release holds it whole" % (name, release_set.RELEASE_DIR, name))
            continue
        names = {rel[len(folder) + 1:]: rel for rel in by_pack.get(name, {})}
        reserved = release_set.reservations(root, name)
        held = release_set.members(names, chosen)
        for p in sorted(chosen - set(names)):
            fails.append("%s/%s: in %s/%s.txt, but the library has no such file" % (folder, p, release_set.RELEASE_DIR, name))
        for p, rel in sorted(names.items()):
            row = by_pack[name][rel]
            if library and rel not in library and p not in chosen:
                stray.append(rel)
                continue
            if row["status"] == "used" and p not in held:
                fails.append("%s: used (%s), not in the release set: tools/asset_census.py check --add-missing" % (
                    rel, row.get("reason", "")[:120]))
            elif p in chosen and row["status"] == "unreferenced" and p not in reserved:
                retire.append(rel)
            if release_mode and p not in held and os.path.isfile(os.path.join(root, rel)):
                extra.append(rel)
    if extra:
        fails.append("%d pack files in this release checkout are not in the release set, e.g. %s: tools/store.sh pull "
                     "--local takes the library's copies away (a new file goes to the release through tools/assets.py; "
                     "a model maker works in a library checkout, pull --library)" % (len(extra), ", ".join(extra[:3])))
    for rel in retire:
        fails.append("%s: in the release set, but nothing reaches it: out of the release (tools/assets.py retire; the file "
                     "stays in the store's pool), or `# reserved: PURPOSE` on its line" % rel)
    if stray:
        notes.append("%d files here that no store pack version holds (leftovers of an older pull: tools/store.sh pull takes "
                     "them away), e.g. %s" % (len(stray), ", ".join(stray[:3])))
    return fails, notes


def checkout_asset_list(root=None):
    """The asset list built from THIS checkout's own bake outputs (data/world: the release bake the package just made, or
    the one the checkout pulled), or None where they are missing or unreadable. Pure Python, no Godot (asset_list.py)."""
    root = root or ROOT
    world = os.path.join(root, "data", "world")
    if not os.path.isdir(world):
        return None
    try:
        import asset_list
        return asset_list.generate(world, paths.map_path(), root=root, release="checkout")
    except Exception as err:  # a missing map or output: the stored list (or the 75 below) answers
        print("asset census check: could not build the asset list from %s: %s" % (world, err), file=sys.stderr)
        return None


def resolve_asset_list(explicit, build=checkout_asset_list, stored=None):
    """(asset list or None, how it was got). A named file first, then this checkout's bake outputs, then the list the last
    landing wrote (stale for a branch that moves a rule or a map edit: it says so). Never silently nothing (FEAT.440 review,
    finding 2: rule-placed pieces, side pieces, portals, sockets and mouth frames are used only through this list)."""
    if explicit:
        return (json_of(explicit), "file " + explicit) if os.path.exists(explicit) else (None, "")
    built = build()
    if built is not None:
        return built, "built from this checkout's bake outputs"
    path = stored or default_asset_list()
    if os.path.exists(path):
        old = json_of(path)
        return old, "the stored list of release %s (older than this checkout: pieces its rules or map edits add are unseen)" % (
            (old or {}).get("release", "?"))
    return None, ""


def cmd_check(a):
    """The census over the library, then release_problems(); --add-missing puts the used files the set lacks in it."""
    packs, world, not_in = store_packs()
    library = library_files(ROOT)
    lacking = missing_manifests(ROOT)
    if lacking is None or lacking:
        print("asset census check: %s: no verdict (exit 75; run tools/store.sh pull)" % (
            "data/store.json names packs but there is no store checkout at the path this machine uses" if lacking is None else
            "the store checkout lacks the manifest of pack(s) %s (data/store.json names a newer version than it holds)" % ", ".join(lacking)),
              file=sys.stderr)
        return 75
    if not library[0]:
        print("asset census check: no store checkout or record here: nothing to check")
        return 0
    asset_list, how = resolve_asset_list(a.asset_list)
    if asset_list is None:
        print("asset census check: no asset list (none built from data/world, none stored): the pieces rules, side kits, portals, "
              "sockets and mouth frames use are unseen, so no verdict (exit 75; tools/asset_list.py build)", file=sys.stderr)
        return 75
    print("asset census check: asset list %s" % how)
    rows, _notes = census_of(ROOT, packs, world, not_in, asset_list=asset_list, library=library)
    if a.add_missing:
        added = collections.Counter()
        for name, folder, _names in packs:
            chosen = release_set.listed(ROOT, name)
            if chosen is None:
                continue
            want = {r["path"][len(folder) + 1:] for r in rows.values() if r["pack"] == name and r["status"] == "used"}
            names = [r["path"][len(folder) + 1:] for r in rows.values() if r["pack"] == name]
            new = want - release_set.members(names, chosen)
            if new:
                release_set.write(ROOT, name, folder, chosen | new)
                added[name] = len(new)
        for name, n in sorted(added.items()):
            print("added %d used files to %s/%s.txt" % (n, release_set.RELEASE_DIR, name))
    fails, notes = release_problems(rows, ROOT, packs, release_set.mode(ROOT) == "release", library=library[0])
    for n in notes:
        print("note: " + n)
    for f in fails[:60]:
        print("FAIL " + f)
    if len(fails) > 60:
        print("FAIL ... and %d more" % (len(fails) - 60))
    print("asset census check: %d files, %d problems (a %s checkout)" % (len(rows), len(fails), release_set.mode(ROOT)))
    return 1 if fails else 0


def main(argv=None):
    if hasattr(signal, "SIGPIPE"):
        signal.signal(signal.SIGPIPE, signal.SIG_DFL)  # `unused | head` ends quietly
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    b.add_argument("--out", default="")
    b.add_argument("--asset-list", default="")
    w = sub.add_parser("why")
    w.add_argument("path")
    w.add_argument("--census", default="")
    u = sub.add_parser("unused")
    u.add_argument("--pack", default="")
    u.add_argument("--census", default="")
    k = sub.add_parser("check")
    k.add_argument("--asset-list", default="")
    k.add_argument("--add-missing", action="store_true")
    a = ap.parse_args(argv)
    return {"build": cmd_build, "why": cmd_why, "unused": cmd_unused, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
