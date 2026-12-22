---
id: "FIX.1057"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-10"
---

# FIX.1057 — Mouth frames' rock tone is a copy of the land palette's rock colour (MouthFrame.ROCK_TONE)
## Goal and scope

`src/runtime/rooms/mouth_frame.gd` holds `ROCK_TONE` (0.384, 0.384, 0.369), a hand copy of the land palette's `rock_color`
(`bake/land_inputs.py` PALETTE, shipped in `land_inputs.bin`, read by `LandInputsFile.palette`). A change of the palette's rock leaves
the cave mouths' frames in the old grey. `MouthFrame.tone_of()` is called from `cave_mouth.gd` and `portal_icon.gd` with catalogue and
overlay only, no handle on the bake folder's `LandInputsFile`, so reading the palette there means threading the land inputs (or a
palette holder) to those callers: not a small change inside PERF.62 piece A.

Fact and owner: land.palette (bake/land_inputs.py:palette); MouthFrame.ROCK_TONE is a copy of its rock colour.

## Acceptance

- `MouthFrame.tone_of()` takes the region-less rock from the land palette the bake shipped; `ROCK_TONE` deleted.
- A forbid row on land.palette: no colour literal copying the palette's rock in `src/`.

## Validation

tests/cave_mouths_smoke.gd (tones stay within MUTED_MOST) with the palette read from a made-up LandInputsFile.

## Decisions and evidence

Found by PERF.62 worker B4 (2026-12-10) while moving the palette into land_inputs.bin; B5 judged it not a small change (the callers
hold no LandInputsFile).

## Handoff / resume

Updated: 2026-12-10
Commit: feat/land-inputs-baked
Implemented: nothing (record only)
Validation: none
Next action: give tone_of() the palette (LandInputsFile or a shared palette holder set at load), delete ROCK_TONE
Blockers / unverified: none
