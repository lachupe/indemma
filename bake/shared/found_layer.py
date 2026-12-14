"""found.json as the bake reads it: the one accessor of the found layer for every bake reader, and the one sum every freshness path keys it
by. The found tool reaches the bake only through this view of its data (the user, 2026-12-14; ADR 0354): a rewrite that changes no part of it (the
layout of the text, key order, a whole number written as 1.0, the header's time, tool or census, the review state `held` and `retired`, the
facts no step reads) is no change of the bake's input and rebakes nothing.

The view holds, of the parsed file: `world` and `schema`; of the header `found` its `format`, `rules`, `steps` and `layers` (the layout's
found_state, found_holds and fingerprint check); `spaces`, `rooms` (the rule's moves and banks) and `bake` whole; of `facts` the sky, the
masonry and the chambers (bake/inputs/sky.py, bake/cave_shell/masonry.py, the props step's sky piece). sum_of() is the sha256 of the view
parsed as Godot parses it (every whole number one value however written) and laid out with sorted keys."""
from __future__ import annotations

import hashlib
import json
import os

from bake.shared import reads
from bake.shared.common import PROJECT
from bake.shared.godot_variant import whole_numbers

REL = "data/overlays/found.json"
PATH = os.path.join(PROJECT, REL)
HEADER = ("format", "layers", "rules", "steps")
FACTS = ("chamber", "masonry", "sky")
WHOLE = ("bake", "rooms", "spaces", "schema", "world")


def view(doc):
    """What the bake reads of the parsed found layer `doc`, in its own shape."""
    out = {name: doc[name] for name in WHOLE if name in doc}
    header = doc.get("found")
    if isinstance(header, dict):
        out["found"] = {name: header[name] for name in HEADER if name in header}
    facts = doc.get("facts")
    if isinstance(facts, dict):
        out["facts"] = {name: facts[name] for name in FACTS if name in facts}
    return out


def load(path=None, parse=json.loads):
    """view() of the found layer at `path` (default PATH), its text parsed by `parse` (the layout port passes Godot's parser)."""
    with open(path or PATH, encoding="utf-8") as handle:
        return view(parse(handle.read()))


def is_found(path):
    """Whether `path` is a project's found layer."""
    return str(path).replace(os.sep, "/").endswith("/" + REL) or str(path).replace(os.sep, "/") == REL


def canonical(doc):
    return json.dumps(whole_numbers(view(doc)), sort_keys=True, separators=(",", ":"), ensure_ascii=False)


@reads.for_caller
def sum_of(path=None):
    """The found layer's sum by its view: "read:<sha256>"; "missing" where there is no file; a file that is no JSON by its bytes."""
    path = path or PATH
    if not os.path.isfile(path):
        return "missing"
    with open(path, "rb") as handle:
        raw = handle.read()
    try:
        doc = json.loads(raw)
    except ValueError:
        return "bytes:" + hashlib.sha256(raw).hexdigest()
    if not isinstance(doc, dict):
        return "bytes:" + hashlib.sha256(raw).hexdigest()
    return "read:" + hashlib.sha256(canonical(doc).encode("utf-8")).hexdigest()
