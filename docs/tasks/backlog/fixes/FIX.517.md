---
id: "FIX.517"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.517 — Cave entrances drawn orange everywhere: the mouth pieces skip the rock's colour
## Goal and scope

The user, 2026-11-14 ~19:35, playing main 594d0d6e0: "Fix the orange cave entrances. They are everywhere. We do not have orange
mountains." Owned: src/runtime/rooms/mouth_frame.gd (MouthFrame.tone_of(), muted()), tests/cave_mouths_smoke.gd.

## Acceptance

- Every cave mouth (frame model, its dark, its leaf; the plain frame too) is drawn in the muted rock of its place: the region's rock,
  else the palette's; only a chalk or ice face gives its own pale stone. No tone past MouthFrame.MUTED_MOST (0.2 HSV saturation).

## Validation

cave_mouths_smoke tones_muted() (every face family x every frame model x rock/earth, every region rock and an orange one through
muted()); plain quick_gate, handover_check, test_file_sizes. Captures before/after in storage/orange-caves-2026-11-14/.

## Decisions and evidence

- Cause: MouthFrame.tone_of() coloured the frame model by the face family of the room's side (heights.json `faces`): FACE_TONES
  sandstone (0.66, 0.38, 0.19) is orange, clay (0.47, 0.38, 0.28) tan-brown. The frame textures themselves are grey (saturation
  0.03-0.20) and Palette.as_colour() drops their hue, so the tone was all the colour.
- Census on main (data/world/mouth_seats.json frames, 176): rock 100, clay 48, sandstone 20, chalk 3, bank 1, none 4; so 68 mouths
  warm (20 orange). Sandstone: way_cave_mouth_narrow 6, p1_natural_rock_arch 4, way_cave_mouth_wide 3, opening_rockface_cleft_mouth 2,
  bare 1, one each of overhang_rock, cleft_tall, rock_shoulder, dwarven_tunnel_portal (that one already grey by the dwarven rule).
- Not fixed here (a separate ticket proposed): the land's own sandstone faces (world_terrain.gdshader SAND_ORANGE, EARTH_OCHRE; 2947 room
  sides with family S in heights.json) still draw orange-tan cliff faces beside such mouths (110373 N flanks).

## State (paused 2026-11-14, token budget)

- Done: fix 13646887b (MouthFrame.tone_of() rock of the place, muted()), contract cave_mouths_smoke tones_muted(); before/after captures in storage/orange-caves-2026-11-14/{before,after} (110373 N orange -> grey; 116960 E tan -> grey; 112045, 112767 rock unchanged).
- Gate: plain quick_gate PASSED on 13646887b, test_file_sizes OK; handover_check refused (36 behind main). Merged origin/main (e44f0e2ca, no conflicts); a re-gate (store pull, import, quick_gate, handover_check, sizes) was started on arch, logs storage/orange-caves-2026-11-14/*2.log, result not read.
- Next: read gate2/handover2 logs; if green, stage FIX.517 gate. Bake: no (runtime colour only).

## Re-check 2026-11-25 (Cave systems session, cave batch 1)

On main 2c4b988e9 the mouth at 110373 (rows 110373, 8437 of storage/tmp/cave-all/batch1-before/sheet.png) is drawn in muted grey stone, its leaf grey rock; the orange is the sandstone cliff it sits in, the region's own rock. No code change; to shots.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check (no pictures captured)

Look at: any cave entrance on main: is the mouth piece in the rock's colour?

Pictures:

## Triage 2026-11-30

Verdict a (fixed by another branch): Mouth tone is the rock of the place, landed 13646887b; the record's re-check 2026-11-25 (main 2c4b988e9, batch1 sheet) shows 110373 in muted grey, the remaining orange is the region's own sandstone cliff; the 2026-11-26 verifier fail only says 'needs a room to check (no pictures captured)'. Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-11-30: Mouth tone is the rock of the place, landed 13646887b; the record's re-check 2026-11-25 (main 2c4b988e9, batch1 sheet) shows 110373 in muted grey, the

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: mouth tone landed 13646887b; 11-25 re-check shows 110373 muted grey; stage unstaged 12-02 for lack of evidence
