---
id: "LEGACY-next-the-map-analysis-and-the-imagery-analysis"
kind: "feature"
status: "done"
priority: "P2"
area: "The architecture refactoring (under way)"
legacy_id: "LEGACY-next-the-map-analysis-and-the-imagery-analysis"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "163-189"
---

# Next: the map analysis and the imagery analysis

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 163–189

- **Next: the map analysis and the imagery analysis** *user, 2026-10-02*. (1) The map analysis: R.5, the room
  reading, every room's text read by a model into structured features (`docs/room-reading.md`; being made run-ready
  by "mume3d performance recheck"). (2) The imagery analysis: T.10, pictures of most of Arda checked by a model for
  anomalies, traced to causes and fixes. The order (the coordinator's recommendation; the user was unsure): first a
  pilot of both on one window, before and after (`archive: tasks/zone-pilot/TASK.md (git tag docs-archive-2026-10-21)`: 20x20 cells of the Trollshaws south of the
  Warrens, 289 rooms, run on the user's other account); then the reading of the whole map, which needs no rendering and feeds
  the pictures' check; the whole-map pictures after R and P.1 settle, since the batching changes the look.
  - **The surroundings as hints for the renderer** *user, 2026-10-02*: "The height though might be interesting ... As a
    hint for renderer". rr-5 keeps a room's own `elevation` apart from what is around it, and records the
    surroundings with their sides: `relief` rises_toward, falls_toward, drop (side), cliff (side, above or below,
    material, height), slope (direction, steepness), blocked (direction, by what), and `position` view and landmark
    (bearing). Use them to shape the land and the backdrop AROUND the room, not the room itself: a cliff wall on the
    named side, a drop or a valley seen below on one side, a hill rising to the north, a far range on a bearing. Feeds
    the relief solve's cues (docs/relief-reading.md section 7, the grid cues) and the cliff look; waits, like the rest
    of the readings, until more results are in.
  - **rr-6: extract as much as a 3D game can use** *user, 2026-10-02*: "We have to add the fields for stuff like fog,
    mist etc. Note things we can really use in a 3d game", and "We need to extract as much data as possible.
    Procedural reading of the data will then be improved step by step." So the reading gathers broadly now, and the
    client's procedural use of each field (fog volumes, particles, positional sound, light, ground cover, water,
    walls) grows later, one field at a time, from data already stored. For rr-6, with the elevation fix (the user
    dislikes rr-5's guessed elevation, 60% of rooms): the sparse rows proposed in
    `archive: tasks/room-reading-run/TASK.md (git tag docs-archive-2026-10-21)` (Progress, 2026-10-02): `ambience.fog`, `ambience.particles`,
    `ambience.sound`, `ambience.wind`, `light.look` (the look only; MMapper's flags decide sun and light), `ground.cover`,
    `water.current` and `water.feature`, `blocked`, `door.look` for hidden doors, `height`, `view`, `prop.sign_text`
    and `forage`. Sound in more depth too: sounds heard only now and then (a distant horn), and what the ground sounds
    like underfoot (gravel, wood, water, snow) for footsteps. The rr-5 rooms read so far (about 4,700) and the
    held batches get the new fields in a second, smaller pass.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
