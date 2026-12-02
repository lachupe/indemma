"""The seats a cave mouth's pocket tries and how one is chosen (beside bake/mouth_land.py, which re-exports these; lay() runs them).

The order (seats_to_try(): along the side nearest first, from the face's foot back toward the room; a water room's up its water, then
bake/mouth_water.bank_seats()), a hand's site last (hand_seats()), and the graded choice (the user, 2026-11-16: "Keep the rules, add the
graded choice for E21"; grade()): among the seats that keep E12 and E21 and whose pocket holds, the first whose rim steps lie well inside
rim_most() (rim_margin() RIM_EASE or more) and whose frame model, a rock's (not a knoll's), stands set into the land laid there
(bake/mouth_setin.py: its back and both sides in the land, 2026-11-18) is laid; else the first well inside (a mouth whose first seat
is well inside and set in keeps it, one no seat sets in the seat it had); else the one most inside the range (near its top, the first
of equals); none: a hand's shallower seats; none: unlaid (the game's small rock or waterline rock). Pure."""
from __future__ import annotations

HAND_DEEPEST = 0.6 + 1.6 + 0.5                      # units: the deepest a hand's site sets its pocket's back inside the room (the
                                                    # pocket's depth before it ended at the plate, MAPEDIT.887: the hand's depths as given)
RIM_EASE = 0.05                                     # the share of rim_most() a seat's rim steps stay under to be laid at once: a mouth
                                                    # on flat land stands 0.08 to 0.45 inside (its face is near the range by design),
                                                    # so only a seat within a few tenths of a unit of breaking E21 waits for a better one


def rim_margin(up, down, up_most, down_most):
    """How far inside E21's range a footprint's rim steps (`up`, `down`) lie: the smaller share of rim_most()'s (`up_most`, `down_most`)
    left; 0 at the limit, 1 for no step."""
    return min(1.0 - up / up_most, 1.0 - down / down_most)


SET_IN = (2, 0.0)                                   # grade() of a seat well inside E21's range whose frame stands set in: laid at once


def grade(margin, out, along, over, seat, fitted=None):
    """The rank of a seat that keeps the rules (rim_margin() `margin`), higher is better, the first of equals laid: SET_IN where it is well
    inside E21's range (RIM_EASE) and the frame chosen first (`fitted`: bake/mouth_relief.py first_frame(), its `box`; lay_once() gives a
    rock's only, a knoll's rounded flanks fall away beside any frame) stands set into
    the land laid there (`over`: the land minus the door's floor, on points `out`, `along`; bake/mouth_setin.py measure(), open_of()) or
    has no box to read (a bare opening, none: as before); (1, 0.0) well inside but not set in (a side over open land, water, another
    room's low ground, or the back over a dip: 12977 W, 98938 S, 112998 S, 2026-11-18); (0, margin) near E21's limit."""
    if margin < RIM_EASE:
        return (0, float(margin))
    box = (fitted or {}).get("box")
    if not box:
        return SET_IN
    from bake import mouth_setin
    got = mouth_setin.measure(out, along, over, seat, box)
    return SET_IN if got is None or not mouth_setin.open_of(got, box[2]) else (1, 0.0)


def seats_to_try(foot, run, water=False, hand=None):
    """The seats [out, along] a pocket tries, in order (E20): along the side nearest first (|along| <= run/2 - POCKET_HALF - POCKET_RIM), and on
    each from the face's foot back toward the room, at most SLIDE_BACK into the own cell. A `water` room's first goes on from the foot up
    the water, to WATER_REACH past the side (the water is its threshold: its mouth is where the water meets the face, 18518 N, 116953 W).
    `hand`: where along the side a hand stood the way (its portal's hand_front `along`, FIX.555): "nearest" is to it, kept in the side
    (the hand's own place first, then the side's steps nearest it), where the game stands the model; else to the side's middle."""
    from bake.mouth_land import ALONG_STEP, POCKET_HALF, POCKET_RIM, SLIDE_BACK, SLIDE_STEP, WATER_REACH
    most = max(run / 2.0 - POCKET_HALF - POCKET_RIM, 0.0)
    alongs = [0.0]
    k = 1
    while k * ALONG_STEP <= most + 1e-6:
        alongs += [k * ALONG_STEP, -k * ALONG_STEP]
        k += 1
    if hand is not None:
        said = round(min(max(float(hand), -most), most), 3)
        alongs = [said] + sorted((a for a in alongs if abs(a - said) > 1e-6), key=lambda a: abs(a - said))
    outs = [float(foot)]
    while water and outs[-1] + SLIDE_STEP <= WATER_REACH + 1e-6:
        outs.append(round(outs[-1] + SLIDE_STEP, 3))
    outs.append(float(foot))
    while outs[-1] - SLIDE_STEP > -SLIDE_BACK + 1e-6:
        outs.append(round(outs[-1] - SLIDE_STEP, 3))
    if outs[-1] > -SLIDE_BACK + 1e-6:
        outs.append(-SLIDE_BACK)
    outs = list(dict.fromkeys(outs))
    return [[o, a] for a in alongs for o in outs]


def hand_seats(hand):
    """A hand's site set into its room (MAPEDIT.606): the seats inside the room it tries last, the pocket's back on the side line at the
    hand's depth (at most HAND_DEEPEST) first, then shallower by SLIDE_STEP to the side line, each at the hand's `along` first, then slid
    along within its `width` (ALONG_STEP, nearest first)."""
    from bake.mouth_land import ALONG_STEP, POCKET_WIDTH, SLIDE_STEP
    deep, at = min(float(hand.get("depth", HAND_DEEPEST)), HAND_DEEPEST), float(hand.get("along", 0.0))
    room = max((float(hand.get("width", POCKET_WIDTH)) - POCKET_WIDTH) / 2.0, 0.0)
    alongs = [at] + [at + sign * k * ALONG_STEP for k in range(1, int(room / ALONG_STEP + 1e-6) + 1) for sign in (1, -1)]
    return [[round(-deep + k * SLIDE_STEP, 3), round(a, 3)] for k in range(int(deep / SLIDE_STEP + 1e-6) + 1) for a in alongs]
