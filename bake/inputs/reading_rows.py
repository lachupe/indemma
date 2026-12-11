from __future__ import annotations

from bake.inputs.instance_types import TYPES

READING_CONF = 0.4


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
