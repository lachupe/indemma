---
id: "PERF.167"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The heap with every switch on falls by about 560 MB, every room answers the same and room building is not slower"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "room_tiles_smoke over prepared, changed and reconfigured facts"
deep_check: "Heap before and after, one matched picture pair"
worker_size: "medium"
implementers: ["4b264ec4-43a0-4acb-ab21-a0cbe0678741", "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Claude fixer PERF.167", "ed07d78a-8b54-41cf-815d-2f5246df9365", "worker-fixer-PERF.167-6924c485", "worker-fixer-PERF.167-afc257e3"]
landed: "b883fb9cc37a 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.167 — The wall facts of every room as shared records and packed columns (ADR world store, step 1)

## Goal and scope

Request: the user, 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?", then on the study: "Ok, this may be done, centralized room data. File a ticket, add to the track, start a subsession implementing it".
Design: [ADR 0453](../../../adr/archive/0453-the-world-lives-in-packed-columns-and-shared-records-behind-the-typed.md). Study and logs: `<storage>/perf/world-store-1221/STUDY.md`; prototype on `poc/world-store-1221`, `tools/poc_world` (never to land).
Outcome: `RoomFill` keeps the walls' facts of every room as shared records and number columns instead of one `ShellFacts` of dictionaries a room. Measured in the study: 652 MB of heap to 90 MB, 119,948 sides are 9,141 different records, every room rebuilt equal.
Constraints: every performance switch stays as it is and on by default (the user, 2026-12-19: "Enable all of the options per default"). No bake, no change of what is drawn. One form: the switch on and off and the listed-openings path answer through the same readers, and the old kept form is deleted in the same change (ADR 0453, AGENTS.md principle 1).
Out of scope: the room table (PERF.168), the overlay and land (PERF.169), C++.

What the prototype did not cover, to design first:
- Rooms arrive in chunks and in no order (`RoomFill.close_some`), made on worker threads and added on the main one.
- A found secret or new knowledge remakes a room and its neighbours (`forget_closures`, `settle_knowledge`); a new configuration drops all. A range in a shared list cannot grow in place: keep changed rooms in a small layer over the columns, or say why another way is better.
- `known`'s four `lists` are one array shared by the four sides; its readers ask for `beside`, `targets`, `partner`, `along`, `toward` (`map_room_view.gd`, `room_hedges.gd`, `active_area.gd`, `road_lines` through `room_floor.gd`, which works its own). Rebuilding the old dictionaries costs twice today's read (7.9 against 3.9 us a room): move the readers.
- Shared records are read-only (`make_read_only`), so a writer fails at once.

Fact and owner: run `tools/facts.py who shell_facts.gd` and `who room_fill.gd`; add or change the row in the same branch.

## Acceptance

- For every drawn room the packed facts answer what `ShellFacts.of` works out, before and after a secret is found and after the knowledge is configured again.
- No dictionary or object is kept a room for these facts once the fill is done.
- The heap with all switches on, measured the same way before and after on one machine, is written here; the study expects about 560 MB less.
- A room's build is not slower: `room.sides` and `fill.ladder` before and after on the same walk, written here.
- The same rooms look the same.

## Validation

- Fast: `room_tiles_smoke` (extend `fill_prepares_shell_facts`), `architecture_smoke`, and the smokes `tools/context_pack.py` names for the files changed.
- Deep: one headless heap measurement before and after; one matched picture pair in Bree and in a forest through the laptop (pictures-and-tests), one batch.
- Machine time is scarce (the user, 2026-12-21): read and review first, no Godot run a reading can replace, no bake.

## Decisions and evidence

- 2026-12-21, the first count by the laptop: 4,921 of 115,370 unsegmented sides distinct; 0 of 2,000 rooms unequal after sharing.
- 2026-12-22, heap and speed, one headless script on the full map, base 9bb3d5e71c against 42ea775f0f on the test machine (logs `<storage>/perf/world-store-1221/perf167`):

| Measure | before | after |
|---|---|---|
| Heap in use, every switch on | 6,873 MB | 6,303 MB (570 less) |
| Godot's own count | 5,652 MB | 5,238 MB |
| One room's kept facts read, median | 5.4 us | 4.6 us |
| A room built, warm, two passes over 400 rooms | 3.94 and 4.04 ms | 3.45 and 3.56 ms |
| of that the sides | 0.47 and 0.48 ms | 0.40 and 0.41 ms |

- The machine was loaded and one run each was made: this shows no slowdown, not a gain. The first, cold pass was slower after (19.0 against 9.1 ms a room), mostly in the ground and the ways up and down, which this change does not touch; the reason was not looked for.
- The facts' own cost is now about 80 MB of heap: the study's 652 MB less the 570 measured here, not measured alone.
- Equal answers: 0 of 29,987 drawn rooms unequal (4,578 long sides among them) prepared, with Discovery on and every room entered, after 500 secrets found (2,595 rooms made anew, the facts of 587 changed), and configured again.
- Review by a fresh Claude agent of 18430d4ec3: no fault in the code by reading; HOLD for weak tests and missing measurements. `finds_change_the_facts` (a corridor whose secret door is found) and the figures above answer it. The commits after 18430d4ec3 were not reviewed again.

## Handoff / resume

Updated: 2026-12-22
Commit: perf/167-wall-facts-packed @ 312859c26b6376058016f608087a2b556b52b851, pushed, main 4d94045b67 merged in; no bake needed. Performance handed it to the coordinator
Implemented: `WallColumns` and `RoomWalls`; main's `deck_ways` (FIX.752) is a kept fact in the packed rows, remade after a find by the same rule; ADR 0464 rule 16 says why a row is rewritten; the switch's text calls its 80 MB an estimate
Validation, on 312859c26b (logs `<storage>/perf/world-store-1221/perf167/merge-1222`): import, scripts_compile, room_tiles, structure_dial, unclaimed_strips, place_envelope, doors, architecture, bridge_placeholders and bridge_deck_crowd pass. instance_cache: the first run had two failed checks (rooms not kept) while the cache shrank for lack of memory and was cut by the slot limit; the rerun passed all 53 checks; not run on main. segments (parked) fails, with the same 15 failed checks on main 4d94045b67
Review: a fresh Opus agent on the merge 3f85e34450, by reading: LAND WITH NOTES, no fault (review.md in that folder). 312859c26b after it adds two readers to the facts registry only and was not reviewed
Next action: the coordinator lands it; the pictures and the drawn walk stay with Performance
Blockers / unverified: the same look; `fill.ladder` on a drawn walk; the landing gate; the heap after the merge (`deck_ways` adds about 1.4 MB by calculation); kept against made on demand for a real `deck_ways` over all rooms (the 29,987-room comparison is older than the merge, and room_tiles has no bridge). ada369779c carries `Fixes: PERF.167`, but acceptance 4 and 5 are open: no closing review is recorded, so that the ticket stays open

## Design of the changed-rooms layer, 2026-12-21

No layer is needed: every kept fact is fixed-width, so a changed room is rewritten in its own row.
- What the readers of a kept room ask, checked over src, bake, tools and tests: its four side records, its floor look, its own wear, `toward` of each side (the exit markers) and whether nobody is beside a side (`RoomHedges.hedge_lean`). `targets`, `partner`, `along` and the four `lists` are read only while `ShellFacts.of` works the sides out, so they are not kept: no range, nothing that would have to grow in place. `ActiveArea` and `RoomFloor` work their own out, as before.
- `WallColumns` holds the facts: sorted room ids, four side numbers a room, a floor and an own number, four `toward` vectors, and three lists of distinct records, deeply read-only. A row whose side number is -1 is not made. Rooms may arrive in any order. Only the main thread writes, after the workers have made their chunk.
- A found secret or a visit marks the room and its neighbours unmade, and the next read or fill slice writes the row again. New knowledge or a new layout drops rows and records together. Records that only replaced rooms used stay until then; they are few, because a changed room mostly takes a record that exists.
- `RoomWalls` is the one form a reader gets, with the switch on, off, or with listed openings. A kept room is not an object: `RoomWalls` is made on the read and points at the shared records.
- Whether nobody is beside a side was already in a whole side's record (`nobody`); a side of several pieces says it too now.
- ADR 0453 asks for a layer over data that is never written. That holds for exported data; these rows are made at Loading and belong to the session, so rewriting one is the smaller form (the ticket allows it with a reason).

## Review of ada369779c, 2026-12-22

LAND WITH NOTES (fresh Claude reviewer, whole diff against 9bb3d5e71c, by reading and the builder's logs; no Godot run, no gate). No fault found: rows are written by the main thread only after the workers end (room_fill.gd:391-393), a room forgotten between slices is made by the fill or on the next read (:385, :404-410), new knowledge or layout drops rows and records (:415-416), an unmade row answers null, no reader writes a shared record, switch off and listed openings go through ShellFacts.of into the same RoomWalls and are never kept (:400-402). finds_change_the_facts (tests/room_tiles_smoke.gd:308) fails if a neighbour is not made anew. Acceptance 1, 2 and 3 are met; 4 (fill.ladder) and 5 (pictures) stay open for the laptop, so the ticket must not close before them. Notes: (1) the cold pass also shows the facts phase at 2.75 ms before and 4.74 ms after, which the text above does not say; cause unknown, the drawn walk must settle it. (2) No test finds a secret between two slices of a fill. (3) ADR 0464 rule 16 asks for a layer over data never written; the reason for rewriting the row belongs there before PERF.168. (4) The gate, doors_smoke, segments_smoke and instance_cache_smoke have not run on this branch. Findings: <storage>/perf/world-store-1221/perf167/review-ada369779c.md

## Held until the first build is measured, 2026-12-22

Review: LAND WITH NOTES. Performance holds the hand-over: before.log against after.log shows the first build of 400 rooms at 9.1 against 19.0 ms a room, every phase of it (ground, ways, facts), also those the change does not touch, while the repeated builds are 3.9 against 3.4 ms. One run each on a loaded machine, so the cause is open. The laptop runs base, new, new, base (probe/167-cold-base, probe/167-cold-new). Lands when the first build is no slower.

## First builds measured again, 2026-12-22

Hold lifted. 400 rooms walked from room 6321, headless, arch, alternating, one Godot at a time, load 7 to 9. Base 9bb3d5e71c, branch ada369779c. First build, mean ms a room: base 4.43 and 4.82, branch 4.72 and 4.56 (a warm-up run of the base before them 4.54, not counted). Repeated builds: base 2.48 to 2.61, branch 2.53 to 2.64. The facts phase is the same (1.20 to 1.30 first, 0.33 to 0.35 after). 95th percentile of the first pass: base 6.1 and 6.3, branch 7.1 and 6.8, two runs each: a small rise, not explained. The earlier 19.0 against 9.1 was the loaded machine. So the packed wall facts cost no speed and gain none in building; what they give is 570 MB of heap. Evidence: <storage>/perf/window-1222 (cold-2 to cold-5). Before landing: main has gained ShellFacts.deck_ways (FIX.752, df8eb6afcc), which conflicts in shell_facts.gd and room_tiles_smoke.gd and needs a place in the packed records; then doors, segments and instance_cache smokes, and the ADR line on why a row is rewritten.

## Note 2026-12-22

2026-12-22 23:45 coordinator: NOT on main: reverted out of no-bake package h (efd2add370) because its world_rows.gd change reruns bake steps 8f/8g/8t. Goes into the next bake as new commits (revert-of-revert or cherry-pick). The 'landed' line from old trailers is wrong.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
