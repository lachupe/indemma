---
id: "FIX.1566"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A doorway beside the lifted course alone takes its foot and offset; a gate between two level rooms keeps its place"}
topic_plan: "self"
fast_check: "test_side_kits unit tests"
deep_check: "in-memory before/after of all gate records, then the bake after tonight's"
implementers: ["5c4aacbd-5676-4829-8155-3c6621f6a0bb", "Claude fixer FIX.1566", "FIX.1566 fixer (ordered by session Bake)", "ccb6bc85-b4b5-479e-b349-abeeb8a1fc49", "e97c497d-a07b-4967-8c31-6a895e4825b7", "worker-fixer-FIX.1566-951af775", "worker-fixer-FIX.1566-ead62f6f", "worker-fixer-FIX.1566-f7767179"]
landed: "c95820a0b9ce 2026-12-24"
landed_work: "1af6e2f8f739"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1566 — Five dwarven gates are drawn half a unit clear of their own wall (96472 north, 96684 south, 37879 north, 37881 north, 102725 south)
## Goal and scope

Request: the session Bake, 2026-12-23 (board 7d448123d659): "The five gates drawn 0.5 clear of their own dwarven wall (96472:north, 96684:south, 37879:north, 37881:north, 102725:south) get their own ticket with your before/after list; please photograph 96472 north and 37879 north on the laptop on the landed main, from inside the room, one straight on and one along the wall, to show whether the gap or a step in the wall is visible. No cure before the pictures."
Outcome: decide from the pictures whether the gap or a step shows; only then a cure at its cause, or close.
Found by: FIX.1563, whose strict form of the lone-arch rule judged these five alone.

Measured on main a7fb8319e3: across the wall's line each kit gate stands clear of its own dwarven wall. 96472: wall y -3225.5 to -3225.0, gate y -3224.5 to -3224.0, gap 0.5. The numbers use the record's origin and the header's depth; the game's exact poses give the same five.

## Acceptance

- The four pictures say whether a gap or a step is visible from inside the room.
- If it is: gate and wall meet at all five sides, by a rule and not by room.

## Validation

Pictures of 96472 and 37879, north side, straight on and along the wall. A cure needs a bake; its test is chosen with the cure.

Unit tests of the cure's rule: test_side_kits.py (decided by the session Bake, 2026-12-23: test first, unit tests only, no bake).

## Decisions and evidence

- Before/after list of all 2851 judged arch keys: `<storage>/topics/bake-house-workers/1563-before-after-strict.txt` on the test machine.
- No cure before the pictures (Bake, 2026-12-23).

## Handoff / resume

Updated: 2026-12-23
Next action: judge the four pictures (gate96472-*, gate37879-*), taken on the laptop with House kit's order.
Blockers / unverified: whether the gap is visible in the game.

## Pictures judged 2026-12-23 (House kit)

The four pictures are in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second (gate37879-*, gate96472-*). The half unit between gate and wall is not what the eye sees; the plain fault there is the slit under the wall, filed as FIX.1585. Cure that first, then look again.

## Note 2026-12-23

Cause found 2026-12-23 (study <storage>/topics/bake-house-workers/1566-study.md, checked by the session Bake and house workers). Each side is a one-face side: the wall takes the higher of the two floors minus 0.35 and stands 1 unit into that room (side_kits.py tiers(), lifted_in()); the gate takes the lowest ground and stays on the line (way_piece()). So the gate sinks 3.1 to 10.9 under the wall's foot. By rule, 5 of 2834 gate records have it, exactly these five. In pictures 96472, 96684, 37879 and 102725 look broken; 37881 looks sound, its arch is stretched. Not new with the joint bake: a pack of 2026-12-21 has the same heights. Smallest cure, not built, waits for Bake: the gate takes foot and offset from the wall beside it; steps from 7s on. The slit under the walls is FIX.1585 and is not cured by it.

## The user's words 2026-12-23

On gate96684-straight.png and gate37881-straight.png: "the two archways are quite broken". 37881 counts too.

## Note 2026-12-23

2026-12-23, fixer for the session Bake (Bake's order, not the user's words): built and pushed fix/1566-sunk-gates-1223 @ d50a5cd5a1, for the bake AFTER tonight's. A doorway beside the lifted course alone takes its foot and offset; the leaf/cover place follows. In memory: only the five gate records and their five way rows differ. Model not changed (31 cave arches in dwarven walls; 054ab21b74 keeps the wide rock arch at 37881 and 96684). bake.needs in this worktree cannot isolate the change (data/world older than base): it names 1r 1t 2 2p 3 3l 3r 5 5h 6c 6e 6w 7 7c 7k 7p 7s 7v 8 8c 8f 8g 8i 8o 8s 8t 8te 8tp 8w 8x; by the study's reading the change itself runs 7s, then readers 7k 8s 8w 8c 8ce 7sy 8 8o 8i 8f 8t 9 10 11 (unproven). Not reviewed, not landed, not baked; no picture of the result.

## Note 2026-12-23

2026-12-23, fixer for the session House kit (House kit's decision, not the user's words): pushed fix/1566-gates-on-kit-1223 (6949da731a part 1 on feat/house-kit-all-1223, c95820a0b9 the gates). Rule beside FIX.794's reason (the way's opening belongs to the way, the rock's wider arch stands where the hall's own is narrower): where the wall standing in the side is built, that wider arch is its own kit's (wide gate where the narrow one is too narrow); a rock wall keeps its rock arch; a kit with no gate that wide keeps the rock's (registry fact doorway.model). Of 31 dwarven cave arches 25 get the wide dwarven gate, 6 stay: split ways with one arch for both sides. Part 1's seat changed: the gate stands on the floor, not 0.35 under it. Numbers and lists: <storage>/topics/bake-house-workers/1566-wide.md. Not reviewed, not landed, not baked, no picture.

## Note 2026-12-23

Fixes after the review (fix/1566-gates-on-kit-1223 @ 45bb7ffbd1, pushed; not baked, no picture). Rule: a doorway standing more than FLOOR_AGREE below the floor of every course beside it takes the lowest of those floors and that course's offset, held against seating; between two level rooms it stays on the line, on their floor. There the walls can stand 1 unit off the line while the gate stays on it (no such case in the records). Where a built lower course exists in a trench, a door's gate is still stretched as before this ticket. Game finding (review 6, not changed): way_looks.gd draws a leaf 2 x near deep round the side's line, so a moved gate's leaf box would reach behind it too. Count over all records with both earlier commits' doorways: 5 moved gates, 0 with a leaf, 0 with a cover. (Of the 41 doorways whose gate model changed, which do not move, 13 have a leaf and 5 a cover.) The first commit's text 'the gate took the lowest ground' is not so for 37881: it was on the raised path, then seated lower. Merging House kit: its own_bays() call to kit_across() without the offset now fails loudly.

## Note 2026-12-23

2026-12-23, after the second review (fixer, not the user's words): a fourth commit on fix/1566-gates-on-kit-1223, 3632ca663f, pushed. Split way with a rock face keeps its arch (one today, 38055:north|38120:south, now in FIX.1608); the standing wall's own kit is asked; a raised door gate follows the lifted course; facts row and tests mended. In memory only 38055:north and 38120:south differ from 45bb7ffbd1, and those two do not differ from dfe86627bd. Bake: kit_face.py and wall_kits.py are step 3 code, so the gate change wakes step 3 and what reads its pieces (3l 5 6e 6c 6w 7 7p 7c 7s 7k 8s 8w 8 and on), not only 7s on; step 3 now also imports side_portals. bake.needs in this worktree cannot isolate it (data/world older than the base). The Changelog line of the new commit replaces that of c95820a0b9. Not reviewed again, not landed, not baked, no picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
