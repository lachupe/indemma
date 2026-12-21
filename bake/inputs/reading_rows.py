from __future__ import annotations

import os

from bake.inputs import hand_layers
from bake.inputs.instance_types import TYPES
from bake.shared import hand_layer_files, paths

READING_CONF = 0.4
INSTANCE_ROWS = "data/overlays/readings_instances.json"
INSTANCE_HAND = "data/overlays/" + os.path.basename(hand_layer_files.path_of("instances"))


def snap(conf):
    return conf if isinstance(conf, (int, float)) and not isinstance(conf, bool) else 0.0


def reading_refused(row):
    """Why a reading row is not taken ([] when it is): a type off the list or below READING_CONF, a doubt on its type or sites."""
    out = []
    if row.get("type") not in TYPES or row.get("type") == "ruin":
        out.append("type %r" % (row.get("type"),))
    if snap(row.get("conf")) < READING_CONF:
        out.append("type conf %s" % row.get("conf"))
    on = row.get("doubt_on")
    if on is None:      # a table of the checker before gri-3c: its doubt lines start with the question id
        on = [str(d).split(":", 1)[0] for d in row.get("doubt") or []]
    out += [d for d in row.get("doubt") or [] if str(d).split(":", 1)[0] in ("type", "sites")]
    if not out and any(q in ("type", "sites") for q in on):
        out.append("a doubt on its type or sites")
    return out


def instance_readings(project):
    rows = paths.read_json(os.path.join(project, INSTANCE_ROWS), missing_ok=True, default={}).get("rows", {})
    hand_path = os.path.join(project, INSTANCE_HAND)
    hand = hand_layers.read(hand_path).get("spaces", {})
    return {space: row for space, row in rows.items() if space not in hand and not reading_refused(row)}


def space_types(rows):
    """Only whole-space evidence can classify the shared icon of all entrances."""
    out = {}
    for space, row in rows.items():
        sites = row.get("sites") or []
        kind = row["type"]
        fallback = kind if len(sites) == 1 else ""
        if all(isinstance(site, dict) and (site.get("type") or fallback) == kind for site in sites):
            out[space] = kind
    return out


def frame_types(tx, frame):
    row = tx.get("entry", INSTANCE_ROWS + "#rows#" + frame)
    if not row or reading_refused(row) or tx.get("entry", INSTANCE_HAND + "#spaces#" + frame) is not None:
        return {}
    return space_types({frame: row})
