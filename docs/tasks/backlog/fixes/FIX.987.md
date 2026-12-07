---
id: "FIX.987"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.987 — Ladders' tops stored on an older ground: the bake plans the ways' stages before the world bake rewrites the fine ground (float_smoke red since 976cdc6f73)
## Goal and scope

float_smoke has been red on main since 976cdc6f73 (2026-12-04), and still is on d804d216cc: "every drawn end stands on
GroundHeight.at() within 0.1: drawn_off 2: exit|8589|8590 +0.11, exit|111427|111428 -0.73". Both are ground ways drawn as
ladders up a cliff face: Deep Valley 8589 up to Angmarian Trail 8590, and Mountain Pass beneath Two Peaks 111427 down to
Rising Mountain Pass 111428. A ladder's top stands 0.11 above the land there, or 0.73 inside the land (the cliff top rises
behind the face).

Not a drifted check, not the game's drawing: the STORED way's stages (the baked ways the game reads through
RoomLayout.placed_ways()) were computed on an older ground than the one the game loads. Owned paths: the bake's step order
(the ways step against the world bake's fine ground); GroundWays.land_stages() itself is right.

Fact and owner: the ways' stages (src/shared/map/height/ground_ways.gd land_stages(); the bake's ways step writes them).

## Acceptance

- float_smoke's drawn_off is 0 on a fresh bake, with no change to the check or its 0.1 tolerance.
- The ways' stored stages and profiles are computed on the ground the game loads (the last writer of the fine ground runs before
  the ways are planned, or the ways are planned again after it).

## Validation

float_smoke on the bake's world; the probe below again shows stored = recomputed.

## Decisions and evidence

- Probe (arch worker, 2026-12-07, main d804d216cc, a throwaway script; nothing kept): for each way the room ends (edge point,
  meet_floor, end_of) and the profile's two ends stand on the ground (dy 0.000). Only the last stage's top is off:
  - 8589|8590 (ladder up, builder 8589): stored top (7125.754, 109.782, 747.246) dy +0.110; land_stages() again on the loaded
    ground: top (7125.726, 109.670, 747.275) dy 0.000.
  - 111427|111428 (ladder down, builder 111428): stored top (9479.326, 21.906, 1255.564) dy -0.734; again: (9479.326, 22.641,
    1255.564) dy 0.000; GroundWays.plan() run now gives the same.
- land_stages() sets each top as ground.at(top) when it runs, so the stored ground there was 109.78 and 21.91 where the
  loaded one is 109.67 and 22.64: the ground changed after the ways were planned.
- Likely order (storage bake-model/switch/BAKE-CLOCKS-nochange1207.md): the ways are planned in step [6] (Godot: edges on
  land, shell rooms, ways) on step [5]'s land. Step [7], the world bake, then solves, stamps the fine field and writes the
  fine ground again (write_fine). Not checked: which writer in step [7] moved these two cliff tops (the notch, the story,
  frame_land from the 976cdc6f73 merge).
- For the Bake reshaping coordinator: an order decision (the ways after the last fine-ground writer, or a ways pass after
  step [7]), not a test change.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: none (ticket only)
Implemented: nothing; the measurement above.
Validation: float_smoke red on d804d216cc (arch, the two lines above).
Next action: the Bake reshaping coordinator decides where the ways step goes; then a bake and float_smoke.
Blockers / unverified: which step-[7] writer moved the two tops.
