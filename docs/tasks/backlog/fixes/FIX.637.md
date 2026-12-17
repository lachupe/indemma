---
id: "FIX.637"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.637 — No twilight: dawn (hour 5.2) and dusk (19.2) look like full night
## Goal and scope

Seen in the showcase captures (2026-11-24, world_capture `--hour=5.2` and `--hour=19.2`, rooms 2434 Bridge over the Water, 3373 Fornost, 7646 Grey Mountains): at dawn and dusk the land is as dark as at midnight. There is no twilight step between night and day: no lit horizon, no low warm light, no blue hour. Owned paths: the sky and sun light code under src/runtime (day/night cycle), not the bake.

## Acceptance

- At hour 5.2 and 19.2 the land is clearly lighter than at 0.0 and darker than at 12.0, with a lit horizon on the sun's side.
- Night (0.0) and noon (12.0) look as before.

## Validation

Captures at 0.0, 5.2, 6.5, 12.0, 19.2 at 2434 and 3373 (tools/verify_capture.sh with VERIFY_FLAGS=--hour=H), compared side by side. Quick gate.

Named checks: a new test: test_twilight_light.py (to be written by the fix: the light at hours 5.2 and 19.2 lies between midnight and noon).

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
Capture set-up: #hour 5.2
Capture set-up: #hour 19.2
Look from the south at the land at dawn and at dusk.
