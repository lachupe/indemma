#!/usr/bin/env python3
"""Splits one full Godot export into the release's packs and writes their manifest (FEAT.418, ADR 0177).

    python3 tools/release/packer.py --pck FULL.pck --out DIR --engine PLATFORM=FILE [--engine PLATFORM=FILE..]
        [--launcher launcher.pck] [--map SEED] [--previous OLD/packs/manifest.json] [--date YYYY.MM.DD] [--release NAME]

The packs are the same bytes on every platform; one release holds them once and one engine per platform
(`engine-<PLATFORM>`, its files given with --engine in order, the executable first, all of them flat in DIR beside the
packs as they are flat on GitHub Releases). The manifest is the release's one manifest, kind "base", platform "".

One export of the whole project (tools/release/build.sh) gives one .pck that is known to start. This reads its
directory and gives every file to the pack tools/release/packs.json names for its source: an imported file's `.import`
and the files under .godot/imported it names go with the source, a converted resource's `.remap` and the file under
.godot/exported it names likewise, and the rest of .godot (project.binary, the uid and class caches, the extension
list) stays in the code pack, the one Godot loads at start. A file whose source no release ships (`never`) is left out
and counted. The code pack is written as DIR/indemma.pck, beside the executable, the others as DIR/packs/<name>.pck.
playdata's files get their top-level "version" set to the pack's version (FEAT.417 reads it as the base of a player's
overlay).

Only the release set ships (FEAT.440, ADR 0196): a store pack's file (under a store folder, not tracked by git) that
the release set (tools/store_check.py release_set_files: data/release/<pack>.txt over the library's manifests) does not
hold is left out, so a release comes out the same from a release checkout or a library checkout. A release-set file
the export does not carry is named (a checkout missing a pulled file). The closed files (tools/assets.py release,
"closed": redistribution not allowed) travel only inside the packs, never as loose files; their count per pack is said.

A pack's version is "<name>-<date>-<n>". With --previous, a pack whose content is the same as there keeps its version,
so an update downloads only what changed; a changed one gets the next n for the date. Content is the pack's paths and
bytes with Godot's random node ids left out (canonical: every import of a model draws new ones, FIX.802); a pack whose
content is the same but whose bytes are not ships the previous build's file (beside its manifest), so one version is
always one set of bytes.
"""
import argparse
import datetime
import hashlib
import json
import mmap
import os
import re
import struct
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(1, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(2, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "tools"))
import packs as pack_rules  # noqa: E402
import shader_materials  # noqa: E402

MAGIC = 0x43504447  # "GDPC"
FORMATS = (3, 4)  # 4.7.2 writes 4; the directory entry is the same in both
FORMAT = 4
REL_FILEBASE = 2
ALIGN = 16  # as Godot aligns them
CODE_FILE = "indemma.pck"
SHIPPED_MAP = "data/map"
PLAYDATA = "playdata"
ENGINE = "engine"
LAUNCHER = "launcher"
GODOT_DIR = ".godot/"
BAKED_SHADERS = ".godot/shader_cache/SceneForwardClusteredShaderRD/"
BAKED_MOBILE = ".godot/shader_cache/SceneForwardMobileShaderRD/"
SHADER_CACHE = ".godot/shader_cache/"
RENDERERS = (("Forward+", BAKED_SHADERS), ("Mobile", BAKED_MOBILE))
BAKER_FAILED = ("Unable to retrieve SPIR-V data for shader.", "Failed to compile code to native for SPIR-V.")
SHADER_CACHE_HEADER = (b"GDSC", 4)
SHADER_CONTAINER = (b"GRSC", 2)
CONTAINER_HEADER_BYTES = 20
REFLECTION_PADDING = (60, 64)
TARGET = re.compile(r'^\s*(?:path(?:\.[a-z0-9_]+)?|dest_files)\s*=\s*(.+)$', re.M)
RES = re.compile(r'"res://([^"]+)"')


class NotAPack(SystemExit):
    pass


class Entry:
    """One file of a pack: its bytes given, or a slice of a mapped pack read when asked for; `md5` as a pack's
    directory holds it."""

    def __init__(self, path, data=None, source=None, offset=0, size=0, md5=None):
        self.path = path
        self._data = data
        self.source = source
        self.offset = offset
        self.size = len(data) if data is not None else size
        self.md5 = md5

    @property
    def data(self):
        if self._data is not None:
            return self._data
        return self.source[self.offset:self.offset + self.size]

    @data.setter
    def data(self, value):
        self._data = value
        self.size = len(value)
        self.md5 = None


class Pack:
    """A mapped pack: `blob`, the `godot` version, its `files` (Entry) and where its directory starts and ends."""

    def __init__(self, blob, godot, files, dir_offset, dir_end):
        self.blob = blob
        self.godot = godot
        self.files = files
        self.dir_offset = dir_offset
        self.dir_end = dir_end


def read_header(blob, where, at=0):
    """The Godot version, the offset the entries count from and the directory's offset of the pack header at `at`."""
    magic, version, major, minor, patch, flags, file_base, dir_offset = struct.unpack_from("<6I2Q", blob, at)
    if magic != MAGIC:
        raise NotAPack(f"{where}: not a Godot pack")
    if version not in FORMATS:
        raise NotAPack(f"{where}: pack format {version}, this reads {FORMATS}")
    if flags & 1:
        raise NotAPack(f"{where}: encrypted directory")
    return (major, minor, patch), file_base if flags & REL_FILEBASE else 0, dir_offset


def read_directory(blob, at, base, where, source=None):
    """The entries of the directory at `at`, their offsets counted from the pack's start, and the directory's end."""
    (count,) = struct.unpack_from("<I", blob, at)
    at += 4
    files = []
    for _ in range(count):
        (length,) = struct.unpack_from("<I", blob, at)
        at += 4
        name = blob[at:at + length].rstrip(b"\0").decode()
        at += length
        offset, size, md5, file_flags = struct.unpack_from("<2Q16sI", blob, at)
        at += 36
        if file_flags:
            raise NotAPack(f"{where}: {name} has flags {file_flags} (encrypted or a removal)")
        files.append(Entry(name.removeprefix("res://"), source=source, offset=base + offset, size=size, md5=md5))
    return files, at


def open_pck(path):
    """The Pack at `path` (Godot 4, format 3 or 4, directory at the end), or NotAPack naming why it is not one."""
    try:
        with open(path, "rb") as handle:
            blob = mmap.mmap(handle.fileno(), 0, access=mmap.ACCESS_READ)
        godot, base, dir_offset = read_header(blob, path)
        files, dir_end = read_directory(blob, dir_offset, base, path, blob)
    except (struct.error, ValueError) as error:
        raise NotAPack(f"{path}: not a whole Godot pack ({error})") from None
    cut = next((entry.path for entry in files if entry.offset + entry.size > len(blob)), None)
    if cut is not None:
        raise NotAPack(f"{path}: {cut} lies past the pack's end")
    return Pack(blob, godot, files, dir_offset, dir_end)


def read_pck(path):
    """The Godot version and the files of the pack at `path`, paths without res://."""
    pack = open_pck(path)
    return pack.godot, pack.files


def write_pck(path, godot, files):
    """A format 4 pack of the entries, data aligned, directory at the end; returns its bytes on disk."""
    header = 4 * 6 + 8 * 2 + 4 * 16
    start = header + (-header % ALIGN)
    directory = bytearray(struct.pack("<I", len(files)))
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(b"\0" * start)
        offset = 0
        for entry in files:
            data = entry.data
            handle.write(data)
            name = entry.path.encode()
            name += b"\0" * (4 - len(name) % 4)
            directory += struct.pack("<I", len(name)) + name
            directory += struct.pack("<2Q", offset, len(data)) + hashlib.md5(data).digest()
            directory += struct.pack("<I", 0)
            padding = -len(data) % ALIGN
            handle.write(b"\0" * padding)
            offset += len(data) + padding
        dir_offset = start + offset
        handle.write(directory)
        handle.seek(0)
        handle.write(struct.pack("<6I2Q", MAGIC, FORMAT, *godot, REL_FILEBASE, start, dir_offset))
    return dir_offset + len(directory)


def sources(files):
    """Each .godot file an .import or .remap names, to the source it was made from."""
    made_from = {}
    for entry in files:
        for suffix in (".import", ".remap"):
            if entry.path.endswith(suffix):
                source = entry.path[:-len(suffix)]
                text = entry.data.decode(errors="replace")
                for line in TARGET.findall(text):
                    for target in RES.findall(line):
                        if target.startswith(GODOT_DIR):
                            made_from[target] = source
    return made_from


def source_of(path, made_from):
    if path in made_from:
        return made_from[path]
    for suffix in (".import", ".remap", ".uid"):
        if path.endswith(suffix):
            return path[:-len(suffix)]
    return path


NOT_EXPORTED = (".txt", ".md", ".py", ".html")  # licences, notes, tools: in the release set, never a Godot resource


class ReleaseSet:
    """Which store files a release ships: `held` the release set's checkout paths, `folders` the store folders (with a
    trailing /), `tracked` the git-tracked paths (never a store file, so never filtered)."""

    def __init__(self, held, folders, tracked):
        self.held = set(held)
        self.folders = tuple(folders)
        self.tracked = set(tracked)

    def ships(self, source):
        return source in self.held or source in self.tracked or not source.startswith(self.folders)

    def missing(self, files, made_from):
        """The release set's paths the export carries neither as a file nor as the source of one. Files Godot never
        exports are not counted: documents (NOT_EXPORTED) and a .gltf's buffer (.bin), which its import consumes."""
        present = {e.path for e in files} | {source_of(e.path, made_from) for e in files}
        return sorted(p for p in self.held - present if not p.endswith(NOT_EXPORTED)
                      and not (p.endswith(".bin") and p[:-4] + ".gltf" in self.held))


def load_release_set(rules, root=pack_rules.ROOT):
    """The ReleaseSet of this checkout and its store (the library's manifests)."""
    sys.path.insert(0, os.path.join(root, "tools"))
    import store_check  # noqa: E402 (heavy; only a real build needs it)
    off = store_check.house_pack.faults(root, store_check.load_record(root) or {})
    if off:
        raise SystemExit("packer: the house materials' table is not the recorded pack's: " + "; ".join(off))
    held = set().union(*store_check.release_set_files(root).values())
    folders = [folder for folder, _ in rules.folders]
    return ReleaseSet(shipped(held, rules), folders, pack_rules.tracked(root))


def shipped(paths, rules):
    """The paths a release ships: the release set less what packs.json's `never` names (a store file the bake writes
    for itself, such as the world's JSON beside its binary twin)."""
    return {path for path in paths if rules.which(path) != pack_rules.NEVER}


def assign(files, rules, extras=None, release_set=None):
    """pack name to its entries, the paths left out (never shipped), and the paths outside the release set."""
    extras = extras or {}
    made_from = sources(files)
    out = {}
    left_out = []
    outside = []
    for entry in files:
        if entry.path.startswith(GODOT_DIR) and entry.path not in made_from:
            out.setdefault(pack_rules.CODE, []).append(entry)
            continue
        source = source_of(entry.path, made_from)
        if release_set is not None and not release_set.ships(source):
            outside.append(entry.path)
            continue
        pack = next((name for folder, name in extras.items() if source.startswith(folder)), None)
        pack = pack or rules.which(source)
        if pack == pack_rules.NEVER:
            left_out.append(entry.path)
        else:
            out.setdefault(pack, []).append(entry)
    return out, left_out, outside


def closed_count(grouped, closed, made_from):
    """pack name to how many of its entries come from a closed file."""
    closed = set(closed)
    return {name: n for name, entries in grouped.items()
            if (n := sum(1 for e in entries if e.path in closed or source_of(e.path, made_from) in closed))}


def load_closed(root=pack_rules.ROOT):
    import subprocess
    done = subprocess.run([sys.executable, os.path.join(root, "tools/assets.py"), "release", "--json"], cwd=root,
                          capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit(f"packer: tools/assets.py release --json failed ({done.returncode}): {done.stderr.strip()}")
    return json.loads(done.stdout)["closed"]


def loose_files(out_dir, engine, expected=()):
    """Files in out_dir, outside packs/, that are neither engine files, the code pack nor the build's own."""
    known = set(engine) | {CODE_FILE} | set(expected)
    return sorted(f for f in os.listdir(out_dir) if f != "packs" and f not in known)


def stamp(entry, version):
    data = json.loads(entry.data)
    if not isinstance(data, dict):
        raise SystemExit(f"{entry.path}: not a JSON object, no version to stamp")
    data["version"] = version
    entry.data = json.dumps(data, ensure_ascii=False, indent="\t").encode() + b"\n"


def sha256_of(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


# Godot 4.6+ gives every node of a PackedScene a random id (`node_ids` in the scene's bundle) each time it packs one, so
# every import of a model (.glb/.fbx -> .godot/imported/*.scn) writes other bytes for the same scene (FIX.802: the only
# difference between two imports of one source). In a binary resource the key is a String "node_ids" (tag 5, length 9)
# and its value an Int32 array (tag 32): count, then the ids.
NODE_IDS = struct.pack("<2I", 5, 9) + b"node_ids\0" + struct.pack("<I", 32)
BINARY_RESOURCES = (".scn", ".res")
RSCC = b"RSCC"  # a compressed binary resource: mode, block size, total size, each block's size, the blocks
ZSTD_MODE = 2  # Godot's Compression::MODE_ZSTD (the project's default)


def _unzstd(frames):
    """The concatenated zstd frames, decompressed (Python 3.14's module, else the zstd command)."""
    try:
        from compression import zstd
        return zstd.decompress(frames)
    except ImportError:
        import subprocess
        return subprocess.run(["zstd", "-dcq"], input=frames, capture_output=True, check=True).stdout


def canonical(path, data):
    """A file's bytes as its identity: an imported binary scene's random node ids zeroed (a compressed one read
    uncompressed first), so two imports of one source compare equal; any other file as it is."""
    if not path.endswith(BINARY_RESOURCES):
        return data
    data = bytes(data)
    if data[:4] == RSCC:
        mode, block, total = struct.unpack_from("<3I", data, 4)
        if mode != ZSTD_MODE:
            return data
        count = total // block + 1  # as Godot's FileAccessCompressed writes them (a last, maybe empty, block)
        start = 16 + 4 * count
        data = _unzstd(data[start:start + sum(struct.unpack_from(f"<{count}I", data, 16))])[:total]
    if NODE_IDS not in data:
        return data
    out = bytearray(data)
    at = out.find(NODE_IDS)
    while at >= 0:
        ids = at + len(NODE_IDS)
        (n,) = struct.unpack_from("<I", out, ids)
        out[ids + 4:ids + 4 + 4 * n] = bytes(4 * n)
        at = out.find(NODE_IDS, ids + 4 + 4 * n)
    return bytes(out)


def baked_shader_bytes(path, data):
    """A baked shader cache file with the padding Godot copies uninitialized (the tail of each variant's ReflectionData,
    RenderingShaderContainer::to_bytes) zeroed, so one bake gives one set of bytes on every export."""
    data = bytes(data)
    magic, version, count = data[:4], *struct.unpack_from("<2I", data, 4)
    if (magic, version) != SHADER_CACHE_HEADER:
        raise SystemExit(f"packer: {path} is no shader cache of version {SHADER_CACHE_HEADER[1]}")
    out = bytearray(data)
    at = 12
    for _ in range(count):
        (size,) = struct.unpack_from("<I", out, at)
        at += 4
        if size:
            container = (bytes(out[at:at + 4]), struct.unpack_from("<I", out, at + 4)[0])
            if container != SHADER_CONTAINER:
                raise SystemExit(f"packer: {path} holds a shader container other than {SHADER_CONTAINER}")
            start = at + CONTAINER_HEADER_BYTES
            out[start + REFLECTION_PADDING[0]:start + REFLECTION_PADDING[1]] = bytes(REFLECTION_PADDING[1] - REFLECTION_PADDING[0])
        at += size
    if at != len(out):
        raise SystemExit(f"packer: {path} does not end where its variants do")
    return bytes(out)


def with_baked(files, other):
    """The export's files plus the shader caches another renderer's export baked; one path baked by both must hold the
    same bytes."""
    have = {entry.path: entry for entry in files}
    out = list(files)
    for entry in other:
        if not entry.path.startswith(SHADER_CACHE):
            continue
        data = baked_shader_bytes(entry.path, entry.data)
        kept = have.get(entry.path)
        if kept is None:
            added = Entry(entry.path, data)
            have[entry.path] = added
            out.append(added)
        elif bytes(kept.data) != data:
            raise SystemExit(f"packer: {entry.path} was baked by two exports with other bytes")
    return out


def unbaked(files, renderers=RENDERERS):
    made_from = sources(files)
    present = {e.path for e in files} | {source_of(e.path, made_from) for e in files}
    found = [f"{shader} is drawn but its saved material {material} is not exported, so no renderer bakes it "
             f"(python3 tools/shader_materials.py)"
             for shader in shader_materials.shader_files(e.path for e in files)
             if (material := shader_materials.material_of(shader)) not in present]
    for renderer, folder in renderers:
        if not any(e.path.startswith(folder) for e in files):
            found.append(f"the export holds no baked {renderer} shaders ({folder})")
    return found


def baker_failures(logs):
    """The lines of the exports' logs where Godot's shader baker failed one shader (ShaderBakerExportPlugin's two
    errors): its version is then missing from the bake, and the export goes on."""
    found = []
    for log in logs:
        with open(log, encoding="utf-8", errors="replace") as handle:
            for number, line in enumerate(handle, 1):
                if any(text in line for text in BAKER_FAILED):
                    found.append(f"{os.path.basename(log)}:{number}: {line.strip()}")
    return found


def content_sum(files):
    """A pack's identity apart from its version stamp and Godot's random node ids (canonical): its paths and bytes,
    order kept."""
    digest = hashlib.sha256()
    for entry in sorted(files, key=lambda e: e.path):
        digest.update(entry.path.encode() + b"\0" + hashlib.sha256(canonical(entry.path, entry.data)).digest())
    return digest.hexdigest()


def keep_previous_bytes(previous_dir, old, path):
    """A pack whose content is the previous build's keeps that build's bytes too (FIX.802): the same version must name
    the same bytes (delta.py, the launcher's sha256), and a new import gives a scene new random node ids. True when
    the previous file was there, matched its manifest and was copied over `path`."""
    import shutil
    source = os.path.join(previous_dir, old["file"]) if previous_dir else ""
    if not (source and os.path.isfile(source) and sha256_of(source) == old.get("sha256")):
        return False
    shutil.copyfile(source, path)
    return True


def next_version(name, date, content, previous):
    """The previous version when the content is the same, else the next free n for the date."""
    old = previous.get(name)
    if old and old.get("content") == content:
        return old["version"]
    taken = [v for v in [old["version"]] if v.startswith(f"{name}-{date}-")] if old else []
    n = max([int(v.rsplit("-", 1)[1]) for v in taken] + [0]) + 1
    return f"{name}-{date}-{n}"


def engine_name(platform):
    """The engine's entry name: "engine-<platform>", one per platform in the release's one manifest."""
    return f"{ENGINE}-{platform}"


def engines_by_platform(values):
    """PLATFORM=FILE values to each platform's files, in the order given (the executable first)."""
    out = {}
    for value in values:
        platform, sep, file = value.partition("=")
        if not sep or not platform or not file:
            raise SystemExit(f"packer: --engine wants PLATFORM=FILE, not {value!r}")
        out.setdefault(platform, []).append(file)
    return out


def is_engine(name):
    return name == ENGINE or name.startswith(ENGINE + "-")


def flat_clashes(entries):
    """Flat file names (a source is flat: GitHub release assets, R2 keys) that two files of `entries` share with
    different sums: such a release cannot be published. Files with the same name and the same bytes may share it."""
    sums, clashes = {}, []
    for entry in entries:
        for part in entry.get("parts") or [entry]:
            for each in [part] + list(part.get("chunks") or []):  # a file and its zstd chunks (compress.py)
                flat = os.path.basename(each["file"])
                if flat in sums and sums[flat] != each["sha256"] and flat not in clashes:
                    clashes.append(flat)
                sums.setdefault(flat, each["sha256"])
    return clashes


def engine_entry(out_dir, engine, date, previous, format_, godot_text, platform):
    """The engine's entry, "engine-<platform>": its files (the executable first) with each one's size and sha256 in
    `parts`, so that the launcher checks every file it installs (FEAT.424); `file`, `bytes` and `sha256` are the
    executable's."""
    parts = [{"file": f, "bytes": os.path.getsize(os.path.join(out_dir, f)), "sha256": sha256_of(os.path.join(out_dir, f))}
             for f in engine]
    digest = hashlib.sha256()
    for part in parts:
        digest.update(os.path.basename(part["file"]).encode() + b"\0" + bytes.fromhex(part["sha256"]))
    content = digest.hexdigest()
    name = engine_name(platform)
    return {"name": name, "version": next_version(name, date, content, previous), "file": engine[0],
            "files": list(engine), "parts": parts, "format": format_, "bytes": parts[0]["bytes"],
            "sha256": parts[0]["sha256"], "content": content, "godot": godot_text}


def launcher_entry(out_dir, file, date, previous, format_, godot_text, previous_dir=""):
    """The launcher's entry (FEAT.424): its own export (launcher.pck beside the executable), which PackLoader never
    loads and the launcher installs as any pack. Its version is kept while the files inside are the same (the pack's
    paths and bytes, as a pack the packer writes), so a launcher is fetched again only when it changed; then the
    previous build's file is kept too when the bytes differ (keep_previous_bytes), else it is new."""
    path = os.path.join(out_dir, file)
    content = content_sum(read_pck(path)[1])
    version = next_version(LAUNCHER, date, content, previous)
    sha = sha256_of(path)
    old = previous.get(LAUNCHER)
    if old and version == old["version"] and sha != old.get("sha256"):
        if keep_previous_bytes(previous_dir, old, path):
            sha = old["sha256"]
        else:
            version = next_version(LAUNCHER, date, None, previous)
    return {"name": LAUNCHER, "version": version, "file": file, "format": format_, "bytes": os.path.getsize(path),
            "sha256": sha, "content": content, "godot": godot_text}


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--pck", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--engine", action="append", default=[], required=True,
                        help="PLATFORM=FILE: an engine file in --out, each platform's executable first")
    parser.add_argument("--launcher", help="the launcher's pack in --out (its own export), given its manifest entry")
    parser.add_argument("--map")
    parser.add_argument("--previous")
    parser.add_argument("--date", default=datetime.date.today().strftime("%Y.%m.%d"))
    parser.add_argument("--release")
    parser.add_argument("--notes", help="the release's baked notes (tools/release/notes.py bake): kept in the manifest")
    parser.add_argument("--serial", type=int, default=None,
                        help="the release's serial (a whole number that only grows; default: now, in UTC seconds)")
    parser.add_argument("--baked", action="append", default=[],
                        help="another export of the same project under another renderer: its baked shaders join code")
    parser.add_argument("--export-log", action="append", default=[],
                        help="an export's log: the build fails when the shader baker failed a shader in it")
    parser.add_argument("--whole", action="store_true",
                        help="ship every exported store file, not only the release set (a test build)")
    args = parser.parse_args(argv)
    rules = pack_rules.load()
    godot, files = read_pck(args.pck)
    extras = {"assets/emaceart/": "emaceart"} if "emaceart" in rules.packs and \
        "emaceart" in rules.packs["emaceart"].get("extra", []) else {}
    release_set = None if args.whole else load_release_set(rules)
    for entry in files:
        if entry.path.startswith(SHADER_CACHE):
            entry.data = baked_shader_bytes(entry.path, entry.data)
    for other in args.baked:
        files = with_baked(files, read_pck(other)[1])
    missing_bakes = unbaked(files, () if args.whole else RENDERERS)
    missing_bakes += baker_failures(args.export_log)
    if missing_bakes:
        raise SystemExit("packer: shaders missing from the bake: " + "; ".join(missing_bakes))
    grouped, left_out, outside = assign(files, rules, extras, release_set)
    made_from = sources(files)
    if release_set is not None:
        missing = release_set.missing(files, made_from)
        if missing:
            raise SystemExit(f"packer: {len(missing)} release-set files are not in the export (not pulled?), e.g. "
                             f"{', '.join(missing[:5])}")
    if args.map:
        from bake.shared import map_seed
        for rel in map_seed.files(args.map):
            with open(os.path.join(args.map, rel), "rb") as handle:
                grouped.setdefault("world", []).append(Entry(SHIPPED_MAP + "/" + rel, handle.read()))
    previous = {}
    previous_release = ""
    previous_dir = ""  # the previous build's folder (the manifest is <folder>/packs/manifest.json)
    if args.previous and os.path.exists(args.previous):
        previous_dir = os.path.dirname(os.path.dirname(os.path.abspath(args.previous)))
        with open(args.previous) as handle:
            old = json.load(handle)
        previous = {p["name"]: p for p in old.get("packs", [])}
        previous_release = str(old.get("release", ""))
    godot_text = ".".join(str(v) for v in (godot if godot[2] else godot[:2]))
    entries = []
    for platform, engine in engines_by_platform(args.engine).items():
        entries.append(engine_entry(args.out, engine, args.date, previous, rules.packs[ENGINE]["format"],
                                    godot_text, platform))
    if args.launcher:
        entries.append(launcher_entry(args.out, args.launcher, args.date, previous, rules.packs[LAUNCHER]["format"],
                                      godot_text, previous_dir))
    built = (pack_rules.CODE, ENGINE, LAUNCHER)  # written by the exports, not split from the full pack
    order = [pack_rules.CODE] + [n for n in rules.packs if n not in built]
    for name in order:
        members = grouped.get(name, [])
        if not members:
            print(f"packer: pack {name} has no files in this export", file=sys.stderr)
            continue
        content = content_sum(members)
        version = next_version(name, args.date, content, previous)
        if name == PLAYDATA:
            for entry in members:
                stamp(entry, version)
        file = CODE_FILE if name == pack_rules.CODE else f"packs/{name}.pck"
        path = os.path.join(args.out, file)
        size = write_pck(path, godot, sorted(members, key=lambda e: e.path))
        sha = sha256_of(path)
        old = previous.get(name)
        if old and version == old["version"] and sha != old.get("sha256"):
            # The same content in other bytes (scenes imported again): ship the previous bytes under the kept version;
            # without them the pack is new.
            if keep_previous_bytes(previous_dir, old, path):
                size, sha = os.path.getsize(path), old["sha256"]
                print(f"packer: pack {name}: same content as the previous build, its bytes kept", file=sys.stderr)
            elif name == PLAYDATA:
                raise SystemExit("packer: playdata's bytes changed under a kept version (its stamp)")
            else:
                version = next_version(name, args.date, None, previous)
                print(f"packer: pack {name}: same content but the previous build's file is missing: new version",
                      file=sys.stderr)
        item = {"name": name, "version": version, "file": file, "format": rules.packs[name]["format"],
                "bytes": size, "sha256": sha, "content": content}
        if name == pack_rules.CODE:
            item["accepts"] = rules.packs[name].get("accepts", {})
            item["godot"] = godot_text
        entries.append(item)
        print(f"packer: {name:16} {len(members):6} files {size / 1e6:9.1f} MB  {version}", file=sys.stderr)
    unknown = set(grouped) - set(order)
    if unknown:
        raise SystemExit(f"packer: files for packs no definition names: {sorted(unknown)}")
    # The release's own name: the date and the next n, a new one every build.
    old_release = {"release": {"version": "release-" + previous_release, "content": ""}} if previous_release else {}
    release = args.release or next_version("release", args.date, "new", old_release).removeprefix("release-")
    clashes = flat_clashes(entries)
    if clashes:
        raise SystemExit(f"packer: files of one flat name with different bytes: {', '.join(clashes)}")
    # The serial is signed with the manifest: a launcher never installs a release whose serial is below the newest it
    # installed (a replay of an older signed release, FEAT.424 rollback protection). Time in seconds only grows.
    serial = args.serial if args.serial is not None else int(time.time())
    manifest = {"schema": 1, "release": release, "kind": "base", "serial": serial, "platform": "",
                "packs": entries}
    if args.notes:
        with open(args.notes) as handle:
            manifest["notes"] = handle.read()
    os.makedirs(os.path.join(args.out, "packs"), exist_ok=True)
    with open(os.path.join(args.out, "packs/manifest.json"), "w") as handle:
        json.dump(manifest, handle, indent="\t")
        handle.write("\n")
    print(f"packer: {len(left_out)} exported files no release ships were left out", file=sys.stderr)
    if release_set is not None:
        print(f"packer: {len(outside)} exported store files outside the release set were left out", file=sys.stderr)
    closed = closed_count(grouped, load_closed(), made_from)
    for name, n in sorted(closed.items()):
        print(f"packer: pack {name} carries {n} files from closed sources (inside the pack only)", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
