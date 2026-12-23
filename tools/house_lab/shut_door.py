from __future__ import annotations

from tools.house_lab.trade_front import box

LEAF_THICK, LEAF_FRONT = 0.2, 0.17
STRAP_HIGH, STRAP_REACH, STRAP_PROUD = 0.12, 0.75, 0.03
STRAPS_AT = (0.18, 0.8)
RING, RING_HIGH, RING_IN = 0.18, 1.25, 0.22


def rows(lintel: dict) -> list[dict]:
    wide, high = lintel["size"][0], lintel["origin"][1] - lintel["size"][1] / 2
    foot, yaw = [lintel["origin"][0], 0.0, lintel["origin"][2]], lintel["yaw"]
    reach, ahead = wide * STRAP_REACH, LEAF_FRONT + STRAP_PROUD / 2
    return [box("painted/leaf", "painted_leaf", foot, yaw, (0.0, high / 2, LEAF_FRONT - LEAF_THICK / 2), (wide, high, LEAF_THICK), 0.0, "oak"),
            *(box(f"painted/strap-{at}", "painted_strap", foot, yaw, ((reach - wide) / 2, high * share, ahead), (reach, STRAP_HIGH, STRAP_PROUD), 0.0, "iron")
              for at, share in enumerate(STRAPS_AT)),
            box("painted/ring", "painted_ring", foot, yaw, (wide / 2 - RING_IN, RING_HIGH, ahead), (RING, RING, STRAP_PROUD), 0.0, "iron")]
