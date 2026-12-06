---
id: "PERF.15"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.343"]
owner: "Bake reshaping"
---

# PERF.15 — the floor's shader on the GPU
Depends on: PERF.1 (the load test tour)
## Goal and scope

Hiding the floor's shader (terrain_land) took the laptop's Bree view from 34 ms to 13 ms of GPU time, more than
any model. The user, 2026-11-21: it needs a full-scale Fable review: what each part of the shader costs per pixel, what
can be baked (as the land bake did for the land), what a far or cheap version drops, and the order of the changes.

## Acceptance

- A Fable review of the floor's shader written into this ticket, its decisions recorded as decided by Fable.
- GPU ms of the tour's views before and after each change in the results table.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Bake reshaping, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


storage/perf/laptop-7fps-2026-11-20/NOTES.md step 2b.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Paired with PERF.33 (the user, 2026-11-21)

The review takes PERF.33 in as one of its main answers: the ground's look worked out ahead into a small set of
textures keyed by main ground kind + state (138 keys over the map; 48 cover 95 % of the rooms, ~6 MB of GPU memory at
256 px), drawn with one texture read in a room's middle and a seam band at its sides, accents, desolation and trails as
layers of their own; or per room in play (LandBake's way). The floors (terrain_land) and the land's cover
(world_terrain, cover_ground) draw the same looks, so one answer serves both. Later the same scheme may take cave floors
(rock, wet stone, gravel, dust) once caves get their kit and bake (a cave-systems feature, not filed yet).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
