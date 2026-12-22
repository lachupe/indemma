---
id: "FIX.1105"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.1126"
closed: "2026-12-21"
---

# FIX.1105 — A goblin in 7829 stands in the stairwell at rest (red since 9e6194950)
## Goal and scope

A goblin of the crowd behind the player in 7829 stood in the stairwell at rest. The same fault as FIX.1126: the same
line of `figures_ground_smoke`, room, figure and height (112.259033203125) on ca67ec5aba. The crowd was laid before its
room's view was there, so no well was known, and it was not laid again when the view came. Fixed on main by 1a16dba29e.

Fact and owner: `figure.spot`, `src/runtime/world/figure_floor.gd:allows`.

## Acceptance

- No figure of the crowd at rest stands in the well of a way up or down, on the map or from the eyes.
- A crowd laid before its room's view is there is laid again, out of the wells, once the room is dressed.
- `figures_ground_smoke` has no "stands stairwell at rest" line for 7829 on the map tier.

## Validation

`tests/crowd_wells_smoke.gd` (FIX.1126's rule test; it takes the place of the mob_rest_off_stairs_smoke.gd named here
before) and `tests/figures_ground_smoke.gd` (map tier). Fighters' places are FIX.1323.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: a goblin in 7829 (behind) stands stairwell at rest, at 112.259033203125

Log: <storage>/tmp/indemma-gate-2266057/main-map/figures_ground_smoke.log. pkg29's landing gate did not run this test.

## Capture

Capture rooms: 7829
Capture set-up: #mobs theory
Look from the south at the stairwell.

## Handoff 2026-12-21

The same fault as FIX.1126: the same figures_ground_smoke line on ca67ec5aba (a goblin in 7829, behind, at 112.259033203125), fixed on main by 1a16dba29e. It closes with FIX.1126. Branch fix/1126-figure-off-stairs-1221 @ f05cddcae4, test only: tests/crowd_wells_smoke.gd, its .uid, tests/tiers.txt. The Python tests passed; no Godot check has run yet. The commands, with the way to show the test red, are in FIX.1126's hand-off note of this date.

## Superseded 2026-12-21 by FIX.1126

Same smoke, same line (a goblin in 7829 stands in the stairwell). Audit 2026-12-21, reviewed by Fable.
