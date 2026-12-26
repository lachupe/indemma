"""A way from the land into a city drawn as a model: whether an edge is one, and which of its faces a fence or hedge shuts from inside."""
from __future__ import annotations

CITY_PIECES = ("town", "village")
ACROSS = "across"


def into_city(edge):
    portal = edge.get("portal") or {}
    return str(portal.get("gem_old_piece") or portal.get("piece", portal.get("icon", ""))) in CITY_PIECES


def fenced_inside(edge):
    shown = str((edge.get("portal") or {}).get("face", ""))
    if not into_city(edge) or shown not in ("a", "b", ACROSS):
        return ""
    inner = "b" if shown == "a" else "a"
    return inner if edge.get(inner) and str((edge.get("closure_" + inner) or {}).get("kind", "")) in ("fence", "hedge") else ""
