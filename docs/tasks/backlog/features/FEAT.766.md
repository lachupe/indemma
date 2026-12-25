---
id: "FEAT.766"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"measurement": "Frame time of town, valley and yard on the branch against main in one job", "visual": "Roofs, gables and walls of the rooms in Capture rooms read as the user's pictures"}
topic_plan: "self"
fast_check: "tests.test_elven_dress tests.test_house_drawers_ratchet"
deep_check: "rented tests and shots of the branch"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/rivendell-palette-1224"
worktree: "mume3d-house-tickets"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-house-tickets", "branch": "feat/rivendell-palette-1224", "started": "2026-12-24T23:34:13Z"}
---

# FEAT.766 — Rivendell: the elven look of the user's pictures on every house (shingles, patina, open gables, leaf columns)
## Goal and scope

Request: the user, 2026-12-24, on two film pictures of Rivendell: "Go for the style on the pictures, sewrch for some more yourself. Get some lore, tolkien writings etc"; on the samples: "May rivendell skip the samples and just keep working?"
Outcome: every elven house of Rivendell wears small weathered grey-green shingles, dark patina crests, finials, struts and lanterns, cream stone, and open carved gables by the rules of the house plan. The Grey Havens, the bridge 111186 (white tile) and the cottage 95144 (grey slate) keep their own.
Depends on: the planned roofs, parts and walls need no bake (branch feat/rivendell-palette-1224); the lids outside the plan need one (branch feat/rivendell-look-bake-1224).
Constraints: revises ADR 0174 and 0530 (a new ADR lands with the branch); nothing may hint at a hidden way; no film piece is copied; the pictures are private.

Fact and owner: the elven roof look of a room is `elven_roof` (overlay, per place or room), decided by MapRoof and the house plan (`tools/facts.py who elven_roof`); no new row.

## Acceptance

- Rivendell's planned roofs (data/house_kit/elven_roofs.json) are weathered_shingle with dark patina crests, finials, struts and lanterns; the Ost-in-Edhil ruins and the bridge 111186 rooms keep white_tile (per-room `elven_roof` in the bake part); the Grey Havens and the cottage 95144 are unchanged. Seen in town-day, valley-day and yard-day of room 114372 and 101336.
- A gable opens only over a way everybody sees on free ground; a side with a hidden way has the same rows as a side with none (tests.test_elven_dress).
- Roof cost: a shingle fragment takes 6 texture samples near and 2 beyond 70 m or on a preset without fine ground (8 before this change); the white_tile lids it replaces take 6 and 2 (6 before). Frame time of town, valley and yard on this branch against main, measured in one job, does not rise by more than 0.5 ms; the rise 7.5 to 9.0, 4.6 to 7.9 and 3.9 to 7.8 ms of the first review is gone or explained.
- The overlay schema accepts a room's `elven_roof` (white_tile, weathered_shingle); the bake part passes overlay_check.
- Every new model has a stand-in row, an import file and a licence row (pack), and every model picture follows the texture rule.
- No allowance, ratchet or baseline is raised; tests.test_house_drawers_ratchet is green on the current world.
- Out of scope, decided by the user 2026-12-22 ("Go for C then", ADR 0174): Rivendell's wall window stays round-headed with honey oak frames until the user says otherwise.

## Validation

Python: tests.test_house_drawers_ratchet, tests.test_elven_dress, tests.test_overlay_check, tests.test_model_stand_ins, tests.test_texture_imports, tests.test_rivendell_parts, tests.test_provenance_store. Smokes of the branch on the rented machine (tests), the ratchet and dress tests (shots), and one capture of room 114372 (town, valley), 101336 (yard), 101335 and 105226 (fronts) with the frame time of the three views on this branch and on main in one job.

Capture rooms: 114372 101336 101335 105226

## Decisions and evidence

- The second shingle tone is a shift of the single texture lookup by a patch (hard edge, no blend), not a second sample; the relief steps run on the fine-ground switch (global `ground_fine`, off on the minimum and laptop presets) within 70 m; the lookup of a farther roof is the plain course texture.
- The `neat` rounding (6042028bc1) is taken back: the red ratchet came from a data/world of an older bake in the worktree (rooms.json.gz 74ddc85a1af7 against 5907c4f38030), not from rounding.
- The window of the wall panel was chosen by the user (ADR 0174, 2026-12-22); the pictures of 2026-12-24 may revise it, which only the user decides.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-25

2026-12-25 fixer: palette d12fed08cf, bake part 7bc59fcb69. Roof shader samples 8 to 6 near, 2 far or low; neat rounding taken back; world refreshed; imports fixed. Rented: ratchet and dress tests green; 12 of 13 smokes green, town_sides_smoke red (17 elven lids over their rooms by 1.96 to 2.13 m: eave + root + LIP of the dress exceeds EAVE + OVER of tests/roof_fit.gd). Capture and gpu_ms against main not obtained (Vulkan device failed, then the main run ended by the 900 s slot cap). Window left: chosen by the user, ADR 0174.
