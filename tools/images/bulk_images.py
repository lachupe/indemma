#!/usr/bin/env python3
"""Pictures in bulk from the ChatGPT desktop app, in place of Meshy's picture step: one file of numbered prompts to
paste, the pictures the user saves taken back into the library and the things database.

The user, 2026-10-10: "It turns out openai desktop chatgpt application can generate images en-bulk. Adjust pipeline
to tell me to generate images based on bulk description files." Meshy's own picture step (img.py new, meshy.py image)
stays the fallback; this one spends no credits.

    tools/images/bulk_images.py export [--family mob|item] [--route meshy,tripo] [--ids ID,...] [--limit 20] [--name N]
    tools/images/bulk_images.py export --frame model --ids mob:grey-wolf,... [--views front,left,back] [--name N]
    tools/images/bulk_images.py import NAME [--from DIR] [--by name|order] [--dry]
    tools/images/bulk_images.py review NAME          the visual check's sheet: each filed picture and what to ask of it
    tools/images/bulk_images.py verdict NAME N ok|redraw [WHY]
    tools/images/bulk_images.py status [NAME]
--frame model draws each mob as a 3D model is made from it (tools/images/model_frames.py: a neutral stance by body kind,
the whole figure on a plain background, the arms full length for a biped, the brief's look and MUME's own words), and
import then measures each picture (refused when cut off, on a busy background, or a biped's arms short). --views draws a
complex creature from several sides for Tripo's multi-view: the first view in full, the others as the very same
creature. review writes what no measure sees into the batch's review.md, for a reviewer who looks at each picture;
verdict records the answer on the picture (img.py note --verdict). A picture goes to Tripo once its verdict is ok.

export picks the things that want a picture (data/things: briefed, no picture yet; a mob only where its brief's route
is a generation, meshy or tripo, not a pack's body), takes each one's picture prompt (its active brief's `brief`) after
the house look of its class and culture (tools/meshy/family.json, as img.py --style puts it: a plain light grey
background, which the 3D step takes off), and writes a batch in the
picture store (IMAGES_STORE, storage/images/bulk/NAME/ beside the main checkout): prompts.md, the numbered blocks to
paste into the app in one go, each naming the file to save the picture as, and batch.json, what import reads. It then
says what to do: paste prompts.md, save the pictures into the batch's inbox/ (or the downloads folder), run import.

import matches the saved pictures to the blocks, by the file name each block asked for (its number, or its name,
anywhere in the file's name), else with --by order by the files' times in the order of the blocks; checks each (a
picture, at least MIN_SIDE px on its shorter side, about the shape asked for: told, not refused; see-through only
where a block asked for it); files it in the picture
library (img.py add, provider chatgpt, the block's prompt) under things/<family>/<slug>, and the picture's id and
sha256 into the thing's `pictures`, which makes it `pictured`. The saved file is moved into the batch's done/ folder,
never deleted. A block with no picture stays open for the next import.
"""

import argparse
import glob
import json
import os
import re
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
sys.path.insert(0, os.path.join(HERE, "..", ".."))  # the project, for the package bake
sys.path.insert(0, HERE)
from bake.shared import paths as store_paths  # noqa: E402
import model_frames  # noqa: E402
from thingsdb import core  # noqa: E402
import look_rule  # noqa: E402

PICTURES = (".png", ".jpg", ".jpeg", ".webp")
## The least a picture measures on its shorter side, and how far its sides may differ from the shape asked for.
MIN_SIDE = 768
SHAPE_SLACK = 0.15
## The routes of a mob's brief that make a model of its own (the others take a pack's body: no picture).
ROUTES = ("meshy", "tripo")
## The size asked of the app, by the shape a class wants: a figure stands taller than it is wide.
SIZES = {"square": "1024x1024", "portrait": "1024x1536"}


def bulk_root():
    return os.path.join(store_paths.store("images"), "bulk")


def img():
    import img as library
    return library


def wants_picture(record, routes=ROUTES):
    """Whether a thing waits for its first picture: briefed (a brief, no picture, no model, no decision), and for a
    mob, a brief whose route makes a model of its own."""
    if core.derived_status(record) != "briefed":
        return False
    brief = core.active_brief(record) or {}
    if not str(brief.get("brief", "")).strip():
        return False
    if record.get("family") == "mob" and brief.get("route") not in routes:
        return False
    return True


def style_of(record, brief, family):
    """The family.json class (and culture where the family knows it) whose house look goes before the prompt."""
    if record.get("family") == "mob":
        cls = "creature" if brief.get("route") == "tripo" else "character"
    elif record.get("family") == "item":
        cls = "weapon" if "weapon" in str(brief.get("category", "")).lower() or brief.get("hands") else "item"
    else:
        cls = record.get("family") if record.get("family") in family.classes else "prop"
    culture = str(brief.get("culture", ""))
    return "%s:%s" % (cls, culture) if culture in family.cultures else cls


def block_for(record, number):
    """One numbered block: the thing, the file to save, the prompt (house look, then the brief's picture prompt)."""
    brief = core.active_brief(record)
    library = img()
    _, family = library.family()
    style = style_of(record, brief, family)
    shape = "portrait" if style.split(":")[0] == "character" else "square"
    family_name, slug = record["id"].split(":", 1)
    stem = "%03d-%s" % (number, slug)
    prompt = "%s %s" % (library.family_style(style), str(brief["brief"]).strip())
    look_rule.check_text(prompt, "bulk_images.py %s" % record["id"])
    return {"n": number, "thing": record["id"], "file": stem + ".png", "picture_id": "things/%s/%s" % (family_name, slug),
            "style": style, "shape": shape, "size": SIZES[shape], "background": "plain",
            "prompt": " ".join(prompt.split())}


def model_blocks(record, number, views, database):
    """The 3D-ready blocks of a mob (model_frames): one, or one per view with the first as the others' base."""
    brief = core.active_brief(record) or {}
    family_name, slug = record["id"].split(":", 1)
    blocks = []
    for index, view in enumerate(views or [""]):
        stem = "%03d-%s%s" % (number + index, slug, "-" + view if view else "")
        base = {"n": blocks[0]["n"], "file": blocks[0]["file"]} if blocks else None
        made = model_frames.prompt_for(record, brief, database, view, base)
        look_rule.check_text(made["prompt"], "bulk_images.py %s" % record["id"])
        blocks.append({"n": number + index, "thing": record["id"], "file": stem + ".png",
                       "picture_id": "things/%s/%s%s" % (family_name, slug, "-" + view if view else "-model"),
                       "style": "model:" + made["kind"], "kind": made["kind"], "rig": made["rig"], "view": view, "shape": "model",
                       "size": made["size"], "background": "plain", "prompt": made["prompt"]})
    return blocks


def prompts_text(name, blocks):
    lines = ["# Pictures for Indemma, batch %s" % name, "",
             "Make one picture for each numbered block below, one after another, %d in all. For each:" % len(blocks),
             "- draw only what its prompt says, as one finished picture; no text, captions, borders or watermarks;",
             "- at the size the block gives, as a PNG, on the plain background its prompt asks for;",
             "- then I save it under the file name the block gives.",
             "Do not merge blocks or draw several subjects in one picture.",
             "Every picture is a clean model sheet: one figure in true proportions (a hand about as long as the face, "
             "four fingers and a thumb), every limb whole and none doubled, crisp edges, the plain background and "
             "nothing else on it.", ""]
    if any(block.get("view") for block in blocks):
        lines += ["Blocks that name an earlier picture show the very same creature from another side: keep everything "
                  "about it the same and move only the camera.", ""]
    for block in blocks:
        lines += ["## %d. %s" % (block["n"], block["file"]), "",
                  "Size %s, PNG. Save as: %s" % (block["size"], block["file"]), "",
                  block["prompt"], ""]
    return "\n".join(lines)


def export(args):
    wanted_ids = [i for i in (args.ids or "").split(",") if i]
    routes = tuple(r for r in args.route.split(",") if r)
    found = []
    for record in core.records(args.family).values():
        if wanted_ids and record["id"] not in wanted_ids:
            continue
        if not wanted_ids and not wants_picture(record, routes):
            continue
        if record["id"] in open_things():
            continue
        found.append(record)
        if args.limit and len(found) >= args.limit:
            break
    if not found:
        print("bulk_images.py: no thing waits for a picture (family %s, routes %s)" % (args.family or "any", ",".join(routes)))
        return None
    name = args.name or time.strftime("%Y-%m-%d-%H%M")
    folder = os.path.join(bulk_root(), name)
    if os.path.exists(os.path.join(folder, "batch.json")):
        sys.exit("bulk_images.py: batch %s exists already" % name)
    os.makedirs(os.path.join(folder, "inbox"), exist_ok=True)
    if args.frame == "model":
        database = model_frames.mobs()
        views = [v for v in (args.views or "").split(",") if v]
        unknown = [v for v in views if v not in model_frames.VIEWS]
        if unknown:
            sys.exit("bulk_images.py: no view %s (%s)" % (", ".join(unknown), ", ".join(model_frames.VIEWS)))
        blocks = []
        for record in found:
            blocks += model_blocks(record, len(blocks) + 1, views, database)
    else:
        blocks = [block_for(record, n + 1) for n, record in enumerate(found)]
    batch = {"name": name, "made": time.strftime("%Y-%m-%d %H:%M"), "provider": "chatgpt", "blocks": blocks}
    write_batch(folder, batch)
    with open(os.path.join(folder, "prompts.md"), "w", encoding="utf-8") as out:
        out.write(prompts_text(name, blocks))
    print("\n".join([
        "Batch %s: %d pictures, no Meshy credits." % (name, len(blocks)),
        "1. Paste the whole of %s into the ChatGPT desktop app." % os.path.join(folder, "prompts.md"),
        "2. Save each picture under the name its block gives into %s" % os.path.join(folder, "inbox"),
        "   (or leave them in the downloads folder and add --from with it).",
        "3. Run: tools/images/bulk_images.py import %s" % name]))
    return folder


def write_batch(folder, batch):
    with open(os.path.join(folder, "batch.json"), "w", encoding="utf-8") as out:
        json.dump(batch, out, indent=1, ensure_ascii=False)
        out.write("\n")


def batches():
    return sorted(glob.glob(os.path.join(bulk_root(), "*", "batch.json")))


def open_things():
    """The things a batch still waits for: not exported twice."""
    waiting = set()
    for path in batches():
        for block in json.load(open(path, encoding="utf-8"))["blocks"]:
            if not block.get("picture"):
                waiting.add(block["thing"])
    return waiting


def load_batch(name):
    path = os.path.join(bulk_root(), name, "batch.json")
    if not os.path.exists(path):
        sys.exit("bulk_images.py: no batch %s in %s" % (name, bulk_root()))
    return os.path.dirname(path), json.load(open(path, encoding="utf-8"))


def candidates(folders):
    files = []
    for folder in folders:
        if os.path.isdir(folder):
            files += [os.path.join(folder, f) for f in os.listdir(folder) if f.lower().endswith(PICTURES)]
    return sorted(files, key=lambda f: (os.path.getmtime(f), f))


def match(blocks, files, by):
    """{block number: file}: by the name each block asked for (its stem, or its number standing alone at the start of
    the file's name), and with `by` "order" the rest in the order of the blocks by the files' times."""
    found = {}
    left = list(files)
    for block in blocks:
        stem = os.path.splitext(block["file"])[0]
        slug = stem.split("-", 1)[1]
        number = re.compile(r"^0*%d(?![0-9])" % block["n"])
        for f in left:
            base = os.path.splitext(os.path.basename(f))[0].lower()
            if stem in base or base == slug or number.match(base):
                found[block["n"]] = f
                left.remove(f)
                break
    if by == "order":
        for block in blocks:
            if block["n"] not in found and left:
                found[block["n"]] = left.pop(0)
    return found


def check_picture(file, block):
    """What is wrong with the picture for the block, and what is only worth saying: ([refusals], [notes])."""
    try:
        from PIL import Image
    except ImportError:
        return [], ["Pillow is not installed: %s is not checked" % os.path.basename(file)]
    try:
        picture = Image.open(file)
        picture.load()
    except Exception as error:  # noqa: BLE001 - any unreadable file is refused the same way
        return ["%s is no picture (%s)" % (os.path.basename(file), error)], []
    width, height = picture.size
    refused, notes = [], []
    if min(width, height) < MIN_SIDE:
        refused.append("%s is %dx%d, under %d px on its shorter side" % (os.path.basename(file), width, height, MIN_SIDE))
    if block.get("kind"):
        measured, said = model_frames.check(file, block["kind"])
        refused += measured
        notes += said
    want_w, want_h = (int(v) for v in block["size"].split("x"))
    if abs(width / height - want_w / want_h) > SHAPE_SLACK * want_w / want_h:
        notes.append("%s is %dx%d where %s was asked" % (os.path.basename(file), width, height, block["size"]))
    if block.get("background") == "transparent":
        alpha = picture.getchannel("A") if "A" in picture.getbands() else None
        if alpha is None or alpha.getextrema()[0] == 255:
            notes.append("%s has no transparent background (the 3D step takes it off anyway)" % os.path.basename(file))
    return refused, notes


def import_batch(args):
    folder, batch = load_batch(args.name)
    open_blocks = [b for b in batch["blocks"] if not b.get("picture")]
    found = match(open_blocks, candidates([os.path.join(folder, "inbox")] + (args.sources or [])), args.by)
    library = None if args.dry else img()
    done = os.path.join(folder, "done")
    filed = 0
    for block in open_blocks:
        file = found.get(block["n"])
        if file is None:
            continue
        refused, notes = check_picture(file, block)
        for note in notes:
            print("  note: " + note)
        if refused:
            print("  refused %d (%s): %s" % (block["n"], block["thing"], "; ".join(refused)))
            continue
        print("%d %s <- %s" % (block["n"], block["thing"], os.path.basename(file)))
        if args.dry:
            continue
        record = library.add(block["picture_id"], file, provider="chatgpt", model="chatgpt-desktop", how="text",
                             prompt=block["prompt"], settings={"size": block["size"], "background": block["background"],
                                                               "style": block["style"], "batch": batch["name"]},
                             subject=block["thing"], notes=notes or None)
        thing = core.load(block["thing"])
        if not any(p.get("sha256") == record["sha256"] for p in thing.get("pictures", [])):
            thing.setdefault("pictures", []).append({"id": record["id"], "sha256": record["sha256"], "by": "chatgpt (bulk)",
                                                     "batch": batch["name"], "when": time.strftime("%Y-%m-%d")})
            core.save(thing)
        os.makedirs(done, exist_ok=True)
        shutil.move(file, os.path.join(done, block["file"] if not os.path.exists(os.path.join(done, block["file"]))
                                       else os.path.basename(file)))
        block["picture"] = record["id"]
        filed += 1
    if not args.dry:
        write_batch(folder, batch)
        if filed:
            library.index(quiet=True)
        for note in disagreeing_views(batch, library):
            print("  note: " + note)
    left = [b for b in batch["blocks"] if not b.get("picture")]
    print("Batch %s: %d filed now, %d still open%s" % (batch["name"], filed, len(left),
                                                       (": " + ", ".join(b["file"] for b in left[:8]) + (" ..." if len(left) > 8 else ""))
                                                       if left else ""))


def disagreeing_views(batch, library):
    """Notes where the filed views of one creature differ in scale (model_frames.views_agree())."""
    by_thing = {}
    for block in batch["blocks"]:
        if block.get("view") and block.get("picture"):
            by_thing.setdefault(block["thing"], []).append(library.picture(block["picture"]))
    notes = []
    for thing, paths in by_thing.items():
        notes += ["%s: %s" % (thing, note) for note in model_frames.views_agree([p for p in paths if p])]
    return notes


def review(args):
    """The batch's review.md: each filed 3D-ready picture, its prompt's subject and the questions model_frames asks
    of its body kind, for a reviewer (an agent that reads pictures, or the user) to answer with verdict."""
    folder, batch = load_batch(args.name)
    library = img()
    lines = ["# Visual review of batch %s" % batch["name"], "",
             "Look at each picture and answer its questions. All yes: `bulk_images.py verdict %s N ok`; otherwise "
             "`bulk_images.py verdict %s N redraw \"what is wrong\"`, and the block is drawn again." % (batch["name"], batch["name"]), ""]
    for block in batch["blocks"]:
        if not block.get("picture") or not block.get("kind"):
            continue
        lines += ["## %d. %s%s" % (block["n"], block["thing"], " (%s view)" % block["view"] if block.get("view") else ""), "",
                  "Picture: %s" % library.picture(block["picture"]),
                  "Tripo rig to choose: %s" % block.get("rig", "-"),
                  "Verdict: %s" % (block.get("verdict") or "not yet"), "",
                  "Asked: " + block["prompt"][:600] + ("…" if len(block["prompt"]) > 600 else ""), ""]
        lines += ["- [ ] " + question for question in model_frames.questions(block["kind"])]
        lines.append("")
    path = os.path.join(folder, "review.md")
    with open(path, "w", encoding="utf-8") as out:
        out.write("\n".join(lines))
    print(path)


def set_aside(folder, name, file):
    """Moves a rejected picture out of the batch's done/, the folder the user uploads to Tripo whole, into
    keep/images/rejected/BATCH/ (kept, never in the store); its path relative to keep/, or "" when it is not there."""
    source = os.path.join(folder, "done", file)
    if not os.path.exists(source):
        return ""
    target_folder = os.path.join(store_paths.keep(), "images", "rejected", name)
    os.makedirs(target_folder, exist_ok=True)
    stem, ext = os.path.splitext(file)
    target, n = os.path.join(target_folder, file), 2
    while os.path.exists(target):
        target, n = os.path.join(target_folder, "%s-%d%s" % (stem, n, ext)), n + 1
    shutil.move(source, target)
    return os.path.relpath(target, store_paths.keep())


def verdict(args):
    """Records the visual review's answer on block N's picture: ok, or redraw with why (the block opens again)."""
    folder, batch = load_batch(args.name)
    block = next((b for b in batch["blocks"] if b["n"] == args.n), None)
    if block is None or not block.get("picture"):
        sys.exit("bulk_images.py: block %d of %s has no picture filed" % (args.n, args.name))
    said = args.answer if not args.why else "%s: %s" % (args.answer, args.why)
    library = img()
    record = library.load(block["picture"])
    record["verdict"] = said
    library.save(record)
    library.index(quiet=True)
    block["verdict"] = said
    if args.answer == "redraw":
        entry = {"picture": block.pop("picture"), "why": args.why or ""}
        moved = set_aside(folder, args.name, block["file"])
        if moved:
            entry["kept"] = moved
        block.setdefault("redrawn", []).append(entry)
    write_batch(folder, batch)
    print("%d %s: %s" % (block["n"], block["thing"], said))


def status(args):
    paths = [os.path.join(bulk_root(), args.name, "batch.json")] if args.name else batches()
    for path in paths:
        if not os.path.exists(path):
            sys.exit("bulk_images.py: no batch %s" % args.name)
        batch = json.load(open(path, encoding="utf-8"))
        left = [b for b in batch["blocks"] if not b.get("picture")]
        print("%s: %d pictures, %d filed, %d open (%s)" % (batch["name"], len(batch["blocks"]), len(batch["blocks"]) - len(left),
                                                          len(left), os.path.join(os.path.dirname(path), "prompts.md")))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    out = sub.add_parser("export")
    out.add_argument("--family", choices=["mob", "item", "prop", "building", "module", "character", "creature"])
    out.add_argument("--route", default=",".join(ROUTES), help="a mob's brief routes that want a picture")
    out.add_argument("--ids", help="these things only, whatever their status: mob:bandit,item:...")
    out.add_argument("--limit", type=int, default=20, help="pictures in one batch (0: all); the app takes a score well")
    out.add_argument("--name", help="the batch's name (default the date and time)")
    out.add_argument("--frame", choices=["house", "model"], default="house",
                     help="house: the family.json look; model: a picture a 3D model is made from (model_frames.py)")
    out.add_argument("--views", help="with --frame model: several sides of each creature, e.g. front,left,back")
    back = sub.add_parser("import")
    back.add_argument("name")
    back.add_argument("--from", dest="sources", action="append", help="a folder the pictures were saved to besides inbox/")
    back.add_argument("--by", choices=["name", "order"], default="name")
    back.add_argument("--dry", action="store_true", help="say what would be filed, file nothing")
    sheet = sub.add_parser("review")
    sheet.add_argument("name")
    said = sub.add_parser("verdict")
    said.add_argument("name")
    said.add_argument("n", type=int)
    said.add_argument("answer", choices=["ok", "redraw"])
    said.add_argument("why", nargs="?", default="")
    look = sub.add_parser("status")
    look.add_argument("name", nargs="?")
    args = parser.parse_args(argv)
    if args.command == "export":
        export(args)
    elif args.command == "import":
        import_batch(args)
    elif args.command == "review":
        review(args)
    elif args.command == "verdict":
        verdict(args)
    else:
        status(args)


if __name__ == "__main__":
    main()
