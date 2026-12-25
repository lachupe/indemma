---
id: "FIX.481"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

Named checks: tests/test_dock_water.py asserts that every pier or dock deck stands above its water; a new test: test_pier_pillars_from_words.py (to be written by the fix: pillar count equals the count the words name).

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

## Capture

Capture rooms: 709, 99150
Look from the south at the deck of 709 over the water and from the east at the pillars of 99150.
## Scope narrowed (2026-12-17)

Old-bugs batch 7 and its review. The deck part is done; the ticket stays open for the pillar rule's remainder only.

Done (the class of decks under water), with evidence:
- On main since the 2026-12-01 history start: bake/shared/land_codecs.py `DECK_OVER_WATER = DECK_THICKNESS + 0.15` (one constant for
  bake and game, src/shared/map/land_codecs.gd), the bake's decks in water.json `decks` (bake/water/water_bake.py,
  dock_water.pier_decks() for piers that are rooms of water), the waterfront deck prop hung at its deck level
  (src/runtime/rooms/map_props.gd deck_level()). One owner since FIX.807 (done, facts.json row room.deck; tests/test_deck_owner.py),
  rule test tests/waterfront_smoke.gd check_water_decks().
- 709 On a Dock, measured in data/world/water.json of the bake on 2026-12-17: deck 21.31 over the docks' water level 20.81, 0.5 above
  (the review). MAPEDIT.570 (709's own look) stays with its map edit.
- The pillar count from the words: MapProps.arrange() takes the reading's stated `n` (`told_count`, map_props.gd) for an arranged
  kind before PropAmounts.arranged_count(); confirmed on main by the review.

Open (this ticket's remainder, a rule; no other ticket owns it: MAPEDIT.542's worker of 2026-12-01 handed it back here, "drawing
ruined piers' pillars from the words is FIX.481's rule, not a hand edit"):
- the shape word: "rectangular" (99150 Receding Pier, "five rectangular stone pier pillars") does not pick the square pillar pieces
  (mossy_pillar_square_*); the shape words of a stated prop are dropped for arranged kinds;
- the layout: no rule sets a pier's pillars in a line (99150's S-shaped landing) out over the water.
The arched elven bridge over the strip 99151 is a look for MAPEDIT.542, not this rule.

Next action: a prop rule that reads a stated prop's shape word into its piece and lays a pier's pillars along its line over the
water (rule test with synthetic readings), then 99150 as its check.

## Map-edit package 2026-12-21

MAPEDIT.542 (99150 Receding Pier) and MAPEDIT.543 (99152 Flooded Pier), both 2026-11-09: "this is actually a pier". Please add 99152 to the acceptance. Its words name "A few stone posts", so posts should stand out of the water there.

Capture lines: `receding-pier:99150:orbit:90:0.5:40`, `pier-posts:99152:orbit:90:0.5:40`

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commits a03f833114 and fcbe8dc47e, pillars in their stated number, beside the ways. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
