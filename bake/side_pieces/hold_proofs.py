from bake.shared import vocab
from bake.side_pieces import side_houses
from bake.side_pieces.closer_band import COVER_MOST
from bake.side_pieces.gap_rule import GAP_MOST, merge

HOLDERS = ("model", "twin")
SPAN_HOLDERS = ("icon", "gem", "mouth")
TAKEN_OFF = ("building", "storey", "portal")
TOWN_OPEN = side_houses.OPEN
SPANS, MODEL, TWIN, COVERED, WAY, OPEN_BY, OPEN_GROUND, DRAWER, HAND = "spans", "model", "twin", "covered", "way", "open_by", "open_ground", "drawer", "hand"
HOLD_PROOFS = {"icon": SPANS, "gem": SPANS, "mouth": SPANS, "model": MODEL, "twin": TWIN, "stretch": COVERED,
               "open": WAY, "open_way": WAY, "knob": WAY, "aloft": WAY, "ring": WAY, "over_wall": WAY, "small_room": WAY,
               "unstated": OPEN_BY, "sea_cliff": OPEN_BY, "fall_air": OPEN_BY, "drop": OPEN_BY, "gate_tower": OPEN_BY, "course_wall": OPEN_BY,
               TOWN_OPEN: OPEN_GROUND,
               "bridge": SPANS, "miniature": DRAWER, "house": HAND}
HOLD_TICKETS = {}
OPEN_HELD = "open"
ROOM_DRAWN = ("sea_cliff",)


def is_way(e, face=None):
    """Whether edge `e` is a way at face `face` ("a", "b"; None either): an exit on that face, or an opening or drawn way (WAY's proof)."""
    if e is None:
        return False
    if face is not None:
        return bool(e.get("exit_" + face)) or bool(e.get("exit_across")) and e.get("kind") in ("opening", "drawn")
    return bool(e.get("exit_a") or e.get("exit_b") or e.get("exit_across")) or e.get("kind") in ("opening", "drawn")


def open_by(e):
    """The stated reason edge `e` leaves a face open (a closure's `open_by`: waterfront, sea, bridge, bank, hand, palisade...), or ""."""
    return next((str((e.get(c) or {}).get("open_by")) for c in ("closure_a", "closure_b") if (e or {}).get(c) and (e.get(c) or {}).get("open_by")), "")


def header_proof(reason, e):
    """Whether held reason `reason` of edge `e` is proven by the facts the header has (WAY, OPEN_BY); None for a proof made elsewhere
    (SPANS, MODEL, TWIN, COVERED, OPEN_GROUND by the stage, DRAWER by the census after the bake, HAND by the hand line that states it:
    side_hand.check_housed() refuses a way's side); False for a reason HOLD_PROOFS does not name."""
    kind = HOLD_PROOFS.get(reason)
    if kind is None:
        return False
    if kind == WAY:
        return is_way(e)
    if kind == OPEN_BY:
        return bool(open_by(e))
    return None
BUILT_TERRAIN = vocab.terrain("walled")


def open_air(terrain, sky=None):
    """Whether a room of `terrain` (and frame row `sky`, where known; else built terrain is roofed) is under the open sky in natural terrain: its
    side with no exit is the land's (the frame's land, the open world; the user's rule: no kit walls on the open world grid)."""
    return (sky if sky is not None else "roofed" if terrain in BUILT_TERRAIN else "open") == "open" and terrain not in BUILT_TERRAIN


def bare_in_air(e, rid, terrain):
    """Whether edge `e`'s side of room `rid` is the open land's with no wall of its own: the room is natural ground (open_air() of its `terrain`), or
    the edge bake calls the face outdoors (`outdoors_a`/`outdoors_b`, KitFace.outdoors(): a room MMapper calls INDOORS that no building
    walls in) and gives it no kit facts. The one answer the model hold asks (side_small.model_unseen())."""
    face = "a" if rid == e.get("a") else "b"
    return open_air(terrain) or (bool(e.get("outdoors_" + face)) and not e.get("kit_" + face))


def model_shown(kind, beside=False):
    """Whether a model is shown to a body in a room of side_small.model_rooms() kind `kind`: a model that is the room's inside ("inside", ADR
    0093: Durin's Tower) stays; one that is the room's outside is taken off with the body inside (TAKEN_OFF); a room under no model (None)
    sees one only standing across its side (`beside`: the street before a house)."""
    return kind == "inside" or kind is None and bool(beside)


def storey_drawn(body, other):
    """Whether a miniature's room on storey `other` is drawn with the body on storey `body` of the same miniature (storeys off the entrance's:
    -1 a cellar, 1 a loft; Storeys.shown_storeys()): with the body on the entrance's storey or over it, from the entrance's up to the body's (a
    building cut open at the body's storey); with it in a cellar, the cellar's storey alone. A storey not known (None) is drawn. The miniature's
    `below` "seen" (the wreck under the Shallow Gulf) is not read: no twin wall stands under a sea."""
    if body is None or other is None:
        return True
    return other == body if body < 0 else 0 <= other <= body


def holder_stands(reason, room, kind=None, twin_laid=False, shown_to=None, share=None, air=False, beside=False, drawn=True, spans=None, length=None):
    """Whether side hold `reason` (the header's `held`) is proven for a body in room `room`:
    - for a room in the open air (`air`, open_air(): a battlement, a yard, a ledge by a kiln) any hold: its side is the land's, no wall of its own;
    - "model": the model is shown to that body (model_shown(`kind`, the room's model_rooms() kind, `beside`));
    - "twin": the twin's pieces are laid (`twin_laid`), shown to that body (`shown_to`: the twin's `inside_only` rooms, None for every body),
      their room is drawn with that body (`drawn`, storey_drawn(): a cellar drawn on its house's rectangle, 6169 under 6168, shows none of the
      house's walls) and, where measured (`share`, on_line()'s cover of the room's own line at its floor), cover COVER_MOST of the side;
    - "icon", "gem" (SPAN_HOLDERS): a model on the land, proven by the `spans` (u0, u1) it stands on along the line of `length` units
      (holds_cover()); open air proves nothing for them (T4, FIX.793);
    - any other reason: header_proof() (WAY, OPEN_BY, DRAWER: HOLD_PROOFS); a reason HOLD_PROOFS does not name is no hold (FIX.799 E4).
    An unproven hold is no closer: the stage lays the side (side_small.under_model(), side_pieces.run()), T0 fails one left unlaid."""
    if reason in SPAN_HOLDERS:
        return spans is not None and length is not None and holds_cover(spans, length)
    if reason == "model":
        return model_shown(kind, beside) or bool(air)
    if reason == "twin":
        return bool(air) or bool(twin_laid) and bool(drawn) and (shown_to is None or room in shown_to) and (share is None or share >= COVER_MOST)
    return reason in HOLD_PROOFS


def holds_cover(spans, length, ways=()):
    """T4 (FIX.793, "a hold names its taker"; Fable's houses review, 2026-12-02): whether the spans (u0, u1) its taker stands on along a held
    line of `length` units, with its `ways` (u0, u1: the corridors that cross it), leave no open stretch longer than GAP_MOST: the line reads
    closed where no way passes. The one check of a hold that names a drawer: a frame's icon and a gem (bake/side_pieces/side_takers.py) now, the mouths'
    and the bridge's deck. Open air proves nothing here: a model on a field covers what it covers. Pure."""
    if length <= 0.0:
        return True
    at = 0.0
    for a, b in merge([(max(a, 0.0), min(b, length)) for a, b in list(spans) + list(ways) if b > 0.0 and a < length]):
        if a - at > GAP_MOST:
            return False
        at = max(at, b)
    return length - at <= GAP_MOST
