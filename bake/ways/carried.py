from __future__ import annotations

PROSE = ("by", "disagree")


class NoSides(ValueError):
    pass


def sides(table):
    """The `sides` section of the way records: the edge table's section with every row less its PROSE fields, nothing decided."""
    held = table.get("sides") if isinstance(table, dict) else None
    if not isinstance(held, dict):
        raise NoSides("the edge table has no sides section")
    out = dict(held)
    out["rows"] = {key: {field: value for field, value in row.items() if field not in PROSE} for key, row in held.get("rows", {}).items()}
    return out


def counts(section):
    """{"side KIND": rows} of a `sides` section."""
    found = {}
    for row in section.get("rows", {}).values():
        kind = "side " + str(row.get("kind", ""))
        found[kind] = found.get(kind, 0) + 1
    return found
