"""found.json as the bake reads it: the one accessor of the found layer for every bake reader, and the one sum every freshness path keys it
by. The found tool reaches the bake only through this view of its data (the user, 2026-12-14; ADR 0354): a rewrite that changes no part of
it (the layout of the text, key order, a whole number written as 1.0, the header's time, tool or census, the review state `held` and
`retired`, the facts no step reads, the stamps) is no change of the bake's input and rebakes nothing.

The view holds, of the parsed file: `world` and `schema`; of the header `found` its `format` and `steps` (the layout's found_holds); `spaces`
and `rooms` (the rule's moves, unders and banks) whole; of `bake` all but its stamp, map name and counts; of `facts` the sky, the masonry
and the chambers (bake/inputs/sky.py, bake/cave_shell/masonry.py, the props step's sky piece).

The stamps (stamps(): the header's `rules` and `layers`, the fingerprints of the code and the shipped layers the file was made from, and
`bake.layers`) say whether the data is still valid, not what it is. They are no part of the view or the sum: the release refuses to start
where they differ from today's fingerprints (bake/layout_py/found_fresh.py, ADR 0352), and those fingerprints are of code and layers every
step that depends on them already keys. The readers that judge validity (spaces.found_bake(), the layout's space_rules_load) read them
through stamps() and refuse or report, never key them.

digest() is the sha256 of a view laid out with sorted keys, every whole number one value however written (canonical())."""
from __future__ import annotations

import hashlib
import json
import math
import os
import sys
from decimal import Decimal

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REL = "data/overlays/found.json"
PATH = os.path.join(PROJECT, REL)
HEADER = ("format", "steps")
FACT_SPEC_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "found_facts.json")


def _load_fact_spec():
    with open(FACT_SPEC_PATH, encoding="utf-8") as handle:
        raw = json.load(handle)
    return {name: (str(spec["shape"]), bool(spec["optional"]), bool(spec["in_view"])) for name, spec in raw.items()}


FACT_SPEC = _load_fact_spec()
FACTS = tuple(sorted(name for name, (_shape, _optional, in_view) in FACT_SPEC.items() if in_view))
WHOLE = ("rooms", "spaces", "schema", "world")
BAKE_LEFT_OUT = ("held", "layers", "map", "rooms")
HEADER_STAMPS = ("layers", "rules")
VIEWED = set()


def view(doc):
    """What the bake reads of the parsed found layer `doc`, in its own shape."""
    out = {name: doc[name] for name in WHOLE if name in doc}
    header = doc.get("found")
    if isinstance(header, dict):
        out["found"] = {name: header[name] for name in HEADER if name in header}
    bake = doc.get("bake")
    if isinstance(bake, dict):
        out["bake"] = {name: value for name, value in bake.items() if name not in BAKE_LEFT_OUT}
    facts = doc.get("facts")
    if isinstance(facts, dict):
        selected = {name: facts[name] for name in FACTS if name in facts}
        for name in FACTS:
            shape, optional, _in_view = FACT_SPEC[name]
            empty = {} if shape == "keyed" else []
            if optional and selected.get(name) == empty:
                selected.pop(name)
        out["facts"] = selected
    return out


def document(doc):
    """The whole parsed found layer `doc`, as the authoring and status verbs read it (they write or report the file; the bake reads view())."""
    return doc


def stamps(doc):
    """The validity stamps of the parsed found layer `doc`: the header's "rules" and "layers", and "bake", the bake section's layer stamp."""
    header = doc.get("found") if isinstance(doc.get("found"), dict) else {}
    bake = doc.get("bake") if isinstance(doc.get("bake"), dict) else {}
    out = {name: header[name] for name in HEADER_STAMPS if name in header}
    out["bake"] = bake.get("layers", "")
    return out


def load(path=None, parse=json.loads, part=view):
    """`part` (view(), stamps() or document()) of the found layer at `path` (default PATH), its text parsed by `parse` (the layout port
    passes Godot's parser); an OSError where there is no file and a ValueError where it is no JSON object: a reader refuses either,
    never reads it as empty (tests/test_found_layer_sum.py holds every reader to that). A recording holds the read as the view's (reads kind "v"): keyed by its
    sum_of(), whatever the file is called, never by its bytes or size; VIEWED holds every path read so in this process, for the caches
    that record opens (bake/shared/call_cache.py read_sha())."""
    path = path or PATH
    with open(path, encoding="utf-8") as handle:
        doc = parse(handle.read())
    recorder = _recorder()
    if recorder is not None:
        recorder.viewed(path)
    VIEWED.add(os.path.abspath(path))
    if not isinstance(doc, dict):
        raise ValueError("%s is no JSON object" % path)
    return part(doc)


def is_found(path):
    """Whether `path` is a project's found layer."""
    path = str(path).replace(os.sep, "/")
    return path == REL or path.endswith("/" + REL)


def exact(text):
    """The parse sum_of() reads with: every number with a fraction or an exponent a Decimal, exact however long."""
    return json.loads(text, parse_float=Decimal)


def canonical(value):
    """`value` with every exactly whole finite number an int, of any size: one value however the file writes it (1, 1.0, 1e20,
    9007199254740993.0); any other Decimal the float the bake reads."""
    if isinstance(value, Decimal):
        return int(value) if value.is_finite() and value == value.to_integral_value() else float(value)
    if isinstance(value, float):
        return int(value) if math.isfinite(value) and value == math.floor(value) else value
    if isinstance(value, dict):
        return {key: canonical(item) for key, item in value.items()}
    if isinstance(value, list):
        return [canonical(item) for item in value]
    return value


def digest(data):
    """The sum of a view: "read:<sha256>"."""
    text = json.dumps(canonical(data), sort_keys=True, separators=(",", ":"), ensure_ascii=False)
    return "read:" + hashlib.sha256(text.encode("utf-8")).hexdigest()


def _recorder():
    """bake/shared/reads.py where it is loaded, else None: a recording runs only where it is, so the accessor needs the standard library
    alone (tools/layout_editor/export.py runs without site packages). sum_of() reads for its caller."""
    reads = sys.modules.get("bake.shared.reads")
    if reads is not None:
        reads.for_caller(sum_of)
    return reads


def sum_of(path=None):
    """The found layer's sum by its view, digest() of load() read exactly (exact()); "missing" where there is no file. A file that is no
    JSON object raises."""
    path = path or PATH
    _recorder()
    if not os.path.isfile(path):
        return "missing"
    return digest(load(path, parse=exact))
