---
id: "FIX.752"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["bridge_placeholders_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "43dd80cfeb61 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.752 --session=NAME)"
implementers: ["Big Stabilization"]
---

# FIX.752 — Bridge decks with a way out across the span: the rail runs on and no arm leads off (Durin's Chimney)
## Goal and scope

The user, 2026-11-18, at both ends of the bridge over Durin's Chimney on Hwain's Way (MAPEDIT.987 at 37896, MAPEDIT.988 at
37894): "this bridge has to have north exit too". Both rooms are deck spans (data/props/bridges.json: stone_arch, role span,
`bridge:stone@east`) with ways west, east AND north (north onto the ledge rooms 94997 and 37895, one cell north in Moria's frame).

Cause (a rule, not the two rooms): `PropSlots.span_slot()` (src/runtime/rooms/prop_slots.gd) lays a straight deck along the
axis with more ways and turns an L (`turn_slot()`) only for exactly two meeting sides; a room with three sides (a T) gets the
straight deck, and `deck_openings()` opens the rail only for a way DOWN beside the deck. So a compass way across the span has
its rail run on and no deck reaching it: the way is drawn shut, and between the deck's edge and the cell's side there is air.

Fix: a deck room with a way out across its span gets an arm to that side (as the L's short arm, `on_deck()` and the rail
builders in src/runtime/bodies/object_bridges.gd reading it) and its rail left open where the arm joins (`rail_runs()`/
`edge_posts()` already cut openings). One rule for every deck style; a census of deck rooms with a way across the span.

## Acceptance

- Every deck room's compass ways are reached from the deck: no rail across a way out, no air between the deck and the side.
- 37894 and 37896 show the way north onto the ledge (MAPEDIT.987, 988).
- Boundary of the first line (decided for this ticket, 2026-12-21): "every way" means every known way onto dry ground. Eleven deck rooms
  whose only way across leads into water or a deathtrap keep their rail and get no arm: water 3080, 7619, 11530, 13847, 14893, 21966,
  37568, 96230, 102783; deathtrap 752, 34275. 20238's south side is water too. 11530 (MAPEDIT.1513) and 11526 draw unchanged. 5110
  is FIX.1325: its road is arched, so an arm at the level of the deck's ends would not meet it.

## Validation

A census of deck rooms (bridges.json `rooms`) whose ways are on three or four sides; pictures of 37894, 37896 and one wooden deck.

Named checks: tests/bridge_placeholders_smoke.gd (every look and model: the arm reaches the side, its mouth is open; one made-up deck
per reason a side stays bare, its answer stated by hand); tests/bridge_deck_crowd_smoke.gd (the real map: every known dry way off a level
deck is reached, a hidden door's arm is built only once the door is found, 11530 is drawn bare with both arrows).
Room prints (tools/room_prints.sh) of all 146 deck rooms on base and branch: exactly the 16 differ; 11526 and 11530 are byte-equal.

## Decisions and evidence

Found by map-edit worker mapedit/place-exits-1201 (2026-12-01) while triaging MAPEDIT.987 and 988. Runtime only (no bake input).

## Handoff / resume

Updated: 2026-12-01
Next action: the census, then the arm in span_slot().
Blockers / unverified: none

## Capture

Capture rooms: 37894, 37896
Look from the east at the deck and the way north onto the ledge.
## State 2026-12-17 (old bugs batch 13): still open; the census, too big for one slice

Code unchanged since filing: PropSlots.span_slot() (src/runtime/rooms/prop_slots.gd) still returns a straight deck for a
named side (`bridge:stone@east`), turn_slot() only for exactly two meeting sides, deck_openings() only for a way down.
37894 and 37896 are still `bridge:stone@east` (data/props/bridges.json) with ways west, north and east.
Census (bridges.json rooms with a deck token, compass exits of data/map, not the drawn frame): 29 deck rooms have a way across
the span. T shapes (one way across): 3474, 5110, 11312, 11316, 11526, 21792, 21966, 37442, 37568, 37894, 37896, 106515,
113480, 113484, 118836, 122083. Four ways (two across): 3080, 7619, 11530, 13368, 13847, 14893, 34275, 34325, 96230, 102783.
Frame mismatch (raw exits only along the other axis): 12138. Several four-way rooms are bridges over a stream whose
across-ways lead into the water or to its banks, where an arm may be wrong: a reading per room decides arm or way down.
Why not one slice: an arm is a new deck shape for every deck look (the plank, stone, iron, rope, log builders and
bridge_model.gd's models), PropSlots.on_deck(), Walker.floor_rect() (crowd.floor), and the bake's deck ends
(bake/land/settle.py deck_ends, bridge.deck_end) must meet the arm's bank too.
Next action: generalise build_turn() into arms (a straight deck plus one short arm per way across, rail open at each join)
with `arms` in the deck slot read by on_deck() and floor_rect(); bake deck_ends for the arm ends; pictures of 37894, 37896
and one wooden deck (e.g. 11316).

## Handoff 2026-12-21: built and pushed, waits for Godot

Built on fix/752-deck-arms-1221 @ df8eb6afcc (base f8f05de054). No Godot has run: the GDScript is linted, not loaded. Rule: DeckArms.ways_of() (src/runtime/rooms/deck_arms.gd) gives a straight `bridge` deck an arm to each side across its span with a known way onto dry ground, no deathtrap. 16 rooms, 18 arms: 257 W, 3474 N, 11312 E, 11316 N, 13368 N+S, 20238 N, 21792 W, 34325 W+E, 37442 N, 37894 N, 37896 N, 106515 S, 113480 E, 113484 E, 118836 E, 122083 E. 5110 is left by the shape of its road (its model is fitted as an arch), not by name; 11526 by its model's own landings, 11530 by both and by water. Six rope rooms change from the rope model to the built rope deck: 3474, 11312, 11316, 13368, 113480, 113484 (11312 and 11316 only once their door is found). Ran, exit 0: tests test_bridge_deck_arms, test_bridge_deck_sides, test_bridge_hand_models, test_bridge_one_owner, test_bridge_catalogue, test_fact_owners, test_file_sizes, test_uid_check, test_tiers_declared, test_folder_split, test_room_record_ratchet, test_place_walls, test_water_verdict_ratchet, test_surface_rank, test_smokes_end_test, test_vocab_parity, test_code_ran, test_runner_reads; tools/facts.py check; tools/gdlint_check.py on the changed scripts. Waits for Godot, in this order, from the worktree: 1. ./run.sh --headless --import 2. ./run.sh --headless --script tests/bridge_placeholders_smoke.gd 3. ./run.sh --headless --script tests/room_tiles_smoke.gd; tests/props_smoke.gd; tests/bridge_arch_smoke.gd; tests/meshy_looks_smoke.gd; tests/deck_length_smoke.gd; tests/under_bridge_smoke.gd (each the same way) 4. ./run.sh --headless --script tests/bridge_deck_crowd_smoke.gd -- --map=$(python3 tools/store_paths.py map) 5. IDS=$(python3 -c "import json;print(','.join(sorted({str(r['map_id']) for r in json.load(open('data/props/bridges.json'))['rooms'].values()},key=int)))") (146 rooms) on a checkout of f8f05de054: tools/room_prints.sh "$IDS" /tmp/f752-base.json on the branch: tools/room_prints.sh "$IDS" /tmp/f752-branch.json python3 -c "import json;a,b=[json.load(open('/tmp/f752-%s.json'%n)) for n in('base','branch')];a,b=[x.get('rooms',x) for x in(a,b)];print(sorted((k for k in set(a)|set(b) if a.get(k)!=b.get(k)),key=str))" Expected: exactly the 16 rooms; 11526, 11530 and 5110 equal. 6. Pictures: topics/stabilize-1221/shots/FIX.752.views in the storage. 7. tools/quick_gate.sh, then the Fixes: trailer and handover.

## Handoff 2026-12-21: review holds answered, waits for Godot

fix/752-deck-arms-1221 @ 6ddb4538b6 answers REVIEW-2's three holds, in the smokes. Still no Godot run. check_armed asks PropSlots.span_slot() and DeckArms.level_deck(): no census list, no L skip. check_arms asks one whole walked line out of three across the arm, no look excepted. The hidden-door case configures the room as visited, checks the door unknown, learns it, checks one arm. The Godot steps and their order in the note before this one stand unchanged.

## Handoff 2026-12-21: each bare side guarded, waits for Godot

fix/752-deck-arms-1221 @ ef1a0e0395. tests/bridge_placeholders_smoke.gd check_made_up_decks(): 14 made-up decks, one per reason a side stays bare, answers stated by hand; a Python model of the rule turns the matching case red for each broken reason. tests/bridge_deck_crowd_smoke.gd check_kept_bare(): 11530 as drawn. tests/test_bridge_deck_arms.py is gone from the branch. No Godot has run; the Godot steps of the first handoff note stand.

## Map-edit package 2026-12-21

MAPEDIT.1423, 257 Bridge before the Grey Havens. The user, 2026-12-10: "the way west from the bridge needs to be improved. I would argue we need a 3-way bridge here". Add 257 to the acceptance rooms: a log deck with ways north to 256, south to 114528 and west to 1122.
MAPEDIT.1423 stays open after this for the floor of 13669 and the look at a bridge model.

Capture lines: `lhun1423:257:orbit:270:0.6:36`

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: bridge_placeholders_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
