#!/usr/bin/env python3
"""The picture library: every picture a model is made from, with how it was made, so it can be made again.

docs/current/assets-and-models.md ("The picture library", "Meshy") is the how-to; read them before spending credits.

    tools/images/img.py list [WORD ...]                     free: the pictures, filtered by words in id or subject
    tools/images/img.py show ID | path ID                   free: one picture's record, or its file
    tools/images/img.py new  ID --prompt "..." [--style S] [--model nano-banana-2] [--pose t-pose] [--multi]
    tools/images/img.py vary ID [--as NEW] [--prompt "..." | --subject "..."] [--style S] [--model M]
    tools/images/img.py edit ID --prompt "keep ..., change only ..." [--with ID2 ...] [--as NEW] [--model M]
    tools/images/img.py import FILE ID --provider chatgpt [--prompt "..." | --prompt-file F] [--from ID]
    tools/images/img.py note ID [--verdict "..."] [--subject "..."] [--text "..."]
    tools/images/img.py move OLD NEW                        free: rename, the links to it follow
    tools/images/img.py styles | index                      free: the style blocks; rebuild the catalogue

--style puts the house look before the prompt: a class of tools/meshy/family.json (prompt.py's family, the one source
of the styles), optionally with a culture (wall_module:elven-noldor).

ID is culture/kind/name (elven/walls/wall-panel, men/rangers/ranger-north, beasts/wargs/hungry-warg; lowercase,
digits and dashes). The pictures live under the store (IMAGES_STORE, default <store>/images, the store checkout when there is one, else storage/images beside the main checkout:
tools/store_paths.py), outside git: ID.png beside ID.json, its record. `index` (run after every change) writes the store's CATALOG.html to browse
and the repository's data/images/library.json, all the records, which is committed. Each machine has its own store, so
the index is merged: a record whose picture is not in this store is kept as it is, never dropped.

new, vary and edit spend Meshy credits (nano-banana 3, nano-banana-2 6, nano-banana-pro 9, gpt-image-* 9 from words
and 12 from a picture); the caller confirms the cost first, and --dry prints the request without sending it. A
picture made by hand elsewhere (ChatGPT, Gemini, Midjourney) comes in with import; a FILE.txt beside it is taken as
its prompt. tools/meshy/meshy.py and tools/tripo/tripo.py file what they make and record what they use here.
"""

import argparse
import hashlib
import html
import json
import os
import re
import shutil
import sys
import tempfile
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
sys.path.insert(0, os.path.join(HERE, "..", ".."))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402

STORE = store_paths.store("images")
INDEX = os.environ.get("IMAGES_INDEX", os.path.join(HERE, "..", "..", "data", "images", "library.json"))
ID = re.compile(r"^[a-z0-9][a-z0-9-]*(/[a-z0-9][a-z0-9-]*){1,3}$")
PICTURES = (".png", ".jpg", ".jpeg", ".webp")
# Meshy's picture prices, from words and from a picture (docs/current/assets-and-models.md, "Meshy").
CREDITS = {"nano-banana": (3, 3), "nano-banana-2": (6, 6), "nano-banana-pro": (9, 9)}


def check_id(name):
    if not ID.match(name):
        sys.exit("img.py: %r is not culture/kind/name in lowercase, digits and dashes" % name)
    return name


def sidecar(name):
    return os.path.join(STORE, name + ".json")


def exists(name):
    return os.path.exists(sidecar(name))


def load(name):
    if not exists(name):
        sys.exit("img.py: no picture %s in %s" % (name, STORE))
    return json.load(open(sidecar(name), encoding="utf-8"))


def save(record):
    os.makedirs(os.path.dirname(sidecar(record["id"])), exist_ok=True)
    with open(sidecar(record["id"]), "w", encoding="utf-8") as out:
        json.dump(record, out, indent=1, ensure_ascii=False)
        out.write("\n")


def records():
    found = []
    for root, dirs, files in os.walk(STORE):
        dirs[:] = [d for d in dirs if not d.startswith(".") and d not in ("inbox", "bulk")]
        for name in files:
            if name.endswith(".json"):
                found.append(json.load(open(os.path.join(root, name), encoding="utf-8")))
    return sorted(found, key=lambda r: r["id"])


def picture(name):
    """The picture's file, absolute."""
    record = load(name)
    file = os.path.join(STORE, os.path.dirname(name), record["file"])
    if not os.path.isfile(file):
        rel = (os.path.dirname(name) + "/" if os.path.dirname(name) else "") + record["file"]
        sys.exit("img.py: " + store_paths.missing_message(file, {"path": rel, "sha256": record.get("sha256")}, "images"))
    return file


def digest(file):
    return hashlib.sha256(open(file, "rb").read()).hexdigest()


def by_hash(sha):
    return next((r for r in records() if r.get("sha256") == sha), None)


def free_id(base):
    if not exists(base):
        return base
    n = 2
    while exists("%s-%d" % (base, n)):
        n += 1
    return "%s-%d" % (base, n)


def add(name, file, **fields):
    """Files a copy of FILE as picture NAME (the next free NAME-N if taken) and returns its record; a picture that is
    already in the library, byte for byte, is not filed twice: its record comes back with the new place noted."""
    sha = digest(file)
    known = by_hash(sha)
    if known:
        # Written relative to the folder beside the checkout ("storage/meshy/JOB/image.png"), so no machine is named.
        here = os.path.abspath(file)
        if not here.startswith(STORE) and store_paths.beside(here) not in known.setdefault("kept_at", []) \
                and here not in known["kept_at"]:
            known["kept_at"].append(store_paths.beside(here))
            save(known)
        print("img.py: %s is already in the library as %s" % (file, known["id"]), file=sys.stderr)
        return known
    name = free_id(check_id(name))
    ext = os.path.splitext(file)[1].lower() or ".png"
    target = os.path.join(STORE, name + ext)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    # A copy, not a link: the tools rewrite JOB/image.png in place, which would change a linked library picture.
    shutil.copy2(file, target)
    record = {"id": name, "file": os.path.basename(target), "sha256": sha, "made": time.strftime("%Y-%m-%d"),
              "provider": "unknown", "model": "", "how": "text", "prompt": "", "settings": {}, "from": [],
              "subject": "", "verdict": "", "notes": [], "used_by": []}
    record.update({k: v for k, v in fields.items() if v is not None})
    if not os.path.abspath(file).startswith(STORE):
        record.setdefault("kept_at", [])
        if store_paths.beside(os.path.abspath(file)) not in record["kept_at"]:
            record["kept_at"].append(store_paths.beside(os.path.abspath(file)))
    save(record)
    print("%s (%s)" % (name, target))
    return record


def used(file, entry, name=None):
    """Notes that a tool made something from this picture: by NAME, or else by the file's bytes; a picture the
    library has not seen is filed first, under unsorted/, so nothing a model came from is lost."""
    record = load(name) if name else by_hash(digest(file))
    if record is None:
        record = add("unsorted/" + re.sub(r"[^a-z0-9-]+", "-", entry.get("job", "picture").lower()).strip("-"), file,
                     how="import", notes=["first seen sent to %s %s %s" % (entry.get("tool"), entry.get("step"),
                                                                              entry.get("job"))])
    entry = dict(entry, at=entry.get("at") or time.strftime("%Y-%m-%d %H:%M"))
    record.setdefault("used_by", []).append(entry)
    save(record)
    index(quiet=True)
    return record


# The first style names (2026-10-06, tools/images/styles/*.txt until family.json took them in), as its classes.
OLD_STYLES = {"elven-piece": "wall_module:elven-noldor", "figure-t-pose": "character", "mume-object": "prop",
              "mume-creature": "creature"}


def family():
    """tools/meshy/prompt.py's Family: the one source of the house picture styles."""
    sys.path.insert(0, os.path.join(HERE, "..", "meshy"))
    import prompt
    return prompt, prompt.Family()


def family_style(style):
    """CLASS or CLASS:CULTURE from family.json (prop, weapon, item, wall_module, building, character, creature, icon,
    or an alias such as wall or mob; a culture such as elven-noldor, dwarven, dunedain): the class's view, its house
    look, the culture's block, then the class's closing words (the character's fists)."""
    prompt, fam = family()
    name, _, culture = OLD_STYLES.get(style, style).partition(":")
    name = fam.data.get("class_aliases", {}).get(name, name).replace("-", "_")
    cls = fam.classes.get(name)
    if cls is None:
        sys.exit("img.py: no style %s (family.json classes: %s; old names: %s)" % (
            style, ", ".join(sorted(fam.classes)), ", ".join(OLD_STYLES)))
    if culture and culture not in fam.cultures:
        sys.exit("img.py: no culture %s in family.json (%s)" % (culture, ", ".join(fam.cultures)))
    parts = [cls["picture_view"], fam.data["shared"]["looks"][cls["look"]]]
    if culture:
        parts.append(prompt.culture_picture(fam, culture, gear="gear" in cls))
    # A ruin may carry the ivy and moss its brief asks for (the abandoned watchtower of 17759): its class's ruined close.
    ruined = culture and fam.cultures[culture].get("default_age") == "ruined"
    parts.append(cls.get("picture_close_ruined") if ruined and cls.get("picture_close_ruined") else cls["picture_close"])
    return " ".join(" ".join(parts).split())


def style_text(style):
    return family_style(style)


def styles():
    return sorted(family()[1].classes)


def meshy_task(path, body, dry):
    """One Meshy picture task, waited for; returns it (tools/meshy/meshy.py holds the key and the calls)."""
    sys.path.insert(0, os.path.join(HERE, "..", "meshy"))
    import meshy
    if dry:
        shown = dict(body)
        if "reference_image_urls" in shown:
            shown["reference_image_urls"] = ["(%d pictures)" % len(shown["reference_image_urls"])]
        meshy.check_v2(body, "img.py")
        print(json.dumps(shown, indent=2, ensure_ascii=False))
        sys.exit(0)
    task = meshy.send(path, body, "img.py")
    if task.get("status") != "SUCCEEDED":
        sys.exit("img.py: %s ended %s: %s" % (path, task.get("status"), task.get("task_error")))
    return task


def generate(name, provider, model, prompt, settings, how, sources=(), parents=None, dry=False, **fields):
    """Makes a picture (or a picture and its other views) and files each; returns the records."""
    if provider != "meshy":
        sys.exit("img.py: only Meshy is wired up to make pictures; make it by hand in %s and run import" % provider)
    sys.path.insert(0, os.path.join(HERE, "..", "meshy"))
    import meshy
    if sources:
        # an edit keeps its background, as v1 did (v2 makes it transparent unless told)
        body = {"ai_model": model, "prompt": prompt, "reference_image_urls": [meshy.data_uri(picture(s)) for s in sources],
                "background": "opaque"}
        path = "/image-to-image"
    else:
        # settings as recorded: remove_background False (--keep-background, v1's word) is v2's background "opaque"
        body = dict({"ai_model": model, "prompt": prompt}, **{k: v for k, v in settings.items() if k != "remove_background"})
        if settings.get("remove_background") is False:
            body["background"] = "opaque"
        path = "/text-to-image"
    if settings.get("generate_multi_view"):
        body.pop("aspect_ratio", None)
        body.pop("background", None)   # multi-view pictures are always transparent
        if sources:
            body["generate_multi_view"] = True
    task = meshy_task(path, body, dry)
    made = []
    with tempfile.TemporaryDirectory(dir=store_paths.scratch()) as scratch:
        for n, url in enumerate(meshy.output(task, "image_urls") or []):
            local = os.path.join(scratch, "%d.png" % n)
            urllib.request.urlretrieve(url, local)
            made.append(add(name if n == 0 else "%s-view%d" % (made[0]["id"], n), local, provider=provider,
                            model=model, how=how if n == 0 else "multi-view", prompt=prompt, settings=settings,
                            task=task["id"], credits=task.get("consumed_credits") if n == 0 else 0,
                            **dict(fields, **{"from": [made[0]["id"]] if n else list(parents or sources)})))
    index(quiet=True)
    return made


def link_text(record):
    return "%s %s %s" % (record["id"], record.get("subject", ""), " ".join(u.get("job", "") for u in record.get("used_by", [])))


def elsewhere(found, moved=None):
    """The committed index's records of pictures that are not in this machine's store, kept as they are.

    The store is outside git and each machine has its own, so the index is the union: a record whose sidecar is here
    is this store's (found), every other one belongs to a machine that has not been copied from (the laptop's 71
    records were written away from the desktop on 2026-10-08). moved, {old id: new id}, is a rename made here: the
    old id leaves the index and the others' links follow. An index that does not parse stops the run rather than
    being written over."""
    moved = moved or {}
    if not os.path.exists(INDEX):
        return []
    try:
        listed = json.load(open(INDEX, encoding="utf-8")).get("images", [])
    except (ValueError, AttributeError) as error:
        sys.exit("img.py: %s does not parse (%s); not written over. Repair it (git checkout) and run `index`." % (
            os.path.normpath(INDEX), error))
    here = {r["id"] for r in found}
    kept = []
    for r in listed:
        if r.get("id") in here or r.get("id") in moved or exists(r["id"]):
            continue
        if any(f in moved for f in r.get("from", [])):
            r = dict(r, **{"from": [moved.get(f, f) for f in r["from"]]})
        kept.append(r)
    return kept


def index(quiet=False, moved=None):
    """Writes the committed record of every picture and the store's catalogue.

    The record is this store's pictures merged with those the index already lists from other machines' stores
    (elsewhere()); the catalogue page shows only what is here."""
    found = records()
    other = elsewhere(found, moved)
    listed = sorted(found + other, key=lambda r: r["id"])
    os.makedirs(os.path.dirname(INDEX), exist_ok=True)
    with open(INDEX, "w", encoding="utf-8") as out:
        # The store by its usual name, as the test of no machine's paths wants it: a machine with the store checkout
        # keeps its images in indemma-store/images, which beside() would write and commit (2026-10-27, batch beasts-1).
        json.dump({"store": "storage/images", "count": len(listed), "images": listed}, out, indent=1, ensure_ascii=False)
        out.write("\n")
    thumbs = os.path.join(STORE, ".thumbs")
    try:
        from PIL import Image
    except ImportError:
        Image = None
    groups = {}
    for r in found:
        groups.setdefault("/".join(r["id"].split("/")[:2]), []).append(r)
    cards = []
    for group, members in sorted(groups.items()):
        cards.append("<h2>%s <small>%d</small></h2><div class=grid>" % (html.escape(group), len(members)))
        for r in members:
            src = os.path.join(os.path.dirname(r["id"]), r["file"])
            if Image:
                thumb = os.path.join(thumbs, r["id"] + ".jpg")
                if not os.path.exists(thumb) or os.path.getmtime(thumb) < os.path.getmtime(os.path.join(STORE, src)):
                    os.makedirs(os.path.dirname(thumb), exist_ok=True)
                    im = Image.open(os.path.join(STORE, src)).convert("RGB")
                    im.thumbnail((360, 360))
                    im.save(thumb, quality=85)
                shown = os.path.relpath(thumb, STORE)
            else:
                shown = src
            uses = ", ".join(sorted({"%s %s" % (u.get("tool"), u.get("job")) for u in r.get("used_by", [])}))
            parents = ", ".join(r.get("from", []))
            cards.append(
                "<div class=card><a href='%s'><img loading=lazy src='%s'></a><b>%s</b><span>%s</span>%s%s%s%s"
                "<details><summary>prompt</summary><p>%s</p>%s</details></div>" % (
                    html.escape(src), html.escape(shown), html.escape(r["id"]),
                    html.escape(" · ".join(x for x in (r.get("provider"), r.get("model"), r.get("how"), r.get("made")) if x)),
                    "<i>%s</i>" % html.escape(r["subject"]) if r.get("subject") else "",
                    "<em>%s</em>" % html.escape(r["verdict"]) if r.get("verdict") else "",
                    "<span>from %s</span>" % html.escape(parents) if parents else "",
                    "<span>used: %s</span>" % html.escape(uses) if uses else "",
                    html.escape(r.get("prompt") or "(not known)"),
                    "<p><small>%s</small></p>" % html.escape(r["prompt_source"]) if r.get("prompt_source") else ""))
        cards.append("</div>")
    page = ("<!doctype html><meta charset=utf-8><title>Picture library</title><style>"
            ":root{--bg:#f4f2ee;--fg:#222;--card:#fff;--dim:#666}"
            "@media (prefers-color-scheme:dark){:root{--bg:#1c1c1c;--fg:#ddd;--card:#2a2a2a;--dim:#999}}"
            "body{background:var(--bg);color:var(--fg);font:13px sans-serif;margin:16px}"
            ".grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:10px}"
            ".card{background:var(--card);padding:8px;border-radius:6px;display:flex;flex-direction:column;gap:3px}"
            ".card img{width:100%%;aspect-ratio:1;object-fit:contain;background:#bbb}"
            "span,small,i{color:var(--dim)}em{color:#a55}details p{white-space:pre-wrap}</style>"
            "<h1>Picture library <small>%d pictures, %s</small></h1>%s" % (
                len(found), time.strftime("%Y-%m-%d %H:%M"), "".join(cards)))
    with open(os.path.join(STORE, "CATALOG.html"), "w", encoding="utf-8") as out:
        out.write(page)
    if not quiet:
        print("%d pictures (%d in this store, %d kept from other machines' stores): %s, %s" % (
            len(listed), len(found), len(other), os.path.normpath(INDEX), os.path.join(STORE, "CATALOG.html")))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    listing = sub.add_parser("list")
    listing.add_argument("words", nargs="*")
    for command in ("show", "path"):
        sub.add_parser(command).add_argument("id")
    new = sub.add_parser("new")
    new.add_argument("id")
    new.add_argument("--prompt", required=True, help="what to draw; after the style block when --style is given")
    vary = sub.add_parser("vary")
    vary.add_argument("id")
    vary.add_argument("--prompt", help="the whole prompt anew")
    vary.add_argument("--subject", help="only the part after the style block anew")
    edit = sub.add_parser("edit")
    edit.add_argument("id")
    edit.add_argument("--prompt", required=True, help="what to keep and what to change, e.g. 'keep the figure and the "
                                                     "fists, change only the head to ...'")
    edit.add_argument("--with", dest="others", action="append", default=[], help="another picture to show (up to 4)")
    for command in (new, vary, edit):
        command.add_argument("--model", help="nano-banana (3), nano-banana-2 (6, the default), nano-banana-pro (9), "
                                             "gpt-image-2 (9; 12 from a picture)")
        command.add_argument("--provider", default="meshy")
        command.add_argument("--dry", action="store_true")
        command.add_argument("--subject-note", dest="note", help="what the picture shows, in a few words")
        if command is not edit:
            command.add_argument("--style", help="put before the prompt: a family.json class, CLASS:CULTURE "
                                                 "(wall_module:elven-noldor, character, prop:dwarven)")
            command.add_argument("--pose", choices=["t-pose", "a-pose"])
            command.add_argument("--aspect")
            command.add_argument("--multi", action="store_true", help="the object from several sides (for multi3d)")
            command.add_argument("--keep-background", dest="keep_background", action="store_true",
                                 help="keep the picture's background: a texture or wall art that fills the frame (FEAT.17)")
        if command is not new:
            command.add_argument("--as", dest="new_id", help="the new picture's id (default: ID-2, ID-3, ...)")
    imported = sub.add_parser("import")
    imported.add_argument("file")
    imported.add_argument("id")
    imported.add_argument("--provider", required=True, help="chatgpt, gemini, midjourney, meshy, tripo, mumedb, ...")
    imported.add_argument("--model", default="")
    imported.add_argument("--prompt")
    imported.add_argument("--prompt-file")
    imported.add_argument("--prompt-source", help="where the prompt's words come from, when not from the maker itself")
    imported.add_argument("--from", dest="parents", action="append", default=[])
    imported.add_argument("--how", default="import", help="import, edit, cut (one piece of a sheet), ...")
    imported.add_argument("--subject")
    imported.add_argument("--made", help="YYYY-MM-DD; default the file's date")
    note = sub.add_parser("note")
    note.add_argument("id")
    note.add_argument("--verdict")
    note.add_argument("--subject")
    note.add_argument("--text")
    move = sub.add_parser("move")
    move.add_argument("old")
    move.add_argument("new")
    sub.add_parser("styles")
    sub.add_parser("index")
    args = parser.parse_args()

    if args.command == "list":
        for r in records():
            if all(w.lower() in link_text(r).lower() for w in args.words):
                print("%-40s %-9s %-15s %-10s %s" % (r["id"], r.get("provider"), r.get("model"), r.get("how"),
                                                     r.get("subject", "")))
    elif args.command == "show":
        print(json.dumps(load(args.id), indent=1, ensure_ascii=False))
    elif args.command == "path":
        print(picture(args.id))
    elif args.command == "styles":
        for s in styles():
            print("%s: %s\n" % (s, style_text(s)))
        print("old names: " + ", ".join("%s = %s" % kv for kv in OLD_STYLES.items()))
    elif args.command == "index":
        index()
    elif args.command == "new":
        settings = {k: v for k, v in (("pose_mode", args.pose), ("aspect_ratio", args.aspect or "1:1"),
                                      ("generate_multi_view", args.multi or None)) if v}
        if args.keep_background:
            settings["remove_background"] = False
        prompt = (style_text(args.style) + " " + args.prompt) if args.style else args.prompt
        generate(check_id(args.id), args.provider, args.model or "nano-banana-2", prompt, settings, "text",
                 dry=args.dry, style=args.style, subject_prompt=args.prompt if args.style else None, subject=args.note)
    elif args.command == "vary":
        source = load(args.id)
        style = args.style or source.get("style")
        subject = args.subject or source.get("subject_prompt")
        if args.prompt:
            prompt, style, subject = args.prompt, None, None
        elif style and subject:
            prompt = style_text(style) + " " + subject
        elif args.style:
            prompt, subject = style_text(style) + " " + source["prompt"], source["prompt"]
        else:
            prompt = source.get("prompt") or sys.exit("img.py: %s has no prompt on record; give --prompt" % args.id)
        settings = dict(source.get("settings") or {})
        settings.update({k: v for k, v in (("pose_mode", args.pose), ("aspect_ratio", args.aspect),
                                           ("generate_multi_view", args.multi or None)) if v})
        if args.keep_background:
            settings["remove_background"] = False
        settings = {k: v for k, v in settings.items()
                    if k in ("pose_mode", "aspect_ratio", "generate_multi_view", "remove_background")}
        # The same maker's model unless told otherwise; a picture from elsewhere is made again with Meshy's default.
        model = args.model or (source.get("model") if source.get("provider") == "meshy" else "nano-banana-2")
        generate(check_id(args.new_id or free_id(args.id)), args.provider, model, prompt, settings, "vary",
                 parents=[args.id], dry=args.dry, style=style, subject_prompt=subject,
                 subject=args.note or source.get("subject"))
    elif args.command == "edit":
        sources = [args.id] + args.others
        for s in sources:
            load(s)
        model = args.model or "nano-banana-2"
        generate(check_id(args.new_id or free_id(args.id)), args.provider, model, args.prompt, {}, "edit", sources,
                 dry=args.dry, subject=args.note or load(args.id).get("subject"))
    elif args.command == "import":
        prompt = args.prompt
        if args.prompt_file:
            prompt = open(args.prompt_file, encoding="utf-8").read().strip()
        beside = os.path.splitext(args.file)[0] + ".txt"
        if prompt is None and os.path.exists(beside):
            prompt = open(beside, encoding="utf-8").read().strip()
        for p in args.parents:
            load(p)
        add(args.id, args.file, provider=args.provider, model=args.model, how=args.how, prompt=prompt or "",
            prompt_source=args.prompt_source, subject=args.subject or "", **{"from": args.parents},
            made=args.made or time.strftime("%Y-%m-%d", time.localtime(os.path.getmtime(args.file))))
        index(quiet=True)
    elif args.command == "note":
        record = load(args.id)
        if args.verdict is not None:
            record["verdict"] = args.verdict
        if args.subject is not None:
            record["subject"] = args.subject
        if args.text:
            record.setdefault("notes", []).append("%s: %s" % (time.strftime("%Y-%m-%d"), args.text))
        save(record)
        index(quiet=True)
    elif args.command == "move":
        record = load(args.old)
        if exists(check_id(args.new)):
            sys.exit("img.py: %s is taken" % args.new)
        old_file, old_sidecar = picture(args.old), sidecar(args.old)
        record["id"] = args.new
        record["file"] = os.path.basename(args.new) + os.path.splitext(record["file"])[1]
        os.makedirs(os.path.dirname(sidecar(args.new)), exist_ok=True)
        shutil.move(old_file, os.path.join(STORE, os.path.dirname(args.new), record["file"]))
        os.remove(old_sidecar)
        save(record)
        for other in records():
            if args.old in other.get("from", []):
                other["from"] = [args.new if f == args.old else f for f in other["from"]]
                save(other)
        index(quiet=True, moved={args.old: args.new})
        print("%s -> %s" % (args.old, args.new))


if __name__ == "__main__":
    main()
