---
id: "BAKE.210"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Step 8f on the whole map takes less wall time in a matched pair, with equal far_levels files"}
topic_plan: "self"
fast_check: "tests/test_far_levels.py and tests/test_land_drawn.py"
deep_check: "Step 8f cold on the whole map, old and new code on one store copy with no package running, the four files compared by sha256"
review: {"reviewer": "reviewfinal", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "859e050d671a", "verdict": "land", "check": ["land_tone_passes_smoke", "test_far_levels.py", "test_land_drawn.py"], "measured": "Matched 8f wall 285.5 to 251.4 s at fffb1f7cca with equal files, 34.1 s saved.", "source": "<storage>/topics/performance-laptop-1226/next/review-final.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Bake", "Performance height reduction", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/209-recovery-1226@859e050d67"
worktree: "mume3d-perf209-recovery"
stage_note: "Final combined tip reviewed and gate passed (41 Python, 5 Godot), pushed. With coordinator for package bake. Replaces separate Bake requests."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf209-recovery", "branch": "perf/209-recovery-1226@859e050d67", "started": "2026-12-26T08:40:23Z"}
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

## Measured 2026-12-26

Where the time of a near tile went before the change (mean of 19 near tiles on a saved folder, RTX 3060 Ti):

| Part | mean ms | min-max |
| --- | --- | --- |
| wait for the input file | 0.1 | 0.1-0.2 |
| read and inflate | 24.7 | 9.6-52.4 |
| slice into images | 5.2 | 5.1-5.4 |
| hand the field texture over | 1.4 | 1.3-1.9 |
| near textures, materials, viewports | 1.5 |  |
| first frame wait of the draws | 421.6 | 276-660 |
| second frame wait of the draws | 1.3 | 0.5-4.9 |
| first frame wait of the reduces | 72.9 | 69-76 |
| second frame wait of the reduces | 0.5 | 0.4-1.1 |
| set the reduces | 0.4 |  |
| read back and write | 2.7 | 2.2-3.9 |
| sum | 532 |  |

No refresh rate or frame cap holds the waits: an empty frame wait takes 0.4-1.3 ms. The long waits are the card at work.
After the change: load and draw 354 ms (the next input is read beside the draw), reduces 76 ms as before. Step 8f on the whole map, cold tiles, 410ad502d0 (old) against fffb1f7cca (new):

|  | old, pair 1 | new, pair 1 | old, pair 2 | new, pair 2 |
| --- | --- | --- | --- | --- |
| wall | 285.8 s | 254.4 s | 285.5 s | 251.4 s |
| Godot, 1092 tiles | 228.9 s | 201.4 s | 235.2 s | 199.4 s |
| workers busy while Godot draws | 40 % | 68 % | 53 % | 68 % |
| Godot peak | 2374 MB | 2706 MB | 2344 MB | 2333 MB |

Pair 1 is not matched: only its old side packed the 678 far tiles again (8.7 s). Pair 2 is matched and saves 34 s, not the 60 s hoped for.
Godot's peak on the saved folder: 2212-2325 MB before, 2420-2468 MB after.

The final code c7aa4855df, one cold run that also packed the far tiles (8.6 s): wall 255.5 s, Godot 197.4 s; its peak was not measured. The four far_levels files equal the shipped ones, and the 363 near and 51 miniature tiles equal the stored ones. tests/land_tone_passes_smoke.gd guards the pass masks.

## Independent review 2026-12-26 · 859e050d671a · reviewfinal

- reviewer: reviewfinal
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 859e050d671a
- verdict: land
- check: land_tone_passes_smoke, test_far_levels.py, test_land_drawn.py
- measured: Matched 8f wall 285.5 to 251.4 s at fffb1f7cca with equal files, 34.1 s saved.
- source: <storage>/topics/performance-laptop-1226/next/review-final.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
