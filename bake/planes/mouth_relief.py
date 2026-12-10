"""Whether a cave mouth's raise would stand alone on flat land (FIX.548; the user on 118877 E, 2026-11-17: "And its still too massive";
the coordinator: 13045 S's boxy mound alone on a plain), beside bake/planes/mouth_land.py, which asks it in lay() before it raises anything.

One definition (tools/entrance_report.py --census reads it too): the land past the side round the mouth (FLAT_REACH units out and along)
stands under FLAT_LAND over the door's floor (its median and its 75th percentile). There a raising mouth raises no mound: it is `unlaid`
("raised alone on flat land") and the game draws the small closed rock at its side (CaveMouth.look_of() KNOB, build_knob()); a raise is
kept only where it extends relief already there (a slope, a bank or a hill at or behind the side: relief_behind(), the band the mouth
faces, which the round's median missed where a cliff face or a hill stood narrow in it: 7972 N, 8743 W, FIX.548's re-check). The one
exception (MAPEDIT.574, the user on 12836 S: "The cave 1s states this is a Hillside cave. There got to be a hill, at least small one
in the northern room."): a way the reading sets into a hillside or a knoll, or whose own words say hill (hillside()), is laid into a small
rounded natural hill (a hump, its own E21 range rim_most("hump")) even on flat land. Pure."""
from __future__ import annotations

import numpy as np

from bake.shared import lexicon

FLAT_LAND = (1.5, 3.0)                              # units: the land round stands under these over the floor (median, 75th percentile) ...
FLAT_REACH = 20.0                                   # ... over this many units past the side and either side of its middle
BEHIND_HALF = 6.0                                   # units either side of the side's middle: the band the mouth faces (its terrace,
                                                    # mouth_land MOUTH_HALF, and the pocket's rim, POCKET_RIM) ...
BEHIND_REACH = 16.0                                 # ... out to the cell beyond (the neighbouring room's: the user's ladder, a hill, a
                                                    # mountain or a cliff THERE sets the way into it), in slices this many units deep ...
BEHIND_SLICE = 4.0
FACE_NEAR = 6.0                                     # ... and a face step within this many units of the side ...
FACE_STEP = 4.5                                     # ... this high over the floor (the smallest frame's top, way_cave_mouth_wide's 4.67,
FACE_COLUMNS = 2                                    # with the half floats' room) over this many points along (2 units apart: the pocket)
ALONE = "raised alone on flat land"                 # (mouth_land.UNLAID["flat"])
ALONE_RAISE = 2.5                                   # units over the door's floor a raise stands at its highest to read as a mound (tools/
                                                    # entrance_report.py census()); a crawl opening's low lip under it is no mound
RAISED_STEP = 0.05                                  # units a point must rise to count as raised (raised_mask())
HILLS_ON_FLAT = False                               # lay a hillside way on flat land as a knoll (hillside()); off: the knoll
                                                    # (mouth_land.knoll_lift(), FEAT.305 option 2) failed the pictures of 2026-12-02 (big
                                                    # trapezoid blocks, straight flanks, a planar face): such a way is the small closed rock
HILL_SET = ("hillside", "knoll")                    # sites.json entrance `set_into` values that put a way into a hill
HILL_WORDS = lexicon.pattern("hill", "knoll", "slope")   # ... and the way's own words (mouth_looks() `words`): the lexicon's hill, knoll and hillside forms


def flat_round(over, out, along, mine=None, behind=True):
    """Whether the land past the side round a mouth (`over`: the land minus the door's floor on points `out`, `along` in units; outside
    `mine`, its own laid footprint where given) is flat: FLAT_LAND's median and 75th percentile within FLAT_REACH, and (`behind`) no
    relief_behind() in the band the mouth faces. False where no point. `behind` False: the round alone (the census on the laid land, where
    the mouth's own stamp stands behind its side)."""
    round_it = (out > 0.0) & (out <= FLAT_REACH) & (np.abs(along) <= FLAT_REACH)
    if mine is not None:
        round_it &= ~mine
    if not round_it.any():
        return False
    if not (float(np.median(over[round_it])) < FLAT_LAND[0] and float(np.percentile(over[round_it], 75)) < FLAT_LAND[1]):
        return False
    return not (behind and relief_behind(over, out, along, mine))


def relief_behind(over, out, along, mine=None):
    """Whether real relief stands at or behind the side in the band the mouth faces (BEHIND_HALF either side of the side's middle, out
    to BEHIND_REACH, outside `mine`), however flat the round: a slice BEHIND_SLICE deep whose 75th percentile stands FLAT_LAND[1] over
    the floor (a bank, a hill rising in the cell beyond), or a face step FACE_STEP high within FACE_NEAR of the side over FACE_COLUMNS
    points along (a cliff face narrow in depth or along, the round's median diluted by the flat land round it). Relief only to the sides,
    past the band, is no setting (the seat never slides there): the round's measure alone weighs it."""
    band = (out > 0.0) & (np.abs(along) <= BEHIND_HALF)
    if mine is not None:
        band &= ~mine
    for start in np.arange(0.0, BEHIND_REACH, BEHIND_SLICE):
        piece = band & (out > start) & (out <= start + BEHIND_SLICE)
        if piece.any() and float(np.percentile(over[piece], 75)) >= FLAT_LAND[1]:
            return True
    face = band & (out <= FACE_NEAR) & (over >= FACE_STEP)
    return len(np.unique(np.round(along[face], 1))) >= FACE_COLUMNS


def raised_mask(new, before):
    """The points a mouth's lay raised (`new` over `before`, the window as laid and as it stood) by more than RAISED_STEP: its whole raise,
    past the footprint it records (the body and crag round the pocket; mouth_seats.json `raised`)."""
    return np.asarray(new, np.float64) > np.asarray(before, np.float64) + RAISED_STEP


def rise_of(new, before, floor):
    """The highest a mouth's lay raised the land over the door's floor `floor` (0.0 where it raised nothing): ALONE_RAISE's measure."""
    up = raised_mask(new, before)
    return float(np.asarray(new, np.float64)[up].max() - float(floor)) if up.any() else 0.0


def alone_on_flat(m, plate, over, out, along, rise=None):
    """Whether the raising mouth `m` (mouth_land.mouths_of()'s row) would raise its land alone on flat land: no hand's site, no water room's
    mouth (its face comes down to the water), and flat_round() before anything is raised. A crawl opening is spared only while its raise
    (`rise`: rise_of(), units over the floor; None: unknown, spared) stays under ALONE_RAISE: its lip is no mound, but a crawl's body raised
    7.2 alone on a plain (11011 S, 13137 N; FIX.548, 2026-11-28) is one."""
    if m.get("hand") or plate.get("water") is not None:
        return False
    if m.get("crawl") and (rise is None or rise < ALONE_RAISE):
        return False
    return flat_round(over, out, along)


def alone_at(m, plate, land, win, box, rise=None):
    """alone_on_flat() of the mouth `m` on the window `win` of the land (`land`: that window of the fine grid), as lay_all() asks it."""
    from bake.planes import mouth_land as ml
    from bake.shared.grid import east_cells, north_cells
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    out, along, _run = ml.frame(plate, m["side"], east_cells(box, ii), north_cells(box, jj))
    return alone_on_flat(m, plate, np.asarray(land, np.float64) - ml.door_floor(plate), out, along, rise)


def low_for_bare(over, out, along, mine=None):
    """Whether the land at a mouth is too low to hold a bare opening (FIX.548, 118877 E: the square liner proud on flat ground; Fable,
    2026-12-02): no relief_behind() in the band the mouth faces, outside `mine` (a laid mouth's own footprint and raise: the census). Its
    measure is FLAT_LAND's 75th percentile (3.0), over the bare opening's top (bake/planes/mouth_sunk.py TOP, 2.7): where the land behind never
    reaches it, the opening's mound stands on its own, a frame set into nothing. A hillside way there takes the knoll (lay_all()); the
    census counts the others (tools/entrance_report.py). Pure."""
    return not relief_behind(over, out, along, mine)


def low_at(m, plate, land, win, box):
    """low_for_bare() of the mouth `m` on the window `win` of the land (`land`: that window of the fine grid, before it is laid)."""
    from bake.planes import mouth_land as ml
    from bake.shared.grid import east_cells, north_cells
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    out, along, _run = ml.frame(plate, m["side"], east_cells(box, ii), north_cells(box, jj))
    return low_for_bare(np.asarray(land, np.float64) - ml.door_floor(plate), out, along)


def hill_first(m, plate, land, win, box):
    """Whether lay_all() decides the mouth `m` before any bare opening or stamp is tried (FIX.548, 118877 E; Fable, 2026-12-02): a raising
    way the reading sets into a hill (hillside()) on land too low for a bare opening (low_at()); never shut, a hand's site, a water room's
    or a crawl opening (no bare opening is tried for those: lay_all() asks alone_on_flat() after the lay). Such a way is laid into the
    knoll with HILLS_ON_FLAT, else it is `unlaid` ALONE, the small closed rock: never a bare liner standing proud on low land."""
    from bake.planes import mouth_land as ml
    if m.get("shut") or m.get("hand") or m.get("crawl") or plate.get("water") is not None:
        return False
    return bool(m.get("value") in ml.RAISING and hillside(m) and low_at(m, plate, land, win, box))


def hillside(m):
    """Whether the reading puts the way of mouth `m` into a hill (its look, mouth_frames.mouth_looks(): `set_into` HILL_SET, or, where
    the reading set it into nothing, its own words HILL_WORDS; 118841 E, a way into a cottage "close by the base of a boulder-covered
    hill", is no hillside cave)."""
    look = m.get("look") or {}
    set_into = look.get("set_into") or ""
    return set_into in HILL_SET or (not set_into and bool(HILL_WORDS.search(str(look.get("words", "")).lower().replace("_", " "))))


def as_laid(mouths, doc):
    """The mouths (mouths_of()) as mouth_seats.json `doc` laid them: a way laid into a small hill (`hill`) as the hump it is, for the
    checks (bake/planes/mouth_faults.py, mouth_rims(): its pocket earth, its E21 range rim_most("hump"))."""
    from bake.shared import vocab
    names, hill = vocab.names(4), set(doc.get("hill") or ())
    return [dict(m, value="hump") if "%s:%s" % (m["room"], names[m["side"]]) in hill else m for m in mouths]


def unlaid_row(row):
    """lay_all()'s row for a mouth that would raise alone on flat land: its names and `unlaid` ALONE, nothing laid."""
    return dict({k: row[k] for k in ("key", "room", "side", "value", "band", "crawl") if k in row}, unlaid=ALONE)


def first_frame(m, band=False, rows=None):
    """The frame a raise is capped for, chosen before the land is laid (FIX.548, the coordinator 2026-11-17: "no stamp or raise stands
    higher than the laid frame's top plus its crag"): mouth_frames.pick() of the mouth's kind and style at its nominal face (a band lip's,
    the stamp's), a model or the bare opening (model None; None for a crawl opening, a bank or none): {model, top (its top over the sill), half
    (half_of()), box (a model's: bake/planes/mouth_setin.py frame_box(), the seat choice's set-in read)}; frames_of() takes it where it fits the land laid (pick()'s `first`)."""
    from bake.planes import mouth_frames as mf
    from bake.planes import mouth_land as ml
    value = m.get("value", "")
    if m.get("hill"):
        return hill_frame(m, rows)
    if m.get("crawl") or value not in ml.HEIGHTS:
        return None
    rows = mf.table() if rows is None else rows
    face = min(mf.frame_face({"value": value, "band": band}), ml.top_of(False)[0])      # the pocket's walls: the face it is measured in
    got = mf.pick(rows, value, m.get("room", ""), face, False, mf.style(m.get("look")))
    if got and "bare" in got:          # no model under that face: the bare opening, its top BARE_UNDER under the land
        return {"model": None, "top": round(float(got["bare"][1]) + mf.BARE_UNDER - mf.UNDER_LAND, 2), "half": mf.half_of(got, rows)}
    row = next((r for r in rows if r["id"] == (got or {}).get("model")), None)
    if row is None:
        return None
    from bake.planes.mouth_setin import frame_box
    o, b, s = row["opening"], row["bounds"], got["scale"]
    return {"model": got["model"], "top": round(s[1] * (float(b["y"][1]) - float(o["sill"])), 2), "half": mf.half_of(got, rows),
            "box": frame_box(row, s)}


def capped_for(fitted, value, band):
    """(height scale, cap) of a mouth's stamp for the frame chosen first (`fitted`: first_frame(); None: (1.0, None), as before): the stamp
    stands the frame's top and UNDER_LAND high (the frame stands under the land round it), never higher than its own height, its crag
    over that, and nothing it raises over the frame's top and its crag (`cap`, units over the floor; the user on 118877 E: "still too
    massive"). A band lip keeps its height (no lip raise: E21 unchanged), capped the same."""
    from bake.planes import mouth_frames as mf
    from bake.planes import mouth_land as ml
    if not fitted or fitted.get("hill"):
        return 1.0, None
    crag = ml.BAND_CRAG if band else ml.CRAG[value]
    scale = 1.0 if band else min(1.0, (float(fitted["top"]) + mf.UNDER_LAND) / ml.HEIGHTS[value])
    return scale, float(fitted["top"]) + mf.UNDER_LAND + crag


def hill_frame(m, rows=None):
    """The frame of a way laid into a small hill (lay_all()'s `hill`; MAPEDIT.574, the user on 118877 E: "still too massive"): the
    smallest of the knoll's models (a crawl opening's where the way is one; never the wide mouth) that fits under the knoll's face, as
    first_frame()'s row, which frames_of() takes where it fits. The knoll itself is not capped to it (capped_for(): a capped knoll's top
    clips to its pocket's walls, a level top: a box, not a hill)."""
    from bake.planes import mouth_frames as mf
    from bake.planes import mouth_land as ml
    rows = mf.table() if rows is None else rows
    crawl = bool(m.get("crawl"))
    kind = mf.CRAWL_KIND if crawl else "hump"
    best = None
    for row in rows:
        if kind not in row.get("kinds", ()):
            continue
        scale = mf.fit(row, ml.HEIGHTS["hump"], crawl, -mf.UNDER_LAND)
        if scale is None:
            continue
        got = {"model": row["id"], "scale": scale}
        top = scale[1] * (float(row["bounds"]["y"][1]) - float(row["opening"]["sill"]))
        key = (round(top, 2), mf.half_of(got, rows))
        if best is None or key < best[0]:
            best = (key, {"model": row["id"], "top": round(top, 2), "half": key[1], "hill": True})
    return best[1] if best else None
