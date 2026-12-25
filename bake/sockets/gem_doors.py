"""A door way into a gem's space (an exit table row whose `way` is `door`) is the model's own door, or a leaf the model's own size.

The model's doors are those of its pieces (the row's piece and each part: the piece's gem block `doors`, a bearing in the piece's frame turned by
the part's turn, a width and height in metres at the part's scale and the row's). An exit whose side meets one of them within
socket_fit.DOOR_SPREAD is OWNED: the model draws that door itself, so the way hangs no kit arch and no kit leaf in front of it and a hidden one
draws nothing before it is found (bake/ways/way_records.py gem_doors()). An exit no door of the model meets keeps a leaf, at the scale of the
model and never higher than its lowest wall (gem_fronts.apply() writes the opening)."""
from __future__ import annotations

from bake.inputs import ditch_spec

SIDE_NAME = {"N": "north", "E": "east", "S": "south", "W": "west"}


def model_doors(s, pieces, turn=None):
    """[{"bearing", "width", "height"}] of the doors the model of resolved row `s` stands, in the gem's frame, in metres."""
    scale = float(s.get("scale", 1.0) or 1.0)
    out = []
    placed = ([{"piece": s.get("piece"), "turn": float(s.get("turn", 0.0) or 0.0) if turn is None else float(turn), "scale": 1.0}] if s.get("piece") else []) + list(s.get("parts") or ())
    for part in placed:
        gem = (pieces or {}).get(part.get("piece")) or {}
        k = scale * float(part.get("scale", 1.0) or 1.0)
        for door in gem.get("doors") or ():
            if isinstance(door, dict) and float(door.get("height", 0.0)) > 0.0:
                out.append({"bearing": (float(door["bearing"]) + float(part.get("turn", 0.0) or 0.0)) % 360.0,
                            "width": float(door.get("width", 0.0)) * k, "height": float(door["height"]) * k})
    return out


def lowest_wall(s, pieces):
    """The least height in metres of the model's pieces at their scale (the wall a leaf may not top); 0 when no piece is known."""
    scale = float(s.get("scale", 1.0) or 1.0)
    placed = ([{"piece": s.get("piece"), "scale": 1.0}] if s.get("piece") else []) + list(s.get("parts") or ())
    heights = []
    for part in placed:
        gem = (pieces or {}).get(part.get("piece")) or {}
        if float(gem.get("model_height", 0.0)) > 0.0 and gem.get("doors"):
            heights.append(float(gem["model_height"]) * scale * float(part.get("scale", 1.0) or 1.0))
    return min(heights) if heights else 0.0


def door_ways(s, pieces, turn=None):
    """[{"room", "direction", "owned", "width", "height", "scale", "wall"}] one per `door` exit of resolved row `s`: `owned` with the model door's
    measured width and height, else the row's scale and the lowest wall for the leaf (width and height 0)."""
    from bake.sockets import socket_fit
    doors = model_doors(s, pieces, turn)
    wall = lowest_wall(s, pieces)
    out = []
    for entry in s.get("exits") or ():
        if entry.get("way") != "door" or entry.get("side") not in SIDE_NAME:
            continue
        bearing = ditch_spec.BEARING[SIDE_NAME[entry["side"]]]
        met = [d for d in doors if socket_fit.apart(d["bearing"], bearing) <= socket_fit.DOOR_SPREAD]
        door = min(met, key=lambda d: d["height"]) if met else None
        out.append({"room": str(entry["room"]), "direction": str(entry["direction"]), "owned": door is not None,
                    "width": round(door["width"], 3) if door else 0.0, "height": round(door["height"], 3) if door else 0.0,
                    "scale": min(float(s.get("scale", 1.0) or 1.0), 1.0), "wall": round(wall, 3)})
    return out
