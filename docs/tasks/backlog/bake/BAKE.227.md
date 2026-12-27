---
id: "BAKE.227"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Bake improvements"
verification: {"measurement": "Step 7k's wall and CPU time before and after with an equal cave_shell.bin"}
topic_plan: "self"
fast_check: "tests/test_cave_shell_blocks.py"
deep_check: "Every task of Moria and Goblin-town replayed old against new"
implementers: ["Bake improvements", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-227-1227@7e14542b9d"
worktree: "mume3d-bake-227"
stage_note: "Review findings fixed (folders.json row, guard, tests). All 216 task results equal on this commit; CPU over all tasks with BAKE.226: Moria 2628 to 391 s, Goblin-town 463 to 331 s, separate runs. Open: step 7k's time and cave_shell.bin in the bake that carries it."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "Bake improvements", "machine": "archalpha", "worktree": "mume3d-bake-227", "branch": "perf/bake-227-1227@7e14542b9d", "started": "2026-12-27T02:57:14Z"}
---

# BAKE.227 — Step 7k builds every partial sum over a storey's rooms and sorts its edges as raw bytes
## Goal and scope

Request: "raw performance of the baking" (the user, 2026-12-26). Step 7k (cave shells), after BAKE.226: Goblin-town's
largest storey (215 rooms) spent 67 of 177 CPU s in `field.running()`, which built every partial sum over the rooms to
read the last, and up to 17 s sorting edges and grid points as raw bytes (`np.unique(axis=0)`).
Outcome: the same sums in the same order without the partial sums; one helper, `bake/cave_shell/distinct.py`, for the
distinct rows of whole numbers. Same bytes. Excluded: the nearest outline search (BAKE.212), the walls (BAKE.213).
Fact and owner: none new.

## Acceptance

- Every task of Goblin-town and Moria gives the same result as before.
- Step 7k takes clearly less time in the next bake that builds the cave shells.

## Validation

tests/test_cave_shell_blocks.py (sums and distinct rows against the plain answer), tests/test_cave_shell.py,
tests/test_cave_shell_ways.py, tests/test_cave_shell_closed.py.

## Decisions and evidence

Goblin-town's tiles, both versions side by side on a loaded machine: 177 -> 131 s of CPU. All its tasks equal.

## Handoff / resume

Updated: 2026-12-27
Implemented: perf/bake-227-1227, on top of perf/bake-226-1227
Next action: review and gate, then hand over both in one branch
Blockers / unverified: the stage time

## Measured in the bake 2026-12-27

Measured in real bakes on arch, 2026-12-27, nb2 (02:48) against nb3 (15:06), both a full step: 7k 894 s to 358 s, processor time 5,698 s to 2,335 s (user and system). BAKE.226, 227 and 228 together; the map and other cave changes differ between the two bakes, so the output is not compared byte for byte here (that was shown on 216 tasks before).

## Audit against git 2026-12-27

Checked against git: 7e14542b9d (perf/bake-227-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bake improvements, who can pick it up again for what is left. Its last stage note was: Review findings fixed (folders.json row, guard, tests). All 216 task results equal on this commit; CPU over all tasks with BAKE.226: Moria 2628 to 391 s, Goblin-town 463 to 331 s, separate runs. Open: step 7k's time and cave_shell.bin in the bake that carries it.
