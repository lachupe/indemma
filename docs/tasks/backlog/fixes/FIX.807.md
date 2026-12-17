---
id: "FIX.807"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fe40a011620a 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.807 — A deck over water: the bake asks the room's reading, not a name regex
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row room.deck (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S8.

Fact and owner: room.deck (new row in docs/contracts/facts.json; `python3 tools/facts.py who room.deck`)

## Sweep finding S8 (copied from SWEEP2.md)

- Fact (player): a room drawn as a plank deck over its water, at what height its planks and the figure stand, and whether a
  wharf or quay is a deck or a stone edge.
- Candidate owner: tools/found_gd/rooms/map_presentation.gd:798 waterfront_deck() (the overlay's `waterfront` kind in DECK_FRONTS
  :491 = pier, jetty, dock, landing, vessel; not UNDERWATER; not indoor), written by tools/readings_place.py into
  data/overlays/readings_place.json (37) and readings.json (10); shipped to the bake as a found/bake fact.
- Copies (the bake decides the same rooms by name words only):
  - bake/water_verdict.py:493 DOCK_WORDS = docks?|piers?|jett(y|ies)|wharf|wharves|landings? (wharf in, vessel out, no indoor
    test, no reading): used by bake/water_bake.py:689, :778 (docks and their deck top DOCK_OVER), bake/dock_water.py:86-90
    pier_decks() ("the client's MapPresentation.waterfront_deck()" in its docstring), bake/frame_land.py:76, :252, :374, :617
    (frame lands' decks).
  - the deck's lift over water: bake/land_codecs.py:67,70 DECK_THICKNESS 0.35, DECK_OVER_WATER = 0.35 + 0.15 and
    src/shared/map/land_codecs.gd:48,50 DECK_THICKNESS 0.35, DECK_OVER_WATER 0.5 (an equal pair, not tied by a test that I
    found); bake/frame_land.py:667 DECK_OVER_LEAST 0.3.
- Effect: a room the reading calls a landing but whose name does not say so gets the game's deck at the bake's water level (the
  FIX.481 case: planks "at it or 1.2 under the Anduin"); a "wharf" the game draws as a stone quay gets a deck height from the
  bake; an indoor landing (inside_landing()) is raised by the bake as a pier.
- Drift: bake/water_verdict.py 59 lone / map_presentation.gd 135 lone / 1 together.
- Proposed row: {"id": "room.deck", "sees": "whether a room is a deck over water and its deck's height", "owner":
  "tools/found_gd/rooms/map_presentation.gd:waterfront_deck (shipped by bake/steps/bake_facts.gd as `decks`)", "readers":
  ["bake/water_bake.py", "bake/dock_water.py", "bake/frame_land.py"], "forbid": [{"pattern": "DOCK_WORDS", "paths":
  ["bake/*.py"], "known": ["bake/water_verdict.py", "bake/water_bake.py", "bake/dock_water.py", "bake/frame_land.py"]},
  {"pattern": "DECK_OVER_WATER\\s*=", "allow": ["src/shared/map/land_codecs.gd"], "known": ["bake/land_codecs.py"]}]}
  (land_codecs.py may keep it if a parity test holds it, as cover_codecs does).

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row room.deck has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: FIX.796 step 5 (one water: one level and sheet per body) is the nearest; the deck decision itself is a new
  step there or a new ticket. FIX.800 step 7 pattern (a bake step ships the table).

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S8); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-04 (CET), UI Fixes, lane 6 of the wide session
Commit: fix/deck-owner-807
Implemented:
- Owner: tools/found_gd/rooms/map_presentation.gd deck_over_water(): a waterfront deck's kind (waterfront_deck(): pier, jetty, dock, landing,
  vessel under the sky) or "wharf" (wharf(): a quay of planks, a timber wharf on pilings). bake/steps/bake_facts.gd ships it as settle
  `deck_fronts`; bake/fine.py attach_deck_fronts() puts it on the rooms (`deck_front`), the surface inputs carry it, water.json writes it
  for the frames (bake/frame_land.py with_decks()). One reader: bake/water_verdict.py is_deck_room() (dock_water.pier_decks(), water_bake's
  docks and closed sides, frame_land's sea under decks, lay_decks(), tools/two_surfaces_census.py). DOCK_WORDS deleted; forbid row
  room.deck has no copy left. A settle file or water.json without the key stops the bake (made before the key: every deck would vanish).
- Readings by hand (data/overlays/readings.json, the piers the stored readings named no waterfront for): 1731 Short Pier, 7989 Pier on the
  Bruinen, 9739 Abandoned Jetty (ruined), 15903 Abandoned Landing (a ruined pier), 119475 Landing in the Forest (a landing), 1732 Windblown
  Jetty (stone; the Grey Havens frame's sea stands under its decks, frame_land.make()).
- Judged, no deck: 9619 River by a Ruined Pier (the room is the river; the landing stage's remains float beside, the character swims),
  1720 Ferry Dock ("You have reached the end of the quay": the quay's end, a stone edge, not a deck). Rooms that lose the bake's deck and
  are right to (Fable's review): stair and hall landings (5118, 5615, 11640, 11671, 17227, 17921, 38106, 38121, 66718, 112622, 113368,
  119393), An Excavated Landing x3, Wharf Inn x2, Dark Webbed Landing, Near a Dock, bank landings with no structure (8557, 96418,
  119474), ruins of pillars only (99150, 99152).
- Kept as decks through the owner: the wharves 119659 On the Docks (Tharbad), 110637 Broad Pier, 1721 Small Ship Dock.
Validation: tests/test_deck_owner.py (rules over records; the baked world both ways: every deck the bake drew is the client's, every
client deck beside water has water under it; both wait for the bake, NEEDS BAKE skip). Gate on the branch.
Pictures for shots (after the bake): 119659 On the Docks, 110637 Broad Pier, 1731 Short Pier, 7989 Pier on the Bruinen, 1732 Windblown
Jetty with the Grey Havens' sea, 9739, 15903, 119475; and two that lost the deck: 8557 (a bank landing) and 5615 On a Landing.
Next action: the package's bake, then the pictures above.
Blockers / unverified: the bake not run on it (workers do not bake).

## After bake1204 (UI Fixes, 2026-12-04)

The laptop's pictures (storage/dev-1204/fix807/): 119659, 1731, 7989, 9739, 15903 planks over their water; 1732 a stone jetty with the
sea on both sides; 5615 and 8557 rightly no deck; 119475 a plank strip only. 110637 Broad Pier (a timber wharf, in space:cobblestone-street,
a miniature) is drawn as open water: the bake decks it (water.json decks 0.5 over the sea's 0.0) but the room's view builds no wharf
planks (MapRoomView.build_quay_edges(): a miniature's view returns before the planks, and with that return moved the smoke still found no
WharfFloor, so something earlier stops it too). Not fixed this round; next: find what stops 110637's build_quay_edges().
tests/waterfront_smoke.gd: "the four rooms of water have their deck" pinned a list of four and went red when 1732 became a deck by its
reading; it now holds that the user's four keep theirs (a reading may add more).

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no for 7989 Pier on the Bruinen: the plank deck lies on land between two stone walls and ends at the river bank. There is no water under or beside it, and a boat lies on the land inside the west wall (7989-close, 7989-play-north, brightened). 1731 Short Pier is right, a plank deck over the sea (1731-close). 9739 Abandoned Jetty lies mostly on the grass bank beside the river and is too dark to read (night, 9739-close).

Look at: rooms 7989 and 9739 in daylight, eye-height orbit from the water side, showing whether water lies under the deck

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.807/1731-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/1731-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/1731-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/1731-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/7989-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/7989-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/7989-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/7989-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/9739-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/9739-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/9739-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.807/9739-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (fe40a01162 2026-12-03 FIX.807: a deck over water is the client's (MapPresentation.waterfront); not re-verified by picture.
