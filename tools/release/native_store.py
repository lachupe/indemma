#!/usr/bin/env python3
"""The store of finished release native libraries (FEAT.425 stage 2): tools/release/native.sh's output for one platform,
kept as an asset of the DRAFT release `ci-native` of lachupe/indemma under a key of everything that decides its bytes, so
CI, a tag run and the test machine's tools/release/build.sh fetch it instead of building it again.

    native_store.py key   --platform=P                 print the key (exit 3: not keyable here, so build)
    native_store.py fetch --platform=P <out_dir>       put the stored libraries for this key in out_dir, sums checked
                                                       (exit 0); exit 1 when none is stored or it cannot be fetched
    native_store.py pack  --platform=P <dir> <tarball> write the deterministic tarball of a native.sh output folder
    native_store.py check --platform=P <dir>           the release checks on a folder: file types, entry symbols, a DLL's
                                                       COFF stamp 0 (FIX.802), imports and NEEDED (exit 1 naming each)
    native_store.py publish <tarball>...               upload each tarball (and its .sha256) the draft does not hold yet
                                                       and drop the oldest beyond KEEP per platform (CI's store job)

  macOS's builder (FEAT.426): there is no container on a Mac, so the folder tools/release/macos/builder.sh fills (static
  universal Qt Core, godot-cpp, glm and immer) plays the builder image's part. It is stored beside the libraries as
  `qt-macos-<key16>.tar.gz` under its own key (Qt's version, the pinned Xcode, the bytes of builder.sh), and that key
  stands for the image digest in the macOS libraries' key; every part is in the repository, so the key, and a fetch of
  the libraries, work on any machine (the test machine assembles the release on Linux).

    native_store.py pins                               print the macOS pins as shell lines (XCODE, QT_VERSION, MACOS_MIN)
    native_store.py qt-key                             print the macOS builder's key
    native_store.py qt-fetch <dir>                     put the stored macOS builder in dir (exit 1: none stored)
    native_store.py qt-store <dir>                     pack the builder folder and upload it when the draft lacks it

The key (sha256) covers: the platform; the builder image (its registry digest, ghcr.io/lachupe/indemma-builder:<platform>-
qt6.12.0); indemma-libs' commit; the bytes of every git-tracked file under the native sources and the release build files
(SOURCES); the parity flags. A checkout whose SOURCES or indemma-libs have uncommitted changes is not keyable: it builds.
The digest comes from INDEMMA_BUILDER_DIGEST (CI reads it from the registry without pulling), else from the local image's
RepoDigests (the image pulled from the registry; one built here has none, so it builds).

A draft, not a release: it has no tag, no player and no launcher sees it, and nothing in it is published (the user,
2026-12-04, "make sure the results are cached and stored"). Assets are `native-<platform>-<key16>.tar.gz` with a
`.sha256` beside; the tarball holds the libraries, SHA256SUMS and key.json (key, libs commit, image digest).
"""
import argparse, gzip, hashlib, io, json, os, re, shutil, subprocess, sys, tarfile, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)

REPO = "lachupe/indemma"
STORE_TAG = "ci-native"
STORE_TITLE = "CI native libraries (a store, never a release)"
REGISTRY = "ghcr.io/lachupe/indemma-builder"
QT = "qt6.12.0"
KEEP = 20  # stored builds kept per platform
QT_KEEP = 3  # stored macOS builders kept (each about a hundred MB)
LAUNCHER_APP_KEEP = 10
APPDATA_KEEP = 2  # stored macOS test-app data sets kept (tools/release/macapp/app_data.py, a few hundred MB each)
# macOS (FEAT.426): the Xcode the builder and the libraries are made with (GitHub's macos-15 runner holds it; a Mac that
# builds selects it with xcode-select); a new pin is a new builder key, so Qt is built again.
XCODE = "16.4"
MACOS_MIN = "13.3"  # the oldest macOS the libraries run on: mumecore's own deployment target (its CMakeLists)
MACOS_BUILDER = "tools/release/macos/builder.sh"
# What decides the libraries' bytes on this side; indemma-libs is keyed by its commit.
SOURCES = ("native/band_body", "native/gags", "native/mumecore_godot", "tools/release/native.sh",
           "tools/release/windows/loadcheck.c", "tools/release/windows/mingw-w64-x86_64.cmake", "tools/release/macos",
           "tools/native_cache.py")
# platform: (library file names, entry symbol of each)
LIBS = {
    "linux": (("libband_body.so", "band_body_init"), ("libgag_index.so", "gag_index_init"),
              ("libmumecore_godot.so", "mumecore_godot_init")),
    "windows": (("band_body.dll", "band_body_init"), ("gag_index.dll", "gag_index_init"),
                ("mumecore_godot.dll", "mumecore_godot_init")),
    "macos": (("libband_body.dylib", "band_body_init"), ("libgag_index.dylib", "gag_index_init"),
              ("libmumecore_godot.dylib", "mumecore_godot_init")),
}
EXTRA = {"linux": (), "windows": ("loadcheck.exe",), "macos": ()}
# A macOS library may load only what every Mac has: the system's libraries and frameworks (no Qt, no Homebrew).
MACOS_SYSTEM = ("/usr/lib/", "/System/Library/Frameworks/", "/System/Library/PrivateFrameworks/")
MACOS_ARCHS = ("arm64", "x86_64")
# A build machine's folder in a library's bytes (a __FILE__, a build path): the bytes would differ per machine (FIX.802).
# Not the temp folder: Qt Core holds its name as a string (QDir::tempPath's fallback); a Mac builds under /Users or /var/folders.
BUILD_PATHS = re.compile(rb"/(Users|private/var|var/folders|home)/")
REFUSED_NEEDS = re.compile(r"Qt6|stdc\+\+|libgcc_s|libwinpthread|zlib1", re.I)


class NotKeyable(Exception):
    pass


def run(*args, cwd=None, check=True):
    return subprocess.run(list(args), cwd=cwd, capture_output=True, text=True, check=check)


def image_ref(platform):
    return f"{REGISTRY}:{platform}-{QT}"


def sha256_bytes(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def qt_parts(root=None):
    """What decides the macOS builder folder's bytes: Qt's version, the pinned Xcode, the deployment target, builder.sh
    (its configure options, godot-cpp's, glm's and immer's versions)."""
    return {"kind": "qt-macos", "qt": QT, "xcode": XCODE, "min": MACOS_MIN,
            "builder": sha256_bytes(os.path.join(root or ROOT, MACOS_BUILDER))}


def qt_asset_name(key):
    return f"qt-macos-{key[:16]}.tar.gz"


def builder_digest(platform, root=None):
    if platform == "macos":
        return "qt-macos:" + key_of(qt_parts(root))
    named = os.environ.get("INDEMMA_BUILDER_DIGEST", "").strip()
    if named:
        return named
    try:
        done = run("docker", "image", "inspect", "--format", "{{json .RepoDigests}}", f"indemma-{platform}-builder:{QT}",
                   check=False)
    except OSError:
        raise NotKeyable("no docker here")
    for entry in json.loads(done.stdout or "[]") if done.returncode == 0 else []:
        if entry.startswith(REGISTRY + "@"):
            return entry.split("@", 1)[1]
    raise NotKeyable(f"indemma-{platform}-builder:{QT} is not the registry's image (docker pull {image_ref(platform)})")


def libs_commit(libs_dir):
    if not os.path.isfile(os.path.join(libs_dir, "mumecore", "src", "core", "MumeCore.h")):
        raise NotKeyable(f"no indemma-libs at {libs_dir}")
    dirty = run("git", "-C", libs_dir, "status", "--porcelain", "--", "CMakeLists.txt", "mumetext", "mumesync",
                "mumeproto", "mumecore", check=False).stdout.strip()
    if dirty:
        raise NotKeyable("indemma-libs has uncommitted changes")
    return run("git", "-C", libs_dir, "rev-parse", "HEAD").stdout.strip()


def source_digest(root=ROOT):
    """sha256 over each tracked file under SOURCES (path and content); NotKeyable when any is changed or untracked."""
    dirty = run("git", "-C", root, "status", "--porcelain", "--", *SOURCES, check=False).stdout.strip()
    if dirty:
        raise NotKeyable("the native sources have uncommitted changes")
    files = sorted(run("git", "-C", root, "ls-files", "-z", "--", *SOURCES).stdout.split("\0"))
    h = hashlib.sha256()
    for path in filter(None, files):
        with open(os.path.join(root, path), "rb") as f:
            h.update(path.encode() + b"\0" + hashlib.sha256(f.read()).hexdigest().encode() + b"\n")
    return h.hexdigest()


def flags():
    from bake.shared import native_cache
    return ";".join(native_cache.PARITY_FLAGS)


def key_parts(platform, libs_dir, root=ROOT):
    return {"platform": platform, "builder": builder_digest(platform, root), "libs_commit": libs_commit(libs_dir),
            "sources": source_digest(root), "flags": flags()}


def key_of(parts):
    return hashlib.sha256(json.dumps(parts, sort_keys=True).encode()).hexdigest()


def asset_name(platform, key):
    return f"native-{platform}-{key[:16]}.tar.gz"


def libs_dir_default():
    return run(sys.executable, os.path.join(ROOT, "tools", "native_libs.py"), "libs-dir").stdout.strip()


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def shipped(platform):
    return [name for name, _ in LIBS[platform]] + list(EXTRA[platform])


def write_sums(folder, names):
    with open(os.path.join(folder, "SHA256SUMS"), "w") as f:
        for name in sorted(names):
            f.write(f"{sha256_file(os.path.join(folder, name))}  {name}\n")


def check_sums(folder):
    bad = []
    with open(os.path.join(folder, "SHA256SUMS")) as f:
        for line in f:
            digest, name = line.split(None, 1)
            name = name.strip()
            path = os.path.join(folder, name)
            if not os.path.isfile(path) or sha256_file(path) != digest:
                bad.append(name)
    return bad


def pack(platform, folder, tarball, parts=None):
    """A tarball of the libraries, their imports lists, SHA256SUMS and key.json; byte-identical for the same files (sorted,
    mtime 0, owner 0, gzip without a name or time)."""
    names = shipped(platform) + sorted(n for n in os.listdir(folder) if n.startswith("imports-"))
    write_sums(folder, shipped(platform))
    meta = os.path.join(folder, "key.json")
    if parts is not None:
        with open(meta, "w") as f:
            json.dump({"key": key_of(parts), **parts}, f, indent=1, sort_keys=True)
    members = sorted(set(names + ["SHA256SUMS"] + (["key.json"] if os.path.isfile(meta) else [])))
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.PAX_FORMAT) as tar:
        for name in members:
            info = tarfile.TarInfo(name)
            with open(os.path.join(folder, name), "rb") as f:
                data = f.read()
            info.size, info.mtime, info.mode = len(data), 0, 0o755 if name.endswith((".so", ".dll", ".exe", ".dylib")) else 0o644
            tar.addfile(info, io.BytesIO(data))
    with open(tarball, "wb") as out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=out, mtime=0) as gz:
            gz.write(raw.getvalue())
    with open(tarball + ".sha256", "w") as f:
        f.write(f"{sha256_file(tarball)}  {os.path.basename(tarball)}\n")


def unpack(tarball, out, platform, key):
    """Extracts a fetched tarball into out after checking its .sha256, its SHA256SUMS and its key; ValueError naming what
    does not match."""
    with open(tarball + ".sha256") as f:
        if f.read().split()[0] != sha256_file(tarball):
            raise ValueError("the tarball's sum does not match its .sha256")
    stage = tempfile.mkdtemp(dir=os.path.dirname(tarball))
    with tarfile.open(tarball) as tar:
        for member in tar.getmembers():
            if not member.isfile() or "/" in member.name or member.name.startswith("."):
                raise ValueError(f"unexpected member {member.name!r}")
        tar.extractall(stage, filter="data") if hasattr(tarfile, "data_filter") else tar.extractall(stage)
    bad = check_sums(stage)
    if bad:
        raise ValueError("sums do not match: " + " ".join(bad))
    with open(os.path.join(stage, "key.json")) as f:
        if json.load(f).get("key") != key:
            raise ValueError("key.json names another key")
    missing = [n for n in shipped(platform) if not os.path.isfile(os.path.join(stage, n))]
    if missing:
        raise ValueError("missing " + " ".join(missing))
    os.makedirs(out, exist_ok=True)
    for name in os.listdir(stage):
        shutil.copy2(os.path.join(stage, name), os.path.join(out, name))
    shutil.rmtree(stage)


def pack_tree(folder, tarball, parts):
    """The macOS builder folder (a tree with links) as a tarball, byte-identical for the same files: key.json written
    into it first; sorted, mtime 0, owner 0, gzip without a name or time."""
    with open(os.path.join(folder, "key.json"), "w") as f:
        json.dump({"key": key_of(parts), **parts}, f, indent=1, sort_keys=True)
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.PAX_FORMAT) as tar:
        for top, dirs, files in os.walk(folder):
            dirs.sort()
            for name in sorted(dirs + files):
                path = os.path.join(top, name)
                rel = os.path.relpath(path, folder)
                info = tarfile.TarInfo(rel)
                info.mtime = 0
                if os.path.islink(path):
                    info.type, info.linkname, info.mode = tarfile.SYMTYPE, os.readlink(path), 0o777
                    tar.addfile(info)
                elif os.path.isdir(path):
                    info.type, info.mode = tarfile.DIRTYPE, 0o755
                    tar.addfile(info)
                else:
                    with open(path, "rb") as f:
                        data = f.read()
                    info.size = len(data)
                    info.mode = 0o755 if os.stat(path).st_mode & 0o111 else 0o644
                    tar.addfile(info, io.BytesIO(data))
    with open(tarball, "wb") as out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=out, mtime=0) as gz:
            gz.write(raw.getvalue())
    with open(tarball + ".sha256", "w") as f:
        f.write(f"{sha256_file(tarball)}  {os.path.basename(tarball)}\n")


def unpack_tree(tarball, out, key):
    """Extracts a fetched builder tarball into out (emptied first) after checking its .sha256 and its key.json; a member
    outside the folder (an absolute path, `..`, a link pointing out) is refused. ValueError naming what is wrong."""
    with open(tarball + ".sha256") as f:
        if f.read().split()[0] != sha256_file(tarball):
            raise ValueError("the tarball's sum does not match its .sha256")
    with tarfile.open(tarball) as tar:
        for member in tar.getmembers():
            parts = member.name.split("/")
            if member.name.startswith("/") or ".." in parts:
                raise ValueError(f"member outside the folder {member.name!r}")
            if member.issym() and (member.linkname.startswith("/") or ".." in
                                   os.path.normpath(os.path.join(os.path.dirname(member.name), member.linkname)).split("/")):
                raise ValueError(f"link outside the folder {member.name!r} -> {member.linkname!r}")
            if not (member.isfile() or member.isdir() or member.issym()):
                raise ValueError(f"unexpected member {member.name!r}")
        stage = out + ".part"
        shutil.rmtree(stage, ignore_errors=True)
        os.makedirs(stage)
        tar.extractall(stage, filter="data") if hasattr(tarfile, "data_filter") else tar.extractall(stage)
    with open(os.path.join(stage, "key.json")) as f:
        if json.load(f).get("key") != key:
            shutil.rmtree(stage, ignore_errors=True)
            raise ValueError("key.json names another key")
    shutil.rmtree(out, ignore_errors=True)
    os.rename(stage, out)


def builder_key_in(folder):
    """The key a builder folder was made under (its key.json), or None."""
    try:
        with open(os.path.join(folder, "key.json")) as f:
            return json.load(f).get("key")
    except (OSError, ValueError):
        return None


MACHO_CPU = {0x0100000C: "arm64", 0x01000007: "x86_64"}
LC_ID_DYLIB, LC_LOAD_DYLIB, LC_CODE_SIGNATURE = 0xD, 0xC, 0x1D
LC_LOAD_WEAK_DYLIB, LC_RPATH, LC_REEXPORT_DYLIB = 0x80000018, 0x8000001C, 0x8000001F
LC_LAZY_LOAD_DYLIB, LC_LOAD_UPWARD_DYLIB = 0x20, 0x80000023
LC_DYLD_INFO_ONLY, LC_DYLD_INFO, LC_DYLD_EXPORTS_TRIE = 0x80000022, 0x22, 0x80000033
DYLIB_LOADS = (LC_LOAD_DYLIB, LC_LOAD_WEAK_DYLIB, LC_REEXPORT_DYLIB, LC_LAZY_LOAD_DYLIB, LC_LOAD_UPWARD_DYLIB)


def macho_slices(data):
    """{arch: (offset, size)} of a Mach-O file: the slices of a universal (fat) file, or the one of a thin file. Read in
    Python, so the check runs on any machine (the test machine fetches the macOS libraries on Linux)."""
    magic = int.from_bytes(data[:4], "big")
    if magic in (0xCAFEBABE, 0xCAFEBABF):
        wide = magic == 0xCAFEBABF
        count, out, at = int.from_bytes(data[4:8], "big"), {}, 8
        for _ in range(count):
            cpu = int.from_bytes(data[at:at + 4], "big")
            if wide:
                offset, size = int.from_bytes(data[at + 8:at + 16], "big"), int.from_bytes(data[at + 16:at + 24], "big")
                at += 32
            else:
                offset, size = int.from_bytes(data[at + 8:at + 12], "big"), int.from_bytes(data[at + 12:at + 16], "big")
                at += 20
            out[MACHO_CPU.get(cpu, hex(cpu))] = (offset, size)
        return out
    if magic == 0xCFFAEDFE:  # a thin 64-bit file, little-endian
        cpu = int.from_bytes(data[4:8], "little")
        return {MACHO_CPU.get(cpu, hex(cpu)): (0, len(data))}
    raise ValueError("not a Mach-O file")


def macho_info(data):
    """One thin 64-bit Mach-O slice: {filetype, dylibs (loaded), rpaths, id, signed, exports (the export trie's names)}."""
    if int.from_bytes(data[:4], "little") != 0xFEEDFACF:
        raise ValueError("not a 64-bit Mach-O slice")
    u32 = lambda o: int.from_bytes(data[o:o + 4], "little")
    cstr = lambda o: data[o:data.index(b"\0", o)].decode("utf-8", "replace")
    info = {"filetype": u32(12), "dylibs": [], "rpaths": [], "id": None, "signed": False, "exports": []}
    at, trie = 32, None
    for _ in range(u32(16)):
        cmd, size = u32(at), u32(at + 4)
        if cmd in DYLIB_LOADS:
            info["dylibs"].append(cstr(at + u32(at + 8)))
        elif cmd == LC_ID_DYLIB:
            info["id"] = cstr(at + u32(at + 8))
        elif cmd == LC_RPATH:
            info["rpaths"].append(cstr(at + u32(at + 8)))
        elif cmd == LC_CODE_SIGNATURE:
            info["signed"] = u32(at + 12) > 0
        elif cmd in (LC_DYLD_INFO_ONLY, LC_DYLD_INFO) and u32(at + 44):
            trie = (u32(at + 40), u32(at + 44))
        elif cmd == LC_DYLD_EXPORTS_TRIE and u32(at + 12):
            trie = (u32(at + 8), u32(at + 12))
        at += size
    if trie:
        info["exports"] = export_trie(data[trie[0]:trie[0] + trie[1]])
    return info


def export_trie(trie):
    """The names in a Mach-O export trie (dyld's format: a node is a ULEB128 terminal size, its info, a child count and,
    per child, an edge string and the child's ULEB128 offset)."""
    def uleb(at):
        value = shift = 0
        while True:
            byte = trie[at]
            at += 1
            value |= (byte & 0x7F) << shift
            shift += 7
            if byte < 0x80:
                return value, at

    names, todo, seen = [], [(0, b"")], set()
    while todo:
        node, prefix = todo.pop()
        if node in seen or node >= len(trie):
            continue
        seen.add(node)
        terminal, at = uleb(node)
        if terminal:
            names.append(prefix.decode("utf-8", "replace"))
        at += terminal
        children = trie[at]
        at += 1
        for _ in range(children):
            end = trie.index(b"\0", at)
            edge, at = trie[at:end], end + 1
            child, at = uleb(at)
            todo.append((child, prefix + edge))
    return sorted(names)


def check_macos(name, entry, data):
    """A macOS library's problems: universal with both halves, a dylib, only system libraries loaded, no rpath, exactly
    the entry symbol exported (so no Qt or godot-cpp symbol leaks, and none clashes with Godot's), signed, and no build
    machine's folder in its bytes."""
    problems = []
    try:
        slices = macho_slices(data)
    except ValueError as e:
        return [f"{name}: {e}"]
    missing = [arch for arch in MACOS_ARCHS if arch not in slices]
    if missing or set(slices) - set(MACOS_ARCHS):
        problems.append(f"{name}: architectures {' '.join(sorted(slices))}, not {' and '.join(MACOS_ARCHS)}")
    for arch, (offset, size) in sorted(slices.items()):
        try:
            info = macho_info(data[offset:offset + size])
        except (ValueError, IndexError) as e:
            problems.append(f"{name} ({arch}): {e}")
            continue
        if info["filetype"] != 6:  # MH_DYLIB
            problems.append(f"{name} ({arch}): not a dylib (file type {info['filetype']})")
        foreign = [d for d in info["dylibs"] if not d.startswith(MACOS_SYSTEM)]
        if foreign:
            problems.append(f"{name} ({arch}): loads {' '.join(foreign)}")
        if info["rpaths"]:
            problems.append(f"{name} ({arch}): rpath {' '.join(info['rpaths'])}")
        if info["exports"] != ["_" + entry]:
            shown = info["exports"][:5]
            problems.append(f"{name} ({arch}): exports {len(info['exports'])} names ({' '.join(shown)}"
                            f"{' ...' if len(info['exports']) > 5 else ''}), not only _{entry}")
        if not info["signed"]:
            problems.append(f"{name} ({arch}): not signed (ad hoc: codesign --sign -)")
    found = BUILD_PATHS.search(data)
    if found:
        start = max(0, found.start() - 40)
        problems.append(f"{name}: a build folder in its bytes ({data[start:found.end() + 40]!r})")
    return problems


def coff_stamp(path):
    with open(path, "rb") as f:
        data = f.read(4096)
    pe = int.from_bytes(data[0x3C:0x40], "little")
    if data[pe:pe + 4] != b"PE\0\0":
        raise ValueError("no PE signature")
    return int.from_bytes(data[pe + 8:pe + 12], "little")


def pe_exports(path):
    """The names a PE file exports, read from its export directory (no objdump: the runner's binutils may not read PE)."""
    with open(path, "rb") as f:
        data = f.read()
    u16 = lambda o: int.from_bytes(data[o:o + 2], "little")
    u32 = lambda o: int.from_bytes(data[o:o + 4], "little")
    pe = u32(0x3C)
    sections, opt_size = u16(pe + 6), u16(pe + 20)
    opt = pe + 24
    directories = opt + (112 if u16(opt) == 0x20B else 96)
    export_rva = u32(directories)
    table = pe + 24 + opt_size
    spans = [(u32(table + 40 * i + 12), max(u32(table + 40 * i + 8), u32(table + 40 * i + 16)), u32(table + 40 * i + 20))
             for i in range(sections)]

    def offset(rva):
        for start, size, raw in spans:
            if start <= rva < start + size:
                return rva - start + raw
        raise ValueError(f"RVA {rva:#x} is in no section")

    if not export_rva:
        return []
    exports = offset(export_rva)
    count, names = u32(exports + 24), offset(u32(exports + 32))
    out = []
    for i in range(count):
        at = offset(u32(names + 4 * i))
        out.append(data[at:data.index(b"\0", at)].decode("ascii", "replace"))
    return out


def check(platform, folder):
    """The release's checks on a native.sh output folder; returns a list of problems (empty: fine)."""
    problems = []
    for name, entry in LIBS[platform]:
        path = os.path.join(folder, name)
        if not os.path.isfile(path):
            problems.append(f"{name}: missing")
            continue
        if platform == "macos":
            with open(path, "rb") as f:
                problems += check_macos(name, entry, f.read())
            continue
        with open(path, "rb") as f:
            head = f.read(64)
        if platform == "linux":
            if head[:4] != b"\x7fELF" or head[4] != 2 or int.from_bytes(head[18:20], "little") != 62 \
                    or int.from_bytes(head[16:18], "little") != 3:
                problems.append(f"{name}: not an x86_64 ELF shared object")
                continue
            syms = run("nm", "-D", "--defined-only", path, check=False).stdout.split()
            needs = re.findall(r"NEEDED\s+(\S+)", run("objdump", "-p", path, check=False).stdout)
        else:
            try:
                stamp = coff_stamp(path)
            except ValueError as e:
                problems.append(f"{name}: {e}")
                continue
            with open(path, "rb") as f:
                data = f.read(4096)
            pe = int.from_bytes(data[0x3C:0x40], "little")
            if int.from_bytes(data[pe + 4:pe + 6], "little") != 0x8664:
                problems.append(f"{name}: not an x86_64 PE")
            if stamp != 0:
                problems.append(f"{name}: COFF TimeDateStamp {stamp}, not 0 (FIX.802)")
            dump = run("objdump", "-p", path, check=False).stdout
            try:
                syms = pe_exports(path)
            except (ValueError, IndexError) as e:
                problems.append(f"{name}: unreadable export table ({e})")
                syms = []
            needs = re.findall(r"DLL Name:\s+(\S+)", dump)
            listed = os.path.join(folder, "imports-" + name[:-4] + ".txt")  # native.sh's, from the MinGW objdump
            if not needs and os.path.isfile(listed):
                with open(listed) as f:
                    needs = f.read().split()
        if entry not in syms:
            problems.append(f"{name}: does not export {entry}")
        refused = [n for n in needs if REFUSED_NEEDS.search(n)]
        if refused:
            problems.append(f"{name}: needs {' '.join(refused)}")
    return problems


def gh(*args, check=True):
    return run("gh", *args, check=check)


def store_assets(repo):
    """{name: (id, created_at)} of the draft's assets; {} when there is no draft. Drafts have no tag, so they are looked up
    in the release list, not by tag."""
    out = gh("api", "--paginate", f"repos/{repo}/releases?per_page=100",
             "--jq", f'.[] | select(.draft and .tag_name == "{STORE_TAG}") | .id', check=False)
    ids = out.stdout.split()
    if out.returncode != 0 or not ids:
        return None, {}
    rid = ids[0]
    assets = json.loads(gh("api", "--paginate", f"repos/{repo}/releases/{rid}/assets?per_page=100").stdout or "[]")
    return rid, {a["name"]: (a["id"], a["created_at"]) for a in assets}


def scratch_dir():
    """A fresh folder under SCRATCH, which is made when missing (CI names one before anything made it: a fetch then
    died on mkdtemp and every run built again, run 47389432675)."""
    base = os.environ.get("SCRATCH") or None
    if base:
        os.makedirs(base, exist_ok=True)
    return tempfile.mkdtemp(dir=base)


def download(repo, assets, name, scratch):
    """Downloads name and name.sha256 from the store into scratch; False (said why) when either fails."""
    for asset in (name, name + ".sha256"):
        with open(os.path.join(scratch, asset), "wb") as f:
            done = subprocess.run(["gh", "api", "-H", "Accept: application/octet-stream",
                                   f"repos/{repo}/releases/assets/{assets[asset][0]}"], stdout=f)
        if done.returncode != 0:
            print(f"native_store: download of {asset} failed", file=sys.stderr)
            return False
    return True


def stored(repo, name):
    """The store's assets when it holds name and its .sha256, else None (said why)."""
    try:
        _, assets = store_assets(repo)
    except (OSError, subprocess.CalledProcessError) as e:
        print(f"native_store: cannot read the store ({e})", file=sys.stderr)
        return None
    if name not in assets or name + ".sha256" not in assets:
        print(f"native_store: {name} is not stored", file=sys.stderr)
        return None
    return assets


def fetch(platform, out, repo, libs_dir):
    try:
        parts = key_parts(platform, libs_dir)
    except NotKeyable as e:
        print(f"native_store: not stored for this checkout ({e}): building", file=sys.stderr)
        return 1
    key = key_of(parts)
    name = asset_name(platform, key)
    assets = stored(repo, name)
    if assets is None:
        print(f"native_store: no {platform} libraries for libs {parts['libs_commit'][:12]}: building", file=sys.stderr)
        return 1
    scratch = scratch_dir()
    try:
        if not download(repo, assets, name, scratch):
            return 1
        try:
            unpack(os.path.join(scratch, name), out, platform, key)
        except (ValueError, OSError, tarfile.TarError) as e:
            print(f"native_store: {name} refused ({e}): building", file=sys.stderr)
            return 1
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    print(f"native_store: {platform} libraries from the store ({name}, libs {parts['libs_commit'][:12]})", file=sys.stderr)
    return 0


def qt_fetch(out, repo):
    """The stored macOS builder for this key into out (replacing what is there); 0, or 1 when none is stored."""
    key = key_of(qt_parts())
    name = qt_asset_name(key)
    assets = stored(repo, name)
    if assets is None:
        return 1
    scratch = scratch_dir()
    try:
        if not download(repo, assets, name, scratch):
            return 1
        try:
            unpack_tree(os.path.join(scratch, name), out, key)
        except (ValueError, OSError, tarfile.TarError) as e:
            print(f"native_store: {name} refused ({e})", file=sys.stderr)
            return 1
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    print(f"native_store: the macOS builder from the store ({name})", file=sys.stderr)
    return 0


def qt_store(folder, repo):
    """Packs a builder folder made under this key and uploads it when the store lacks it (CI, after builder.sh built it)."""
    parts = qt_parts()
    key = key_of(parts)
    if builder_key_in(folder) not in (None, key):
        print(f"native_store: {folder} was made under another key; not stored", file=sys.stderr)
        return 1
    name = qt_asset_name(key)
    _, assets = store_assets(repo)
    if name in assets and name + ".sha256" in assets:
        print(f"native_store: {name} already stored", file=sys.stderr)
        return 0
    scratch = scratch_dir()
    try:
        tarball = os.path.join(scratch, name)
        pack_tree(folder, tarball, parts)
        return publish([tarball], repo)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


def publish(tarballs, repo):
    rid, assets = store_assets(repo)
    if rid is None:
        created = gh("api", "-X", "POST", f"repos/{repo}/releases", "-f", f"tag_name={STORE_TAG}", "-f",
                     f"name={STORE_TITLE}", "-F", "draft=true", "-f", "body=Release native libraries by key "
                     "(tools/release/native_store.py). A store for CI and the release build; never publish it.")
        rid = str(json.loads(created.stdout)["id"])
    upload = f"https://uploads.github.com/repos/{repo}/releases/{rid}/assets"
    for tarball in tarballs:
        for path in (tarball, tarball + ".sha256"):
            name = os.path.basename(path)
            if name in assets:
                print(f"native_store: {name} already stored", file=sys.stderr)
                continue
            gh("api", "-X", "POST", f"{upload}?name={name}", "-H", "Content-Type: application/octet-stream",
               "--input", path)
            print(f"native_store: stored {name}", file=sys.stderr)
    _, assets = store_assets(repo)
    kinds = [(f"native-{platform}-", KEEP) for platform in LIBS] + [("qt-macos-", QT_KEEP), ("appdata-", APPDATA_KEEP),
                                                                     ("launcher-macos-", LAUNCHER_APP_KEEP)]
    for prefix, keep in kinds:
        builds = sorted((created, name) for name, (_, created) in assets.items()
                        if name.startswith(prefix) and name.endswith((".tar.gz", ".zip")))
        for _, name in builds[:-keep] if len(builds) > keep else []:
            for asset in (name, name + ".sha256"):
                if asset in assets:
                    gh("api", "-X", "DELETE", f"repos/{repo}/releases/assets/{assets[asset][0]}")
                    print(f"native_store: dropped {asset} (more than {keep} kept)", file=sys.stderr)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("command", choices=("key", "fetch", "pack", "check", "publish", "pins", "qt-key", "qt-fetch",
                                            "qt-store"))
    parser.add_argument("paths", nargs="*")
    parser.add_argument("--platform", choices=sorted(LIBS), default="linux")
    parser.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY") or REPO)
    parser.add_argument("--libs-dir", default=None)
    # intermixed: `check --platform=P DIR` (Python 3.12's parse_args leaves DIR unrecognized after an option)
    a = parser.parse_intermixed_args(argv)
    # only key, fetch and pack need indemma-libs (the store job has none)
    libs_dir = a.libs_dir or (libs_dir_default() if a.command in ("key", "fetch", "pack") else "")
    if a.command == "pins":
        print(f"XCODE={XCODE}\nQT_VERSION={QT[2:]}\nMACOS_MIN={MACOS_MIN}")
        return 0
    if a.command == "qt-key":
        print(key_of(qt_parts()))
        return 0
    if a.command in ("qt-fetch", "qt-store"):
        if len(a.paths) != 1:
            parser.error(f"{a.command} takes one folder")
        return (qt_fetch if a.command == "qt-fetch" else qt_store)(a.paths[0], a.repo)
    if a.command == "key":
        try:
            print(key_of(key_parts(a.platform, libs_dir)))
        except NotKeyable as e:
            print(f"native_store: not keyable: {e}", file=sys.stderr)
            return 3
        return 0
    if a.command == "fetch":
        if len(a.paths) != 1:
            parser.error("fetch takes one out_dir")
        return fetch(a.platform, a.paths[0], a.repo, libs_dir)
    if a.command == "pack":
        if len(a.paths) != 2:
            parser.error("pack takes a folder and a tarball")
        meta = os.path.join(a.paths[0], "key.json")
        parts = None if os.path.isfile(meta) else key_parts(a.platform, libs_dir)
        pack(a.platform, a.paths[0], a.paths[1], parts)
        return 0
    if a.command == "check":
        if len(a.paths) != 1:
            parser.error("check takes one folder")
        problems = check(a.platform, a.paths[0])
        for p in problems:
            print(f"native_store: {p}", file=sys.stderr)
        if not problems:
            extra = {"windows": ", COFF stamp 0", "macos": ", arm64 and x86_64, only the entry exported, no rpath, signed, "
                     "no build folder"}.get(a.platform, "")
            print(f"native_store: {a.platform} libraries pass (types, entry symbols, imports{extra})", file=sys.stderr)
        return 1 if problems else 0
    return publish(a.paths, a.repo)


if __name__ == "__main__":
    sys.exit(main())
