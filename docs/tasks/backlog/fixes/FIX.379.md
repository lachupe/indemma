---
id: "FIX.379"
kind: "fix"
status: "open"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
---

# FIX.379 — Dam on the Greyflood: up/down and west both lead to water, bridge-and-below heights wrong (MAPEDIT.405)
## Goal and scope

On Top of a Dam 11251 (241,-170) and the rooms east are linked up/down; west leads into water and down also leads to water. Analyse as a dam with water on both sides at different heights (bridge-and-below relation), and the water heights of the river there (FEAT.184).

From the in-game requests MAPEDIT.405 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- The dam stands above the water on both sides; its up/down and west ways reach their rooms at believable heights.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

Named checks: a new test: test_water_held_updown.py (to be written by the fix: two rooms joined up or down keep their step even when water holds both floors; heights.json lists no `water` reason in unmet).

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

Epic: FEAT.272 (exits down and up), 2026-11-17

Finding 2026-12-01 (map-edit worker, branch mapedit/land-200-200-1201): the cause is a rule, not this dam alone. The water's
level holds both rooms' floors, and the height story lets that win over the up/down exit: heights.json `unmet` lists
11251 -> 11252 down, need 3.6, got 0.0, why `water` (both at 0.35; the pool 11250 west at -3.6, while the user says
"This room and western are on one height, eastern room (down one) is below"). Map-wide 11 `water` rows (875, 4332, 6786,
7457, 11251, 12353 (MAPEDIT.772), 16426, 16454, 16473, 21473, 21858). Source: bake/story.py story_finish() why_of() and
the water-held floors it reports; the fix belongs in the water/story solve (a fall between water rooms joined up/down
keeps its step). Needs an Opus rule worker and a bake.

## State 2026-12-17 (old-bugs pass, batch 4): still open, skipped (rule across the water and height solve)

Today's bake (heights.json, landing worktree, 2026-12-17) still lists 11251 -> 11252 down, need 3.6, got 0, why `water`; 12 `water`
rows map-wide (4332, 4950, 6786, 7457, 11251, 12353, 16426, 16454, 16473, 18522, 21473, 21858). The 2026-12-01 finding holds: the
water level holds both floors and wins over the up/down step in the height story (bake/story.py why_of). Needs one rule worker on
the water/story solve and a bake; not a small fix.

## Capture

Capture rooms: 11251, 11252
Look from the west at the dam and the water on both sides; look down at the room below.
