from __future__ import annotations

import argparse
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
    return sorted(set(sources) | set(step_folders.step_data(tag)) | linked)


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
        out += lines_of("committed", committed(tag))
    if tag in kinds:
        out += lines_of("its own pieces of the bake before", kinds[tag])
    out += ["", "It must write, and nobody else may"]
    for label, readers in (("files", readers_of_files(tag)), ("pieces", readers_of_kinds(tag))):
        for tags, names in by_readers(readers):
            out += lines_of("%s, read by %s" % (label, "step " + " ".join(tags) if tags else "no other step"), sorted(names))
    return "\n".join(out)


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
    tag = parser.parse_args(argv).tag
    print(text(tag) if tag else overview())
    return 0


if __name__ == "__main__":
    sys.exit(main())
