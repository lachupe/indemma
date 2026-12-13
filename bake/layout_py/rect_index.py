from __future__ import annotations


def delving(record):
    skies = record.get("found", {}).get("skies", {})
    rock = int(skies.get("underground", 0))
    total = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
    if total > 0:
        return rock * 2 > total
    return str(record.get("kind", "")) in ("cave", "mine")
