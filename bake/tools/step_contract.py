from __future__ import annotations

import argparse
import json
import os
import sys
import textwrap

from bake import bake_inputs, recipe, step_folders

BEGIN = "begin"
WIDTH = 150


def writers():
    return {kind: tag for tag in step_folders.order() for kind in step_folders.kind_writes(tag)}


def files_read(tag):
    out = {}
    for name, producer in step_folders.links(tag).items():
        if producer != step_folders.DATA:
            out.setdefault(producer, []).append(name)
    return {producer: sorted(names) for producer, names in out.items()}


def kinds_read(tag):
    made, out = writers(), {}
    for kind in step_folders.kind_reads(tag):
        out.setdefault(made.get(kind, BEGIN), []).append(kind)
    return out


def committed(tag):
    code = recipe.RELEASE_STEPS[tag]
    sources = bake_inputs.INPUTS if code.sources is True else code.sources or ()
    linked = {path for source, path in code.reads if source == step_folders.DATA}
    return sorted(set(sources) | set(step_folders.step_data(tag)) | set(step_folders.static_data(tag)) | linked)


def other_writers(tag):
    mine, out = set(step_folders.file_writes(tag)), {}
    for other in step_folders.order():
        if other != tag:
            for name in mine & set(step_folders.file_writes(other)):
                out.setdefault(name, []).append(other)
    return out


def readers_of_files(tag):
    out = {name: [] for name in step_folders.file_writes(tag)}
    for reader in step_folders.order():
        for name in files_read(reader).get(tag, ()):
            if name in out:
                out[name].append(reader)
    return out


def readers_of_kinds(tag):
    out = {kind: [] for kind in step_folders.kind_writes(tag)}
    for reader in step_folders.order():
        for kind in step_folders.kind_reads(reader):
            if kind in out and reader != tag:
                out[kind].append(reader)
    return out


def used(tag, work):
    path = os.path.join(step_folders.folder(work, tag), step_folders.DONE)
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("touched")


def unused(tag, held):
    named = {name for names in files_read(tag).values() for name in names}
    return [("files it never opened", sorted(named - set(held["opened"]) - set(held["asked"]))),
            ("files it only looked for", sorted(named & set(held["asked"]))),
            ("pieces it never read", sorted(set(step_folders.kind_reads(tag)) - set(held["kinds"])))]


def engine(tag):
    return "Python that starts Godot" if recipe.GODOT_RUN in recipe.RELEASE_STEPS[tag].files else "Python"


def lines_of(label, names):
    return textwrap.wrap("%s: %s" % (label, " ".join(names)), WIDTH, initial_indent="  ", subsequent_indent="      ",
                         break_long_words=False, break_on_hyphens=False)


def by_readers(readers):
    out = {}
    for name, tags in readers.items():
        out.setdefault(tuple(tags), []).append(name)
    return sorted(out.items(), key=lambda row: (-len(row[0]), row[0]))


def text(tag):
    code = recipe.RELEASE_STEPS[tag]
    out = ["Step %s, %s, starts at %s" % (tag, engine(tag), code.entry or "a shell command"), "", "It may read"]
    files, kinds = files_read(tag), kinds_read(tag)
    for producer in [BEGIN] + step_folders.order():
        if producer in files:
            out += lines_of("files of step %s" % producer, files[producer])
        if producer in kinds and producer != tag:
            out += lines_of("pieces of %s" % (producer if producer == BEGIN else "step " + producer), kinds[producer])
    if committed(tag):
        out += lines_of("committed files that its row or its scripts name", committed(tag))
    if tag in step_folders.OUTSIDE:
        return "\n".join(out[:-1 if out[-1] == "It may read" else None] + ["", "It stands outside the rules for what a step writes, and it always runs: it " + code.always])
    out += lines_of("any other committed file under data/ or assets/", ["noted when its Python opens it, and a change wakes the step"])
    out += lines_of("the map and the per-room layers (bake/shared/overlay_defaults.py)", ["they count only through the pieces and files named above; the runner stops a step whose Python opens one besides them"])
    if step_folders.kind_writes(tag):
        out += ["  the pieces it wrote in the bake before, of every kind it writes"]
    out += ["", "It must write"]
    for label, readers in (("files", readers_of_files(tag)), ("pieces", readers_of_kinds(tag))):
        for tags, names in by_readers(readers):
            out += lines_of("%s, read by %s" % (label, "step " + " ".join(tags) if tags else "no other step"), sorted(names))
    for tags, names in by_readers(other_writers(tag)):
        out += lines_of("of these files step %s writes too, against rule 1.3" % " ".join(tags), sorted(names))
    return "\n".join(out)


def held_against(tag, work):
    held = used(tag, work)
    if held is None:
        return "The run at %s kept no list of what step %s opened." % (work, tag)
    out = ["What its row names and the run at %s did not use" % work]
    for label, names in unused(tag, held):
        out += lines_of(label, names) if names else []
    if len(out) > 1:
        out.append("  a run that took kept results opens less than a run from nothing: cut a row only by a run that worked everything out")
    if recipe.GODOT_RUN in recipe.RELEASE_STEPS[tag].files:
        out.append("  what its scripts in Godot opened is not in the list")
    return "\n".join(out if len(out) > 1 else out + ["  nothing"])


def use_overview(work):
    rows = []
    for tag in step_folders.order():
        held = used(tag, work)
        if held is not None:
            files, kinds = sum(map(len, files_read(tag).values())), len(step_folders.kind_reads(tag))
            rows.append("%-5s %-24s opened %3d of %3d files, read %3d of %3d kinds of pieces" % (tag, engine(tag), len(held["opened"]), files, len(held["kinds"]), kinds))
    return "\n".join(rows) or "No step of the run at %s kept a list of what it opened." % work


def overview():
    rows = []
    for tag in step_folders.order():
        sources = sorted((set(files_read(tag)) | set(kinds_read(tag))) - {tag}, key=lambda name: ([BEGIN] + step_folders.order()).index(name))
        rows.append("%-5s %-24s %3d files %3d kinds of pieces   reads from: %s" % (
            tag, engine(tag), len(step_folders.file_writes(tag)), len(step_folders.kind_writes(tag)), " ".join(sources) or "nothing"))
    return "\n".join(rows)


def main(argv=None):
    parser = argparse.ArgumentParser(description="What a release step may read and must write, printed from bake/recipe.py.")
    parser.add_argument("tag", nargs="?", choices=step_folders.order(), metavar="TAG", help="a step's tag, for instance 7s; without it one line for every step")
    parser.add_argument("--run", metavar="WORK", help="the work folder of a finished bake: print what the step's row names and that run did not use")
    args = parser.parse_args(argv)
    if args.run:
        print(held_against(args.tag, args.run) if args.tag else use_overview(args.run))
    else:
        print(text(args.tag) if args.tag else overview())
    return 0


if __name__ == "__main__":
    sys.exit(main())
