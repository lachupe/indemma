---
id: "FIX.629"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.629 — White boxes and a floating platform near Weathertop (4724 Cobblestone Road)
## Goal and scope

At 4724 Cobblestone Road white boxes stand at eye level and a platform floats in the wide view. Identify (placeholder side pieces, an ice/snow stand-in, a way piece) and fix the cause by rule.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: world_capture --dump-near round 4724: the white boxes are SideDraw `Side_wall` parts on the north edge either side of
the way into 4725 (the Fallen Inn): side pieces of the bake's `wall` mesh (SPEC town_wall, building_back), which had no model in
SideDraw.MODEL_OF and fell back to StandIns' stacked pale blocks. `wall` now draws the installed stone town-wall module
(urgent_town_wall_stone_module), like every other side mesh with a model; the stand-in stays for a machine without the pack.
The "floating platform" of the wide view is the inn yard instance (space:cobblestone-road) drawn in its own frame over the instance
surround's fog: the design of an instance, not a stray piece.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-b
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: side mesh `wall` -> stone town-wall module
Validation: branch capture of 4724 play and eyes: textured crenellated stone walls
Next action: capture 4724 after landing
Blockers / unverified: <explicit, or none>

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: a1b34fb9d (2026-11-25) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 4724.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: sweep: a1b34fb9d (2026-11-25) names it, nothing reopened; unstaged 12-02 without picture proof
