---
status: current
checked: 2026-12-09
---
# Roadmap

Directions in the user's order. Only the user changes the order; skill indemma-roadmap proposes changes with the reason. Each line
links its plan or ticket; the current goals are in [goals.md](goals.md).

## Now (the current goals, the user, 2026-12-02)

In order ([goals.md](goals.md) holds the list of unfinished topics):
1. Stabilize: the root-cause tickets FIX.791-800 (doors, walls, ways, models, terrain, flicker), their tied map edits verified,
   the acceptance page empty. The blocks B1-B11 (docs/tasks/blocks/BLOCKS.md) are folded into these tickets.
2. Finish the unfinished topics, in seven groups (the user, 2026-12-10): caves, walls and miniatures, exits and secrets,
   houses, landmarks and special places, terrain and land, sound; old GPUs and the old kits under the release track.
3. Prepare the release: the release builds and launcher per platform (two public releases out, 2026-12-09), the client's
   config tree, setup and line engine, the Windows check.
4. Fast loop (goal 4): the bake in Python with steps that talk through the store and resume alone (FEAT.586, PERF.79,
   PERF.80), then the land stages (PERF.76-78).
5. Parallel tracks (goals 5-8 in [goals.md](goals.md)): Performance (`room-build-track.md`), UX & UI, Bake reshaping (`bake-track.md`), and Improving visuals ([visuals-track.md](visuals-track.md), FEAT.609-614).

## Next

- Bugfixes with their connected map edits, then the map-edit batches (the user's order, 2026-11-25).
- Apply the gathered finds (examines, looks, exits) as their topics finish (FEAT.406).
- Landmarks (FEAT.137) and performance (the user's 11-03 roadmap).

## Later

- Land cover: ground detail, roads mixed with land, culture floors, whole-field plants (the user, 11-04 and 11-15).
- Lighting overhaul (FEAT.117).
- Room database and room book (FEAT.267, low: "little gain for the bake").

## Done directions (for context)

World scale and the distance dial (FEAT.306, done); Land and skins; ABR caves (FEAT.353, done); the orga reshape (skills,
ADR 0160/0161, 2026-11-28).
