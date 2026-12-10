"""Sorts a picture batch's Tripo Studio downloads to the things they were made for (docs/references/tripo-pictures-2026-10-27.md).

The user uploads a batch's pictures to Tripo Studio in bulk and downloads the models one by one, under whatever names
Tripo gives (they repeat: "orc+warrior+3d+model (2).zip"). Nothing here trusts a name:

    python3 tools/images/tripo_sort.py collect BATCH [--from DIR ...]
        (the machine with the downloads) moves every model zip that came after the batch was made from ~/Downloads and
        the manual downloads folder into keep/tripo-studio/BATCH/_inbox/, a byte-for-byte repeat into _inbox/repeats/.
    python3 tools/images/tripo_sort.py look BATCH
        (arch: Blender) unpacks each zip in _inbox, counts its bones and renders its front, and writes
        storage/tripo-sort/BATCH/ (scratch, beside the checkouts): pictures.jpg, the batch's pictures numbered, and
        models-N.jpg, one tile a model (M1, M2...: the zips sharing a texture) with its zips, +rig on a rigged one,
        and sort.json.
        --inbox looks at another folder of zips. A zip whose texture another zip already has is the same model (a rigged and a plain download).
    python3 tools/images/tripo_sort.py file BATCH ZIP THING-SLUG
        moves a zip from _inbox to keep/tripo-studio/BATCH/<slug>/: <slug>-rigged.zip when it has a rig, else under
        its own name; intake.json records it.

Matching a model to its picture is done by eye on the two sheets (orcs-trolls-1: two helmeted orcs told apart only by
a strap and a breastplate; a colour guess was tried and was mostly wrong). Nothing is deleted.
"""

import argparse
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".."))
from bake.shared import paths as store_paths  # noqa: E402

MODELS = (".zip",)
UNFINISHED = (".crdownload", ".part", ".tmp", ".download")
TEXTURE = re.compile(r"tripo_(?:rgb|image|basecolor)_([0-9a-f-]{8,})", re.I)
## A figure's cell on the sheets, the cells a row, and the models one sheet holds.
CELL = 300
COLUMNS = 5
PAGE = 15


def batch_folder(name):
    return os.path.join(store_paths.store("images"), "bulk", name)


def keep_folder(name):
    return os.path.join(store_paths.keep(), "tripo-studio", name)


def load_batch(name):
    path = os.path.join(batch_folder(name), "batch.json")
    if not os.path.exists(path):
        sys.exit("tripo_sort.py: no batch %s (%s)" % (name, path))
    return json.load(open(path, encoding="utf-8"))


def sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def texture_of(path):
    """The Tripo texture id inside a zip: the same for every download of one model, whatever the zip is called."""
    with zipfile.ZipFile(path) as z:
        for member in z.namelist():
            found = TEXTURE.search(os.path.basename(member))
            if found:
                return found.group(1)
    return ""


def free_name(folder, name):
    stem, ext = os.path.splitext(name)
    target, n = os.path.join(folder, name), 2
    while os.path.exists(target):
        target, n = os.path.join(folder, "%s-%d%s" % (stem, n, ext)), n + 1
    return target


def collect(args):
    batch = load_batch(args.batch)
    since = time.mktime(time.strptime(batch["made"], "%Y-%m-%d %H:%M"))
    inbox = os.path.join(keep_folder(args.batch), "_inbox")
    os.makedirs(os.path.join(inbox, "repeats"), exist_ok=True)
    known = {sha(p) for p in glob.glob(os.path.join(keep_folder(args.batch), "**", "*.zip"), recursive=True)}
    folders = args.sources or [os.path.expanduser("~/Downloads"), store_paths.downloads()]
    moved = repeats = 0
    for folder in [f for f in folders if os.path.isdir(f)]:
        for entry in sorted(os.scandir(folder), key=lambda e: e.stat().st_mtime):
            name = entry.name.lower()
            if not entry.is_file() or not name.endswith(MODELS) or name.endswith(UNFINISHED):
                continue
            if entry.stat().st_mtime < since:
                continue
            try:
                texture_of(entry.path)
            except zipfile.BadZipFile:
                print("not a whole zip, left where it is: %s" % entry.path)
                continue
            digest = sha(entry.path)
            if digest in known:
                shutil.move(entry.path, free_name(os.path.join(inbox, "repeats"), entry.name))
                repeats += 1
                continue
            known.add(digest)
            shutil.move(entry.path, free_name(inbox, entry.name))
            moved += 1
    print("tripo_sort.py: %d zips into %s, %d repeats into repeats/" % (moved, inbox, repeats))


def blender():
    found = os.environ.get("BLENDER") or shutil.which("blender") or os.path.expanduser("~/opt/blender/blender")
    if not os.path.exists(found):
        sys.exit("tripo_sort.py: no Blender (BLENDER, blender on PATH, or ~/opt/blender/blender); run look on arch")
    return found


def run_blender(script, *args):
    command = ["nice", "-n", str(store_paths.nice()), blender(), "-b", "--factory-startup", "-P",
               os.path.join(HERE, "..", "blender", script), "--", *args]
    return subprocess.run(command, capture_output=True, text=True).stdout


def figure(path):
    """The picture cut to its figure: a render of a rigged body comes out small in its frame."""
    from PIL import Image, ImageChops
    image = Image.open(path).convert("RGB")
    background = Image.new("RGB", image.size, image.getpixel((0, 0)))
    box = ImageChops.difference(image, background).convert("L").point(lambda v: 255 if v > 30 else 0).getbbox()
    return image.crop(box) if box else image


def work_folder(name):
    return os.path.join(store_paths.storage(), "tripo-sort", name)


def look(args):
    batch = load_batch(args.batch)
    inbox = args.inbox or os.path.join(keep_folder(args.batch), "_inbox")
    work = work_folder(args.batch)
    os.makedirs(work, exist_ok=True)
    pictures = [(block, os.path.join(batch_folder(args.batch), "done", block["file"])) for block in batch["blocks"]]
    pictures = [(block, path) for block, path in pictures if os.path.exists(path)]
    report = {}
    for archive in sorted(glob.glob(os.path.join(inbox, "*.zip"))):
        name = os.path.basename(archive)
        unpacked = os.path.join(work, re.sub(r"[^\w.-]+", "_", os.path.splitext(name)[0]))
        entry = {"zip": name, "texture": texture_of(archive), "bones": None, "glb": unpacked + ".glb"}
        report[name] = entry
        with zipfile.ZipFile(archive) as z:
            z.extractall(unpacked)
        fbx = sorted(glob.glob(os.path.join(unpacked, "**", "*.fbx"), recursive=True))
        glb = sorted(glob.glob(os.path.join(unpacked, "**", "*.glb"), recursive=True))
        if fbx:
            out = run_blender("fbx_to_glb.py", "--input", fbx[0], "--output", entry["glb"])
            line = next((l for l in out.splitlines() if l.startswith("FBX {")), None)
            if line is None:
                entry["problem"] = "the FBX did not convert (a failed download?)"
            else:
                entry["bones"] = json.loads(line[4:])["bones"]
        elif glb:
            shutil.copy(glb[0], entry["glb"])
            entry["problem"] = "a GLB, not the FBX: download the FBX (docs/tasks/player-bodies/README.md)"
        else:
            entry["problem"] = "no FBX or GLB inside"
        print("%s: %s bones, texture %s%s" % (name, entry["bones"], entry["texture"][:8],
                                              ", " + entry["problem"] if entry.get("problem") else ""), flush=True)
    # One tile a model: the zips sharing a texture are one model; a rigged one is shown, turned to face the camera.
    groups = {}
    for name, entry in report.items():
        if os.path.exists(entry["glb"]):
            groups.setdefault(entry["texture"] or name, []).append(entry)
    models = []
    for number, group in enumerate(groups.values(), 1):
        shown = max(group, key=lambda e: e["bones"] or 0)
        stem = os.path.splitext(shown["glb"])[0]
        run_blender("render_views.py", "--input", shown["glb"], "--output", stem, "--views", "front,left", "--size", "600")
        renders = [stem + "_front.png", stem + "_left.png"]
        render = max((r for r in renders if os.path.exists(r)), key=lambda r: figure(r).width / max(figure(r).height, 1),
                     default="")
        for entry in group:
            entry["model"] = "M%d" % number
        models.append({"model": "M%d" % number, "render": render, "zips": [e["zip"] for e in group],
                       "rigged": [e["zip"] for e in group if e["bones"]]})
    grid(os.path.join(work, "pictures.jpg"), [p[1] for p in pictures],
         ["%d %s" % (p[0]["n"], p[0]["thing"].split(":", 1)[1]) for p in pictures])
    shown = [m for m in models if m["render"]]
    for page in range(0, len(shown), PAGE):
        part = shown[page:page + PAGE]
        grid(os.path.join(work, "models-%d.jpg" % (page // PAGE + 1)), [m["render"] for m in part],
             ["%s %s" % (m["model"], "/".join(z[:16] + ("+rig" if z in m["rigged"] else "") for z in m["zips"]))
              for m in part])
    with open(os.path.join(work, "sort.json"), "w") as f:
        f.write(json.dumps({"zips": report, "models": models}, indent=1, ensure_ascii=False) + "\n")
    lacking = [m["model"] for m in models if not m["rigged"]]
    print("%d zips, %d models%s" % (len(report), len(models),
                                    "; no rigged download yet: " + ", ".join(lacking) if lacking else ""))


def grid(target, paths, labels):
    """A sheet of figures, COLUMNS a row, each with its label above it."""
    from PIL import Image, ImageDraw
    rows = (len(paths) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGB", (COLUMNS * CELL, rows * (CELL + 18)), "white")
    draw = ImageDraw.Draw(sheet)
    for index, (path, label) in enumerate(zip(paths, labels)):
        x, y = (index % COLUMNS) * CELL, (index // COLUMNS) * (CELL + 18)
        image = figure(path)
        image.thumbnail((CELL - 6, CELL - 6))
        sheet.paste(image, (x + (CELL - image.width) // 2, y + 18 + (CELL - image.height) // 2))
        draw.text((x + 3, y + 3), label[:44], fill="black")
    sheet.save(target, quality=85)
    print("sheet %s" % target)


def file(args):
    keep = keep_folder(args.batch)
    archive = os.path.join(keep, "_inbox", args.zip)
    if not os.path.exists(archive):
        sys.exit("tripo_sort.py: no %s in _inbox" % args.zip)
    slug = args.slug.split(":", 1)[-1]
    report = {}
    sorted_path = os.path.join(work_folder(args.batch), "sort.json")
    if os.path.exists(sorted_path):
        report = json.load(open(sorted_path, encoding="utf-8"))
    entry = report.get("zips", {}).get(args.zip) or {}
    bones = entry.get("bones")
    folder = os.path.join(keep, slug)
    os.makedirs(folder, exist_ok=True)
    target = free_name(folder, "%s-rigged.zip" % slug if bones else args.zip)
    shutil.move(archive, target)
    intake_path = os.path.join(keep, "intake.json")
    intake = json.load(open(intake_path, encoding="utf-8")) if os.path.exists(intake_path) else {
        "batch": args.batch, "by": "the user in Tripo Studio, matched by tools/images/tripo_sort.py", "models": {}}
    intake.setdefault("files", {})[os.path.relpath(target, keep)] = {
        "from": args.zip, "bones": bones, "texture": entry.get("texture", "")}
    with open(intake_path, "w") as f:
        f.write(json.dumps(intake, indent=1, ensure_ascii=False) + "\n")
    print("%s -> %s" % (args.zip, target))


def main():
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = p.add_subparsers(dest="command", required=True)
    one = sub.add_parser("collect")
    one.add_argument("batch")
    one.add_argument("--from", dest="sources", action="append", help="a download folder (repeatable)")
    two = sub.add_parser("look")
    two.add_argument("batch")
    two.add_argument("--inbox", help="a folder of zips to look at in place of keep/tripo-studio/BATCH/_inbox")
    three = sub.add_parser("file")
    three.add_argument("batch")
    three.add_argument("zip")
    three.add_argument("slug", help="the thing's slug or id (mob:orc-sentry)")
    args = p.parse_args()
    {"collect": collect, "look": look, "file": file}[args.command](args)


if __name__ == "__main__":
    main()
