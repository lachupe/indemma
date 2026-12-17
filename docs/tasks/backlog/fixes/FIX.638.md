---
id: "FIX.638"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.638 — Stray bright lines in the night, dawn and sunrise sky
## Goal and scope

Seen in the showcase mood captures (2026-11-24): thin bright straight lines cross the sky at night, dawn and sunrise (rooms 2434, 3373, 7646; best seen in images 01-04 of keep/showcase/images/moods). They are not stars or clouds. Owned paths: the sky drawing under src/runtime.

## Acceptance

- No straight bright lines in the sky at any hour, weather or season.
- Stars, moon and clouds are kept.

## Validation

Captures at hours 0.0, 5.2, 6.5 at 2434 and 3373, looked at full size. Quick gate.

Named checks: a new test: test_sky_no_straight_lines.py (to be written by the fix: the sky shader draws no straight bright line at any hour, weather or season).

## Decisions and evidence

Found by the coordinator while taking the showcase pictures; not yet traced to code.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: reproduce with the captures above
Blockers / unverified: none

## Capture

Capture rooms: 2434, 3373
Capture views: far
Capture set-up: #hour 0
Capture set-up: #hour 5.2
Capture set-up: #hour 6.5
Look from the south at the sky at night, dawn and sunrise.
