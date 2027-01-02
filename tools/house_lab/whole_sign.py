"""The painted sign of a trade on a whole house: it hangs beside the doorway of its side, on the hand without a window, as high as the eave lets it."""
from __future__ import annotations

from bake.room_rules.side_records import plot_house
from tools.house_lab import bree_crowns, hull, trade_front
from tools.house_lab.whole_openings import SIDES, on_side
from tools.house_lab.whole_record import NoPlan

OUT, ACROSS, TOP = 1.0, 1.3, 0.16
UNDER_ROOF = 0.05
LOWEST = 3.5
WINDOW = 0.7
ROOFING = ("roof_plane", "thatch_eave")


def turned_along(side: str) -> int:
    """To the right hand of who looks at a wall from outside."""
    axis, sign, _ = SIDES[side]
    return int(sign if axis == "z" else -sign)


def under(roof: list[dict], side: str, spots: list[float], face: float) -> float:
    """The lowest the roof hangs over the place of a sign."""
    found = []
    for row in roof:
        if row["part"] not in ROOFING or row["shape"] != "hull":
            continue
        for along in spots:
            for step in range(6):
                x, _, z = on_side(side, along, 0.0, face + OUT * step / 5)
                cut = hull.section(row["points"], row["faces"], x - row["origin"][0], z - row["origin"][2], 1e-6)
                if cut:
                    found.append(row["origin"][1] + cut[0])
    return min(found, default=float("inf"))


def hung(said: dict, body, ways: list, rows: list[dict], roof: list[dict]) -> list[dict]:
    side = said["side"]
    way = next((way for way in ways if way.side == side), None)
    if way is None:
        raise NoPlan(f"sign is on the {side}: no doorway is there to hang it beside")
    right, face = turned_along(side), body.line(side)
    low, high = body.reach(side)
    aside = way.width / 2 + bree_crowns.SIGN_BESIDE
    at = 0 if SIDES[side][0] == "z" else 2
    windows = [row["origin"][at] for row in rows if row["part"] == "blind_glass"]
    spots = (way.at + right * aside, way.at - right * (aside + bree_crowns.SIGN_REACH))
    free = [spot for spot in spots if low < min(spot, spot + right * ACROSS) and max(spot, spot + right * ACROSS) < high
            and not any(min(spot, spot + right * ACROSS) - WINDOW < glass < max(spot, spot + right * ACROSS) + WINDOW for glass in windows)]
    if not free:
        raise NoPlan(f"sign is on the {side}: no wall beside the doorway is clear of a window")
    up = round(min(bree_crowns.SIGN_HIGH, under(roof, side, [free[0], free[0] + right * ACROSS], face) - TOP - UNDER_ROOF), 2)
    if up < LOWEST:
        raise NoPlan(f"sign is on the {side}: under this eave it hangs at {up:.2f} m, it needs {LOWEST:.2f} m")
    yaw = SIDES[side][2]
    hook = {"key": f"{side}/sign", "part": "inn_sign", "shape": "anchor", "role": "detail", "layer": "walls", "origin": on_side(side, free[0], up, face), "size": [0.0, 0.0, 0.0],
            "yaw": yaw, "pitch": 0.0, "material": trade_front.BOARD_WOOD, "ground": True}
    x, z = trade_front.turned(yaw, trade_front.BOARD_MIDDLE[0], trade_front.BOARD_MIDDLE[2])
    foot = [hook["origin"][0] + x, up + trade_front.BOARD_MIDDLE[1], hook["origin"][2] + z]
    emblem = [trade_front.box(f"{side}/sign/emblem-{i}", "sign_emblem", foot, yaw + trade_front.BOARD_TURN, (along, rise, 0.0), (wide, tall, trade_front.BOARD_THICK + 2 * (trade_front.RELIEF + trade_front.OVER_LAST * i)), 0.0, material, colour)
              for i, (material, colour, along, rise, wide, tall) in enumerate(plot_house.table()["signs"][said["emblem"]])]
    return [hook, *({**row, "layer": "walls", "ground": True} for row in emblem)]
