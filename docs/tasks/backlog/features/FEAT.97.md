---
id: "FEAT.97"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.97"
owner: "unassigned"
superseded_by: "FIX.1241"
closed: "2026-12-21"
---

# FEAT.97 — Review every archway: an exit's doorway in a wall, a place's door, or a special archway of its own
## Goal and scope

The user, 2026-10-23: "review all archways. They are mostly just standing there for nothing. They must be either
installed as an exit, and then this means there should be some wall, usually. Or as entrance. Even if it's just
standing around, it is usually a special kind of an archway. Trees, some garden types etc."

Every archway the words put in a room (data/props/rules.json `archway-desc`, `archway-seen`, `archway-skulls`; kind
`archway`, RoomProps.DOORWAY_KINDS with the portcullis) is one of three, and is drawn as that:

1. **An exit's doorway** ("an archway to the west leads to the hall"): the way through on that side (FIX.68 already
   puts it there). Then the side has a wall, a hedge, a palisade or a rock face for it to stand in, from the room's
   words and its neighbours; an arch with no wall on either hand is the defect.
2. **A place's door**: the way leads into an instance drawn by its own model (a tower, a keep, a hold); the model's
   door is the archway and no separate arch stands (done 2026-10-23 for Portals of look "model":
   MapOverlay.place_draws_doorway(), branch fix/model-normal-maps; End of the Worn Trail, 87). Check the model has
   a door on its front, or choose one that has.
3. **An archway of its own**, no way through: a special kind the words name, drawn as that kind: trees grown into an
   arch, a garden's trellis or rose arch, a ruined arch standing in a field, a natural rock arch, a memorial gate,
   the skull arch. Each a piece of its own, chosen from the words (no plain dressed arch as the default).

## Acceptance

- A census of every room with an archway prop (room, words, which of the three, what is drawn now), reviewed with the
  user before changes, as the entrance census was (tools/entrance_census.py).
- No archway stands loose in a room unless its words make it one of kind 3.
- Kind 1 has its side's wall, or the arch is taken out with the reason written.
- Kind 3 pieces listed for making (Meshy list, data/things) where no model fits.

## Validation

The census before and after; off-screen captures in place of a sample of each kind; `tools/quick_gate.sh props_smoke`.
NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Words → prop: data/props/rules.json `archway-desc` (description) and `archway-seen` (contents), any "archway" or
  a "stone/ruined/great/natural/carved arch"; FIX.68 (RoomProps.derive()) stands one that "leads" somewhere on that
  exit's side, else where the clause names a side, else loose in the room.
- The tally RoomProps.derive() keeps ("doorway: on its side", "the exit's door draws it", "which way unclear") is the
  start of the census.

- 2026-10-28, the exits study (`mume3d-knowledge/proposals/exits-openings-2026-10-28/`) and the fixtures study:
  kind 3 (special archways) is FEAT.143 (the user, D6: a spec choosing the looks, generated placeholders first, Meshy
  after ~11-06); loose archways (D2): "i guess plain arch, i hope of special kind, given description - natural, grown
  or built etc"; way props on sides and the elven kit archway (Q3) are FEAT.144 T2 and T8; the umbrella is FEAT.141.

## Handoff / resume

Updated: 2026-10-23
Commit: fix/model-normal-maps
Implemented: kind 2 for places drawn by their own model (place_draws_doorway()).
Validation: the Dwarven Guard Tower's way in, captured in place; quick gate with props_smoke passed on arch.
Next action: write the archway census (rooms, words, kind, drawn) and review it with the user.
Blockers / unverified: none.
Proposed TODO / changelog text: FEAT.97, every archway an exit's doorway in a wall, a place's door, or a special archway.

## Superseded 2026-12-21 by FIX.1241

ADR 0427's hard rule and FIX.1241's census test replace the review of every archway. Audit 2026-12-21, reviewed by Fable.
