---
id: "FIX.807"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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
- Candidate owner: src/shared/map/map_presentation.gd:798 waterfront_deck() (the overlay's `waterfront` kind in DECK_FRONTS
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
  "src/shared/map/map_presentation.gd:waterfront_deck (shipped by bake/steps/bake_facts.gd as `decks`)", "readers":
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

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row room.deck lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.
