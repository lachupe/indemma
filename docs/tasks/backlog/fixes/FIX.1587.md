---
id: "FIX.1587"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "In the elven hall 1496 the way up is an elven kit stair in plaster, closed left and right, with no tooth or hole seen from the side, below or above"}
worker_size: "medium"
topic_plan: "self"
fast_check: "kit_stair_smoke: the core is one straight slope with no gap to the steps or the cheek, for both kits"
deep_check: "Pictures of 1496 from north, south and the foot and one dwarven stair, from the side, below and above, show a closed core with no step, tooth or hole"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "6e328b1008c3 2026-12-25"
landed_work: "103a4ca85370"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1587 — The way up in an elven hall is a mossy boulder stair that covers a window (1496 north, Rivendell-style kit room)
## Goal and scope

Request: The way up in an elven hall is a mossy boulder stair covering a window (1496 north); the user: such stairs should take the space at least, there should be no openings left and right.
Outcome: A way up in an elven kit room is a stair of the elven kit in the wall's own stone, closed left and right, its core one straight slope with no tooth or hole. The bake rule that places a hall's way against a window-free wall stretch and states its width stays open.
Depends on: none
Constraints: no archway; hidden ways stay hidden.

Fact and owner: way.kit_stair (tools/facts.py who kit_stair.gd)

## Acceptance

- In 1496 the way up is the elven kit stair in plaster, closed at both sides, with no step, tooth or hole to see from the side, below or above.
- The dwarven stair has the same closed core in its hall's wall stone.
- Open: the bake places a hall's way against a window-free stretch with no gap behind and states its width.

## Validation

tests/kit_stair_smoke.gd, tests/test_family_parts.py, tests/ceilings_smoke.gd; pictures of 1496 and one dwarven stair on the rented machine.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/elven-frieze.png. Outcome: a way inside a built elven room is a stair of its own kit, and the window rule leaves out the bay a stair covers.

## Note 2026-12-23

Not the cause of FIX.1590. 1496 up is the room's own way: RoomWaysBuilder.pick_model takes stair_flight_mossy_walled because its tag 'ancient' stands in the room's words, and elven kits have no stair parts (facts way.pick, way.kit_stair). The covered window is the bake's choice of spot and window, so that half needs a bake.

## Rooms to look at

Capture rooms: 1496

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.

## Note 2026-12-24

Width and the window (bake rule, left open): the flight in 1496 is the bake's way record (placed_by default, slot ne, size 1.8 x 4.15; bake/ways/placed_ways.py, room_slots.place_in_slot); the game only draws it. To take the space (user, FIX.1590 words) the bake must place a way up of a hall against a wall stretch without a window, wall to far newel with no gap behind, and state that stretch's width in the record's size. It needs the side pieces' wall spans when ways are placed, tests on made-up data for room_slots, and a bake to be seen. Not done here; FIX.1590 covers only the passages FarWays draws in openings.

## Note 2026-12-25

Cure is on branch feat/rivendell-one-look-1224 @ b29c93e723 (carried with FEAT.748, lands with it); kit_stair_smoke, ceilings_smoke, house_parts_smoke and far_ways_smoke are run on the rented machine on that tip

## Note 2026-12-25

Tip of feat/rivendell-one-look-1224 is 1484d40829 (supersedes b29c93e723); rented tests 11 of 11 passed there: structure_dial, elven_roof, wall_kits, side_draw, town_sides, architecture, scripts_compile, kit_stair, ceilings, house_parts, far_ways

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
