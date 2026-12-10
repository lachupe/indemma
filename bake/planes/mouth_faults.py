"""The mouths' own check (FEAT.224), one rule for the stage that lays them and for the release verify: bake/planes/mouth_land.py laid_check()
writes its answer on the land as just laid into mouth_seats.json (`faults_laid`), and the verify holds the final land to the same answer
(bake/tools/verify.py verify_mouth_land())."""
from __future__ import annotations

import numpy as np

from bake.shared.grid import east_cells, north_cells


def mouth_faults(mouths, plates, fine, box, seats=None, excepted=None, excused=None, crawl=None, frames=None):
    """FEAT.224's rule over the raising and bank mouths [{key, room, side, value}] on the land `fine` (bake/planes/mouth_land.py): the mouth has a
    seat (`seats`: "room:side" -> [out, along], mouth_seats.json), the front of the pocket the game's inset fills (E13), and the pocket holds
    there (mouth_land.pocket_fault(): the threshold clear over the opening's width, the pocket's floor at the door's floor, its walls
    BAND_HEIGHT over it). The floor is the door's (the plate's `f`, E15). No exemption but the hand's (`excepted`, MOUTHS_HAND) and the
    bake's own census of the mouths it laid nothing for (`excused`, mouth_seats.json `unlaid`: counted by verify_mouth_land(), not faults). `crawl`: the
    way keys of the crawl size (mouth_land.crawl_ways() of sites.json): a raising mouth's walls CRAWL_TOP. `frames`: mouth_seats.json's:
    the land before a framed mouth level over its frame's width. Returns (checked, [(key, why)]). Pure."""
    from bake.planes import mouth_frames as mf
    from bake.planes import mouth_land as ml
    from bake.shared import vocab
    names = vocab.names(4)
    faults, checked = [], 0
    roof = ml.deck_roof(plates, box, fine.shape)        # a bridge's deck roofs a mouth under it (116953 W): a wall meeting it stands to it
    for m in mouths:
        plate = plates.get(m["room"])
        if plate is None or "c" not in plate or "f" not in plate:
            continue                      # not a room on the land: nothing a mouth could rise from
        letter = m["side"]
        named = "%s:%s" % (m["room"], names[letter])
        if named in (excepted or {}) or named in (excused or ()):
            continue
        j0, j1, i0, i1 = ml.window_of(plate, letter, box, ml.BANK_IN / ml.CELL)
        j0, i0 = max(j0, 0), max(i0, 0)
        j1, i1 = min(j1, fine.shape[0]), min(i1, fine.shape[1])
        if j1 <= j0 or i1 <= i0:
            continue
        checked += 1
        seat = (seats or {}).get(named)
        if not seat:
            faults.append((m["key"], "%s: no seat (no pocket laid at the face's foot)" % m["value"]))
            continue
        jj, ii = np.mgrid[j0:j1, i0:i1]
        out, along, _run = ml.frame(plate, letter, east_cells(box, ii), north_cells(box, jj))
        floor = ml.mouth_floor(m, plate)      # the room's floor at its cell's middle, as the game reads it (a way up out of a river: its sill over it)
        over = fine[j0:j1, i0:i1].astype(np.float64) - floor
        water = m["value"] == ml.BANK or plate.get("water") is not None   # a water room's threshold is the water (E20)
        step = float(seat[2]) if len(seat) > 2 else None
        low = m["value"] != ml.BANK and m["key"] in (crawl or ())
        if ((frames or {}).get(named) or {}).get("open"):      # a bare opening by its own numbers (bake/planes/mouth_sunk.py)
            from bake.planes import mouth_sunk
            why = mouth_sunk.fault(out, along, over, [float(seat[0]), float(seat[1]) if len(seat) > 1 else 0.0])
        else:
            why = ml.pocket_fault(out, along, over, [float(seat[0]), float(seat[1]) if len(seat) > 1 else 0.0], step, water, low,
                                  ml.roofed(fine[j0:j1, i0:i1].astype(np.float64), roof[j0:j1, i0:i1], floor),
                                  ml.own_deck(plate, roof[j0:j1, i0:i1], floor), mf.half_of((frames or {}).get(named)))
        if why is not None:
            faults.append((m["key"], "%s: %s (seat %.1f)" % (m["value"], why, float(seat[0]))))
    return checked, faults
