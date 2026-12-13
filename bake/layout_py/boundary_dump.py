from __future__ import annotations

import gzip
import json
import os
import sys

from bake.layout_py import godot_values

SCHEMA = 1
BOUNDARIES = ("B3", "B4a", "B4", "B6", "B8", "B9", "B9f", "B10")
STATE = ("layout", "catalogue", "overlay", "rules", "extra")
EXTRA = {"B3": ("moves", "placed", "spaces", "positions"), "B4a": ("holder", "groups"), "B4": (), "B6": ("base_moved", "solved"), "B8": ("paces",), "B9": ("seated",),
         "B9f": ()}


class Boundary:
    def __init__(self, name, parts, godot="", unchecked=frozenset()):
        self.name = name
        self.parts = parts
        self.godot = godot
        self.unchecked = unchecked

    def __getattr__(self, name):
        try:
            return self.__dict__["parts"][name]
        except KeyError:
            raise AttributeError(name) from None

    def __repr__(self):
        return "Boundary(%s: %s)" % (self.name, ", ".join(self.parts))


def path_of(folder, name):
    packed = os.path.join(folder, name + ".json.gz")
    return packed if os.path.exists(packed) or not os.path.exists(packed[:-3]) else packed[:-3]


def read(path):
    if path.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            tree = json.load(handle)
    else:
        with open(path, "rt", encoding="utf-8") as handle:
            tree = json.load(handle)
    if tree.get("schema") != SCHEMA:
        raise ValueError("%s: a layout dump of schema %r, expected %d" % (path, tree.get("schema"), SCHEMA))
    return tree


def from_tree(tree):
    decoder = godot_values.Decoder()
    parts = {}
    for name, value in tree["parts"]:
        parts[name] = decoder.decode(value)
    if isinstance(parts.get("extra"), list):
        parts["extra"] = {pair[0]: pair[1] for pair in parts["extra"]}
    return Boundary(tree["boundary"], parts, tree.get("godot", ""), decoder.unchecked)


def load(path):
    return from_tree(read(path))


def to_tree(boundary):
    encoder = godot_values.Encoder()
    parts = []
    for name, value in boundary.parts.items():
        if name == "extra" and isinstance(value, dict):
            value = [[key, item] for key, item in value.items()]
        parts.append([name, encoder.encode(value)])
    return {"schema": SCHEMA, "boundary": boundary.name, "godot": boundary.godot, "parts": parts}


def write(path, boundary):
    from bake.shared.gzip_io import gzip_writer
    if path.endswith(".gz"):
        with gzip_writer(path, "wt") as handle:
            json.dump(to_tree(boundary), handle, separators=(",", ":"), allow_nan=False)
    else:
        with open(path, "wt", encoding="utf-8") as handle:
            json.dump(to_tree(boundary), handle, separators=(",", ":"), allow_nan=False)


def main(argv=None):
    import argparse
    from bake.layout_py import exact_compare
    parser = argparse.ArgumentParser(description="Load a layout boundary dump (FEAT.599, made by the Godot layout before 3l left it), write it back and compare the two.")
    parser.add_argument("dump")
    parser.add_argument("--again", default=None, help="where the dump is written back; compared with the original after reading it again")
    a = parser.parse_args(argv)
    first = load(a.dump)
    print(first)
    if a.again:
        write(a.again, first)
        report = exact_compare.compare(first.name, load(a.again), first)
        print(report)
        return 0 if report.same else 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
