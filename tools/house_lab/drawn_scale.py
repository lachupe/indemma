"""A house drawn smaller than its rooms are: every metre of its plan at the scale of the room it stands in, which is that of the people in it."""
from __future__ import annotations

ROUND = 4
LENGTHS = ("origin", "size", "points", "apex")
PLAN = ("wall_top", "body", "inside", "stands")
OWN = ("hearth", "bare_earth", "round", "under")


class NoScale(ValueError):
    pass


def metres(value: object, scale: float) -> object:
    return [metres(one, scale) for one in value] if isinstance(value, list) else round(value * scale, ROUND)


def rows_at(rows: list[dict], scale: float) -> list[dict]:
    return [{name: metres(value, scale) if name in LENGTHS else value for name, value in row.items()} for row in rows]


def plan_at(plan: dict, scale: float, size: tuple[float, float]) -> dict:
    """The plan in the metres of the place round it. The doorways keep the measure of their way, by which the game knows them."""
    if scale == 1.0:
        return plan
    if held := [name for name in OWN if name in plan]:
        raise NoScale(f"a smaller house with {', '.join(held)} is not drawn yet")
    made = {**plan, "size": list(size), "scale": scale, **{name: metres(plan[name], scale) for name in PLAN if name in plan}}
    made["placements"], made["miniature_ground"] = (rows_at(plan[name], scale) for name in ("placements", "miniature_ground"))
    if "doors" in plan:
        made["doors"] = [{**part, "ground": rows_at(part["ground"], scale)} for part in plan["doors"]]
    return made
