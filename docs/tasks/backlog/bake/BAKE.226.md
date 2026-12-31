---
id: "BAKE.226"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Step 7k's wall and CPU time before and after with an equal cave_shell.bin"}
topic_plan: "self"
fast_check: "tests/test_cave_shell_blocks.py"
deep_check: "Every task of Moria and Goblin-town replayed old against new"
implementers: ["Bake improvements", "af654083-97a6-5dbc-ba28-41be259894a9"]
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.226 — Step 7k works the cave roof's limit out again for every loft and walks every built room in Python
## Goal and scope

Request: "raw performance of the baking" and "Then you measure and build all the stuff" (the user, 2026-12-26).
Step 7k (cave shells) was the longest step of the bake of 2026-12-27: 798 s, 5,015 core-seconds, 22 tasks over 30 s.
A profile of one hidden way on Moria's largest storey: 73 % of it in `mesh.roof_limit()`, which `lofted()` asked again
for every loft with the same points, and which walked every built room of the storeys above in Python each time.
`StoreyField.shut()` walked every built room beside the cave a call.

Outcome: the limit is asked once, reads only the rooms over its points from a table the field keeps, and `shut()` reads
its rooms as one table. Same bytes. Excluded: walls and rims (BAKE.212, BAKE.213, Performance), what the shell looks like.
Fact and owner: none new.

## Acceptance

- Every task of Moria and Goblin-town gives the same result as before.
- Step 7k takes clearly less time in the next bake that builds the cave shells.

## Validation

tests/test_cave_shell_blocks.py (both rules against the plain room by room answer), tests/test_cave_shell.py,
tests/test_cave_shell_ways.py, tests/test_cave_shell_split.py.

## Decisions and evidence

CPU on a loaded machine, same results: Moria storey 0 tiles 155.7 -> 28.4 s; hidden way 1 there 79.3 -> 10.3 s.
Replays: storage/bake-review-1221/bake-226/.

## Handoff / resume

Updated: 2026-12-27
Implemented: perf/bake-226-1227, on land/nb2-1226 8f82fcc5f2
Next action: review, gate, hand over; then the stage time of the bake that carries it
Blockers / unverified: the stage time

## Measured in the bake 2026-12-27

Measured in real bakes on arch, 2026-12-27, nb2 (02:48) against nb3 (15:06), both a full step: 7k 894 s to 358 s, processor time 5,698 s to 2,335 s (user and system). BAKE.226, 227 and 228 together; the map and other cave changes differ between the two bakes, so the output is not compared byte for byte here (that was shown on 216 tasks before).

## Audit against git 2026-12-27

Checked against git: 7e14542b9d (perf/bake-227-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bake improvements, who can pick it up again for what is left. Its last stage note was: Lands inside BAKE.227's branch. Every task of Goblin-town and Moria equal, old against new. Open: step 7k's time in the bake that carries it.

## Audit 2026-12-30

Done: bd15cb3bae; 7k 894 to 358 s together with 227 and 228. <storage>/bake-improve-1230/audit/D.md

## Closing reason 2026-12-31

On main: bd15cb3bae. With BAKE.227 and 228 step 7k went from 894 to 358 s (27 December).

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
