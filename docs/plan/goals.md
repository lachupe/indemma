---
status: current
checked: 2026-11-29
---
# Current goals

The few things the project is finishing now, in the user's order (2026-11-29: "caves, houses, stabilization; in parallel
city icons and retire the kenney and quaternius kits"). Every session reads this at start (skill indemma-start-session).
Only the user adds, drops or reorders a goal; the skill indemma-goals updates the State and Next columns from measurements.
The order of work inside every goal is the user's (2026-11-25): "First finish the open features. Then do bugfixes, tying in
mapedits when they are connected. Then at the end do mapedits. Do not lose focus, really."

| # | Goal | Done looks like | Tickets | Owner | State (measured) | Next |
|---|---|---|---|---|---|---|
| 1 | Caves, walls and ground: root-cause blocks B1-B11 (one block = one bake stage that makes the defect; plan and tickets: [docs/tasks/blocks/BLOCKS.md](../tasks/blocks/BLOCKS.md)) | each block's detector at 0 (or a ratchet the user accepted) and its tickets closed; the user OKs the pictures | FEAT.212 and the tickets per block in BLOCKS.md | Caves track session (B7); laptop (land faces) | B1, B2, B5 step 1 landed 11-28. B7 steps 1-4 landed 11-29 (s1129c/f/h, fa49482ee): doorways held at grade, rock kept out of floors, no cut through a floor, crest/canyon members keep the floor the ridge leaves (ADR 0168); dry run main to step 4: walk peaks 43 to 1, rooms with land over the floor 12 to 5, canyon walls in floors 53 to 0, hollows and cuts 89 to 6. Land faces read at the drawn layout (s1129c): sides with nothing across 584 to 0, wrong neighbours 1999 to 0. Cellars 6169/6562/9175 closed all round | B7 leftovers (5 small stand rows, 6 rim hollows, 101918 E, 8542); then B3+B11 from a fresh session; 110628 cellar windows |
| 2 | Houses: every open-land building is a model on its own pad, its inside an instance or miniature; no kit walls outside | no open-world kit wall drawer left; every house front outside its doorway (ADR 0163); hand models drawn as told (ADR 0151) | FEAT.271, FEAT.393, FEAT.116, FEAT.324 | coordinator (house track) | fronts landed s1128m: 8 of 12 checked fronts stand beside their room; 5 places have no house (18265 W, 21446 E, 5284 N, 7816 E, 972 W); chests by their words landed, 707 and 21923 not seen in pictures | ticket the 5 house-less fronts; FEAT.393 step A |
| 3 | Stabilize: the map tier green, then the user's named fixmes | verifier map tier green; the user's named fixmes outside the blocks closed (miniature walls and ground are blocks B6 and B7 of goal 1) | the verifier's FIX list; FIX.560 (P0) | coordinator | not measured in this draft | run the verifier at night when asked |
| A | Cities as icons, best first: Fornost, Tharbad, Bree, Rivendell | each city's icon owns its walls, gates and entrances; the user OKs its pictures | FEAT.200, MAPEDIT.1297-1300, FEAT.322 | Cities Icons session (paused) | Fornost, Tharbad, Minhiriath landed and judged (1107, 329, 1298-1300, 501 at the user). Bree landed 11-29 (s1129g, f5d0a4581): hedge ring, West-gate and houses on their streets pass; Bree-hill fails (a small bare knob: the rooms round the summit are plates it never raises). Rivendell: valley model to retire, shaped from lore (MAPEDIT.903, FIX.308) | the user's choice for Bree-hill (rooms climb with it, or more free land); then Rivendell |
| B | Retire the Kenney and Quaternius kits | no kit model drawn; folders gone | FEAT.399, FEAT.397 (chests, landed) | coordinator (assets) | measured 11-28: 14 groups still drawn | step A: delete the 190 MB of dead files |

Goal 1 is the track the user calls "caves" (2026-11-29). Goals 1-3 run in this order; A and B run in parallel with them, each in its own session.

## Important fixes

Generated, never kept by hand: `python3 tools/task_index.py list --kind=fix --priority=P0` and the fixes a goal row names.
Priorities are set by skill indemma-prioritize; as of 2026-11-29, 776 tickets are open at P0/P1, so P1 means nothing until that skill's
first pass (see docs/plan/roadmap.md, "Now").

## Not goals now

New topics, side quests and ideas become tickets (P3 unless the user says otherwise) and wait; see the roadmap's "Later".
