"""FIX.1773: the ways into the water over a closed side. A water room's side is closed only if neither room has a way through it: where the
room behind has a walked exit into the water that the water has none back for, the bank does not rise on that exit's line, over
walk_opening.CLEAR_WAY, and ends beside it as it ends at other open ends (CLOSED_TAPER). A hidden way, a climb and a fall keep the full bank.
open_ways() is asked once (water_bake.closed_side_banks()) and shipped in water.json `open_ways`; share() is what every reader of it asks."""
from __future__ import annotations

import numpy as np

from bake.land.water_rules import WATER_GAP
from bake.shared import exit_rule, walk_opening
from bake.water.rect_faces import faces_across


def open_ways(zones, rooms):
    """[[water room, side, x, y]] of the closed sides `zones` (water_verdict.closed_sides()) with such a way from a room of `rooms` (the
    surface inputs' map) across them: (x, y) the middle of the two rooms' shared stretch on the side's line."""
    into = {str(z["room"]): {} for z in zones}
    for rid, room in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        for _d, targets, _flags in room.get("exits") or ():
            for target in map(str, targets):
                if target in into:
                    into[target][rid] = room
    out = []
    for z in zones:
        w, s, ww, hh = z["rect"][:4]
        side = z["side"]
        for rid, room in into[str(z["room"])].items():
            if str(rid) == str(z["room"]) or not faces_across(z["rect"], side, room["rect"], WATER_GAP):
                continue
            back = exit_rule.BACK[side]
            if back in (room.get("hidden") or ()):
                continue
            if not any(d == back and str(z["room"]) in map(str, targets) and "FALL" not in flags
                       and exit_rule.walk_kind(flags, targets, lambda t: False) == "walk" for d, targets, flags in room.get("exits") or ()):
                continue
            ow, os_, oww, ohh = room["rect"][:4]
            if side in ("north", "south"):
                x, y = (max(w, ow) + min(w + ww, ow + oww)) / 2.0, s if side == "south" else s + hh
            else:
                x, y = w if side == "west" else w + ww, (max(s, os_) + min(s + hh, os_ + ohh)) / 2.0
            out.append([str(z["room"]), side, round(float(x), 3), round(float(y), 3)])
    return out


def share(I, J, ways, box):
    """float32 at the fine points (I, J): the share of a bank's rise the ways `ways` (open_ways()) leave: 0 on a way's own width, 1 from
    CLOSED_TAPER beside it, and everywhere no bank of that side reaches."""
    from bake.water import water_bake as W
    from bake.water.bank_backs import AWAY
    I, J = np.asarray(I, np.float64), np.asarray(J, np.float64)
    out = np.ones(I.shape, np.float32)
    for _rid, side, x, y in ways or ():
        pi, pj = (x - box["west"] + 0.5) * W.FINE - 0.5, (box["north"] + 0.5 - y) * W.FINE - 0.5
        dj, di = AWAY[side]
        away = ((J - pj) * dj + (I - pi) * di) * W.UNIT
        beside = np.abs((I - pi) if dj else (J - pj)) * W.UNIT
        here = np.clip((beside - walk_opening.CLEAR_WAY / 2.0) / W.CLOSED_TAPER, 0.0, 1.0)
        out = np.where((away >= -8.0) & (away <= W.CLOSED_FLAT + W.CLOSED_FALL), np.minimum(out, here), out).astype(np.float32)
    return out
