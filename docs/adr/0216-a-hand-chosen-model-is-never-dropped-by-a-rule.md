# 0216 — A hand-chosen model is never dropped by a rule; the seat moves it, only a hand drops it
Status: accepted
Date: 2026-12-02   Decided by: the user (via the coordinator)
Tags: houses, models, bake, verify   Tickets: FIX.797, FIX.785, MAPEDIT.1122

## The user's words
> But why it then did not just MOVE it? Or print a warning?! We should never drop hand crafted models, unless hand-dropped

(of the elven boathouse at 21446 E, REQ-49, gone again after it had been placed: "WTF. We generated a nice elven boathouse and I saw it
placed in game. Now it's gone again.")

## Context
Five hand models were not drawn on main (storage plan houses-sides-1202 unlaid-fronts.md): the boathouse, laid over the water but its
`on_water` dropped by the seat file's writer, and four fronts the seat rule found no place for (`no_ground`: 1151 E, 972 W, 5284 N,
7816 E), which bake/house_faults.py KNOWN_NO_MODEL let through the release.

## Decision
1. A model at a building front (a hand row naming it, a made model placed for the place, the bake's own pick) is never dropped by a rule.
   Where the seat finds no place (outside along its side, inside against the wall, over the water), it MOVES the model to its doorway
   at the least share of its own size (SHRINK), its front on the line, no land laid; over water it rests on the surface. The row says
   `moved` with the reason; the land stage's census names every moved model.
2. Only a hand edit drops one: the hand front's `drop`, holding the user's words. The row says `dropped`; the game stands nothing there.
3. There is no list of fronts known to stand no model: the release fails on any front the game draws nothing at, a hand's drop excepted.
4. Every key of a front row the game reads reaches it (bake/building_fronts.py written(), facts row building.front_row).

## Why
The user's words above: a model the user had made and seen placed vanished with no word.

## Consequences
- house_faults.KNOWN_NO_MODEL is deleted; data/count_bands.json `house_no_model` fails on any.
- A moved model may stand where its land was not levelled or by another's land: it is drawn and named, never silent; a better place is
  a map edit or a seat rule change, judged on the pictures.
- Refines ADR 0163 (its last resort `no_ground` becomes `moved`).

## Sources
The coordinator's notes, 2026-12-02; MAPEDIT.1122; FIX.785; bake/building_fronts.py lay(), lay_all(); bake/house_faults.py.
