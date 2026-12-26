---
id: "BAKE.210"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "Step 8f on the whole map takes less wall time in a matched pair, with equal far_levels files"}
topic_plan: "self"
fast_check: "tests/test_far_levels.py and tests/test_land_drawn.py"
deep_check: "Step 8f cold on the whole map, old and new code on one store copy with no package running, the four files compared by sha256"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "in-progress"
branch: "perf/210-far-draw-1226"
worktree: "mume3d-bake210"
stage_note: "measuring first"
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bake210", "branch": "perf/210-far-draw-1226", "started": "2026-12-26T05:04:49Z"}
---

# BAKE.210 — Far view: Godot loads and draws a near tile in less time

## Goal and scope

From the user's order of 2026-12-25 for the bake: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
After BAKE.209 step 8f takes 290 s, and its 12 workers are busy 41 % of the drawing: Godot is the limit.
`bake/steps/far_tiles.gd` `draw_place` handles the 414 near inputs one after the other. Measured in the old code's run
on 267 of them: 504 ms to load and draw, 78 ms to reduce, 4 ms to read back.
In those 504 ms: inflating about 31 MB, cutting it into images, uploading the texture array, the draws and two waits for a frame.

To find out first: how the 504 ms split, and whether a frame wait is held by the display's refresh or a frame cap.
Candidates after that: inflate and cut the next input on a thread while the current one draws; fewer frame waits; more
prepared input files uncompressed. Preparation in Python (BAKE.209) and the shader's result stay as they are.

## Acceptance

- The parts of the 504 ms are measured and written here before any change.
- Step 8f is at least 60 s faster in a matched pair on the whole map, or the ticket says why it cannot be.
- The four far_levels files and the stored near tiles are byte equal.
- Peak memory of Godot is reported before and after.

## Handoff / resume

Next action: measure the parts on a saved jobs folder with about 20 near tiles.

## Built 2026-12-26

Branch perf/210-far-draw-1226 @ fffb1f7cca, on top of BAKE.209; quick_gate --landing passed on it (rented machine); in review. Of 532 ms per near tile 423 were the draws and 73 the reduces; no refresh limit or frame cap holds the waits. A pass now skips what it does not show and the next input is read beside the drawing. Matched pair on the whole map: 285.5 to 251.4 s, all files and stored tiles byte equal. The 60 s of the acceptance are not reached: what is left, about 430 ms a tile, is almost all the card shading four or five pictures of 4224 px and reading them back.
