from __future__ import annotations

PROSE = ("by", "disagree")


class NoSides(ValueError):
    pass


def sides(table):
    """The `sides` section of the way records: the edge table's section with every row less its PROSE fields, nothing decided."""
    held = table.get("sides") if isinstance(table, dict) else None
    if not isinstance(held, dict):
        raise NoSides("the edge table has no sides section")
    out = {field: reals(value) for field, value in held.items() if field != "rows"}
    out["rows"] = {key: {field: reals(value) for field, value in row.items() if field not in PROSE} for key, row in held.get("rows", {}).items()}
    return out


def reals(value):
    """`value` as Godot holds a parsed JSON value: every number a real."""
    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        return float(value)
    if isinstance(value, list):
        return [reals(item) for item in value]
    if isinstance(value, dict):
        return {key: reals(item) for key, item in value.items()}
    return value


def counts(section):
    """{"side KIND": rows} of a `sides` section."""
    found = {}
    for row in section.get("rows", {}).values():
        kind = "side " + str(row.get("kind", ""))
        found[kind] = found.get(kind, 0) + 1
    return found
