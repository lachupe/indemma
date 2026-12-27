#!/usr/bin/env python3
import argparse
import configparser
import hashlib
import json
import os
import platform as host
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import native_store as ns  # noqa: E402
from delta import TAG  # noqa: E402
import service_addresses  # noqa: E402

GODOT = "4.7.2"
TEMPLATE = "macos_template.app/Contents/MacOS/godot_macos_release.universal"
TEMPLATE_ICON = "macos_template.app/Contents/Resources/icon.icns"
APP = "Indemma.app"
PROGRAM = "Indemma"
BUNDLE_ID = "io.github.lachupe.indemma"
ARCHIVE = "indemma-launcher-macos.zip"
PREFIX = "launcher-macos-"
LAUNCHER_PRESET = "Launcher"
KEYED = ("export_presets.cfg", "project.godot", "data/services.json", "tools/release/macapp/launcher_app.py",
         "tools/release/credits.py", "NOTICE.md", "data/asset-provenance.json", "LICENSE")


def templates():
    if host.system() == "Darwin":
        base = os.path.expanduser("~/Library/Application Support/Godot")
    else:
        base = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "godot")
    return os.path.join(base, "export_templates", f"{GODOT}.stable")


def template_bytes(name):
    archive = os.path.join(templates(), "macos.zip")
    if not os.path.isfile(archive):
        raise SystemExit(f"launcher_app: no Godot {GODOT} macOS template at {archive}")
    with zipfile.ZipFile(archive) as z:
        return z.read(name)


def engine(dest):
    data = template_bytes(TEMPLATE)
    slices = ns.macho_slices(data)
    if sorted(slices) != sorted(ns.MACOS_ARCHS):
        raise SystemExit(f"launcher_app: the template holds {' '.join(sorted(slices))}, not {' and '.join(ns.MACOS_ARCHS)}")
    unsigned = [arch for arch, (at, size) in slices.items() if not ns.macho_info(data[at:at + size])["signed"]]
    if unsigned:
        raise SystemExit(f"launcher_app: the template's {' '.join(unsigned)} half is not signed")
    with open(dest, "wb") as out:
        out.write(data)
    os.chmod(dest, 0o755)
    return 0


def cfg_text():
    repository = os.environ.get("RELEASE_REPOSITORY") or service_addresses.address("releases_repository")
    delta = os.environ.get("RELEASE_DELTA_URL") or f"https://github.com/{repository}/releases/download/{TAG}"
    base = os.environ.get("RELEASE_BASE_URL") or f"https://github.com/{repository}/releases/latest/download"
    return f'[source]\n\nbase="{base}"\ndelta="{delta}"\n'


def launcher_files(root=ROOT):
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.read(os.path.join(root, "export_presets.cfg"))
    for section in parser.sections():
        if parser.get(section, "name", fallback="").strip('"') == LAUNCHER_PRESET:
            return re.findall(r'"res://([^"]+)"', parser.get(section, "export_files"))
    raise SystemExit(f"launcher_app: no export preset {LAUNCHER_PRESET}")


def key_parts(root=ROOT):
    files = sorted(set(KEYED) | set(launcher_files(root)))
    sums = {}
    for path in files:
        with open(os.path.join(root, path), "rb") as handle:
            sums[path] = hashlib.sha256(handle.read()).hexdigest()
    return {"kind": "launcher-macos", "godot": GODOT, "cfg": cfg_text(), "files": sums}


def asset_name(key):
    return f"{PREFIX}{key[:16]}.zip"


def info_plist(version):
    return plistlib.dumps({
        "CFBundleDevelopmentRegion": "English",
        "CFBundleExecutable": PROGRAM,
        "CFBundleName": PROGRAM,
        "CFBundleDisplayName": PROGRAM,
        "CFBundleIconFile": "icon.icns",
        "CFBundleIdentifier": BUNDLE_ID,
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundlePackageType": "APPL",
        "CFBundleShortVersionString": version,
        "CFBundleVersion": version,
        "CFBundleSupportedPlatforms": ["MacOSX"],
        "LSApplicationCategoryType": "public.app-category.games",
        "LSArchitecturePriority": ["arm64", "x86_64"],
        "LSMinimumSystemVersion": ns.MACOS_MIN,
        "NSHighResolutionCapable": True,
        "NSPrincipalClass": "NSApplication",
        "NSHumanReadableCopyright": "Indemma: GPL-3.0-or-later; see CREDITS.md",
    }, sort_keys=True)


def make(pck, cfg, out_zip):
    if host.system() != "Darwin":
        raise SystemExit("launcher_app: the app is signed with codesign, on a Mac")
    work = ns.scratch_dir()
    try:
        app = os.path.join(work, APP)
        program = os.path.join(app, "Contents", "MacOS", PROGRAM)
        resources = os.path.join(app, "Contents", "Resources")
        os.makedirs(os.path.dirname(program))
        os.makedirs(resources)
        engine(program)
        shutil.copyfile(pck, os.path.join(resources, PROGRAM + ".pck"))
        shutil.copyfile(cfg, os.path.join(resources, "launcher.cfg"))
        with open(os.path.join(resources, "icon.icns"), "wb") as handle:
            handle.write(template_bytes(TEMPLATE_ICON))
        subprocess.run([sys.executable, os.path.join(ROOT, "tools/release/credits.py"),
                        os.path.join(resources, "CREDITS.md")], check=True)
        shutil.copyfile(os.path.join(ROOT, "LICENSE"), os.path.join(resources, "LICENSE.txt"))
        with open(os.path.join(app, "Contents", "Info.plist"), "wb") as handle:
            handle.write(info_plist("1.0"))
        with open(os.path.join(app, "Contents", "PkgInfo"), "w") as handle:
            handle.write("APPL????")
        subprocess.run(["codesign", "--force", "--sign", "-", "--timestamp=none", app], check=True)
        subprocess.run(["codesign", "--verify", "--deep", "--strict", "--verbose=2", app], check=True)
        if os.path.exists(out_zip):
            os.remove(out_zip)
        subprocess.run(["ditto", "-c", "-k", "--keepParent", app, out_zip], check=True)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print(f"launcher_app: {out_zip} ({os.path.getsize(out_zip) // (1 << 20)} MB)", file=sys.stderr)
    return 0


def check_zip(path):
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        mode = z.getinfo(f"{APP}/Contents/MacOS/{PROGRAM}").external_attr >> 16
    needed = [f"{APP}/Contents/{p}" for p in ("Info.plist", f"MacOS/{PROGRAM}", f"Resources/{PROGRAM}.pck",
                                              "Resources/launcher.cfg", "_CodeSignature/CodeResources")]
    missing = [n for n in needed if n not in names]
    if missing:
        raise ValueError(f"{os.path.basename(path)} lacks {', '.join(missing)}")
    if not mode & stat.S_IXUSR:
        raise ValueError(f"{os.path.basename(path)}: {PROGRAM} is not executable")


def store(zip_path, repo):
    key = ns.key_of(key_parts())
    name = asset_name(key)
    check_zip(zip_path)
    _, assets = ns.store_assets(repo)
    if name in assets and name + ".sha256" in assets:
        print(f"launcher_app: {name} already stored", file=sys.stderr)
        return 0
    scratch = ns.scratch_dir()
    try:
        staged = os.path.join(scratch, name)
        shutil.copyfile(zip_path, staged)
        with open(staged + ".sha256", "w") as handle:
            handle.write(f"{ns.sha256_file(staged)}  {name}\n")
        return ns.publish([staged], repo)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


def fetch(dest, repo):
    key = ns.key_of(key_parts())
    name = asset_name(key)
    assets = ns.stored(repo, name)
    if assets is None:
        print(f"launcher_app: no macOS launcher app for key {key[:16]}: run the release workflow on this commit "
              f"(gh workflow run release.yml --ref BRANCH), or a v* tag", file=sys.stderr)
        return 1
    scratch = ns.scratch_dir()
    try:
        if not ns.download(repo, assets, name, scratch):
            return 1
        got = os.path.join(scratch, name)
        with open(got + ".sha256") as handle:
            if handle.read().split()[0] != ns.sha256_file(got):
                print(f"launcher_app: {name} does not match its .sha256", file=sys.stderr)
                return 1
        try:
            check_zip(got)
        except (ValueError, KeyError, zipfile.BadZipFile) as e:
            print(f"launcher_app: {name} refused ({e})", file=sys.stderr)
            return 1
        os.makedirs(os.path.dirname(os.path.abspath(dest)), exist_ok=True)
        shutil.copyfile(got, dest)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    print(f"launcher_app: the macOS launcher app from the store ({name})", file=sys.stderr)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(prog="launcher_app.py", description="The macOS launcher app (Indemma.app): "
                                     "templates | engine DEST | cfg DEST | key | make PCK CFG ZIP | store ZIP | fetch DEST")
    parser.add_argument("command", choices=("templates", "engine", "cfg", "key", "make", "store", "fetch"))
    parser.add_argument("paths", nargs="*")
    parser.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY") or ns.REPO)
    a = parser.parse_args(argv)
    wanted = {"templates": 0, "engine": 1, "cfg": 1, "key": 0, "make": 3, "store": 1, "fetch": 1}[a.command]
    if len(a.paths) != wanted:
        parser.error(f"{a.command} takes {wanted} path(s)")
    if a.command == "templates":
        print(templates())
        return 0
    if a.command == "engine":
        return engine(a.paths[0])
    if a.command == "cfg":
        with open(a.paths[0], "w") as handle:
            handle.write(cfg_text())
        return 0
    if a.command == "key":
        print(ns.key_of(key_parts()))
        return 0
    if a.command == "make":
        return make(*a.paths)
    if a.command == "store":
        return store(a.paths[0], a.repo)
    return fetch(a.paths[0], a.repo)


if __name__ == "__main__":
    sys.exit(main())
