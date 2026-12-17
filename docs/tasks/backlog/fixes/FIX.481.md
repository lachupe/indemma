---
id: "FIX.481"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.481 — Piers and docks under water or missing pillars: 709 On a Dock, 99150 Receding Pier (5 rectangular pillars on an S line); class: decks above their water, pillar count from the words

## Goal and scope

Piers and docks as a class. Evidence:
- 709 On a Dock: the pier is under water (mapedit request ae22c139, MAPEDIT.570: "the pier is still under water"; earlier MAPEDIT.542 "this is actually a pier").
- 99150 Receding Pier. Words: five rectangular stone pillars out of the water, a sixth gone, imagined planks in an S-shaped landing out over the river. Drawn: 3 round column stubs. The user says the west and east pillars are missing, so 5 must stand, rectangular, along an S line. The room next to it shows a flat grey paved strip; the user would like it as a slightly arched elven bridge with water below.

Rule: a deck stands above its water (never under it); the pillar count and shape come from the words.

## Acceptance

- 709 deck above the water surface; 99150 shows 5 rectangular pillars on an S line (west and east included) and the neighbouring strip as a slightly arched elven bridge with water below.
- Check over all pier/dock rooms: deck top above the water level at that room; count of submerged decks before -> 0; pillar count equals the count named in the words where a number is given.

## Validation

A rule test (decks above water, pillar count from words), `tools/quick_gate.sh`.

## Decisions and evidence

Related: MAPEDIT.570 (709 request, ae22c139), MAPEDIT.541/542 (99150 neighbourhood, 13289), TW12 (709 cabin) in FEAT.271. Source: HANDOVER-2026-11-13 queue additions 16:46. Goes first, before the 12815 floor (FIX.480).

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Branch: fix/481-piers (arch worker); not landed. Needs the water/planes bake at landing (bake/water_bake.py, dock_water.py, surface_bake.py, land_codecs.py).
Implemented (part 1, the decks under water, as a class):
- Cause 1: the game stood a dock at the land at its room's middle (GroundHeight.baked_floor()), which the planes stage lets down under the planks to the bed and shore: 709 at 22.80, its water 23.11. The bake's deck (water.json `decks`, 23.42) was never read. Now WorldSurface loads water.json `decks` and baked_floor() returns the deck; MapLayout.deck_water() answers for those rooms too.
- Cause 2: the waterfront deck prop was seated on the land under its slot (MapProps.place() SLOPE on under_ground) and its water guard never fired (room._catalogue is null while props are placed, so deck_water() was NAN). Now the deck HANGs at its room's floor raised to LandCodecs.DECK_OVER_WATER over the drawn water (MapProps.deck_level(), computed in build()); seat() leaves HANG props alone. The dead deck_water() is deleted.
- Cause 3: DOCK_OVER 0.3 was under the planks' 0.35: every dock's slab dipped into its water. Now land_codecs.DECK_OVER_WATER = DECK_THICKNESS + 0.15 = 0.5, one constant for bake and game (generated into LandCodecs).
- Piers that are rooms of water (17143, 105885, 118302) get a deck too: dock_water.pier_decks() puts them in water.json `decks`, DOCK_OVER over the highest water drawn in their rect (105885's own reach 4.78, the Anduin drawn over it 6.02); their plates keep the water's level.
Count (tools/deck_water_probe.gd on main's world, the 9 world-frame waterfront decks with water under them; the 19 others are in instance frames): planks in the water 9 -> 0 (every deck top now 0.50 over its water; 709 23.61 over 23.11). After the landing bake the world docks' floors themselves move to level + 0.5.
Validation: tests/waterfront_smoke.gd new rule (every decked room stands at its deck, its drawn planks DECK_THICKNESS clear of its water) passes; its 3 sea-edge checks (1367/1368/108298 west) fail on main too (shared red). tests/test_water_verdict.py rule for DOCK_OVER; quick_gate.
Not done (part 2, 99150 Receding Pier and its neighbour): the reading already says {"kind": "column", "n": 5, "what": "five rectangular stone pier pillars", "where": "in the water"}. Drawn 3 round stubs because PropAmounts.arranged_count() ignores a stated `n` (column is `arranged`, place quadrant, max 4), "rectangular" does not pick the square pillar pieces (mossy_pillar_square_*), and no layout sets pillars in a line (S) over the water. Class: a prop's stated count and shape words are dropped for arranged kinds. The arched elven bridge over water for the flat grey strip beside it (99151) is a look/mapedit. Suggest a new ticket for part 2.
Next action: land in a batch (bake); then part 2 as its own ticket.

## Closed (2026-12-17)

Old-bugs batch 7. Verdict: fixed at the cause for the class; the per-room looks stay with their map edits.
- Decks above their water (part 1, the class): on main since the 2026-12-01 history start. bake/shared/land_codecs.py
  `DECK_OVER_WATER = DECK_THICKNESS + 0.15` (one constant for bake and game, src/shared/map/land_codecs.gd), the bake's decks in
  water.json `decks` (bake/water/water_bake.py, dock_water.pier_decks() for piers that are rooms of water), the waterfront deck
  prop hung at its deck level (src/runtime/rooms/map_props.gd deck_level()). The fact has one owner since FIX.807 (done,
  facts.json row room.deck; tests/test_deck_owner.py) and a rule test (tests/waterfront_smoke.gd check_water_decks()).
- Pillar count from the words (part 2's count): MapProps.arrange() takes the reading's stated `n` (`told_count`) for an
  arranged kind before PropAmounts.arranged_count(); the handoff's "arranged_count() ignores a stated n" no longer holds.
- 99150 Receding Pier's rectangular pillars on an S line and the arched elven bridge over 99151, and 709's own deck: room
  looks, owned by the open map edits MAPEDIT.542 (99150 neighbourhood) and MAPEDIT.570 (709); FEAT.277 S6 ranks the
  Missing-line nouns (pier pillars) for the next prop rules.
