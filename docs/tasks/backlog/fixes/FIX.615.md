---
id: "FIX.615"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5c5d8727619d 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.615 — 5245 south: a level step with a cut face in place of the walkable scree slope
## Goal and scope

MAPEDIT.690 (5245 south, no exit): the floors of 5245 and 5257 differ 3.2, and the land between them is a gentle walkable slope with a scree course on it; the user: "looks very sloppy and easylly walkable". Decided by Fable, 2026-11-22: the better fix is the land itself, a level step with a cut face along the side (heights / land stage), not pieces. For now a hand side line of rock (data/overlays/sides_hand.json mapedit690-5245-south, fix/walls-2) closes it; drop that line once the land shows the step.

## Acceptance

- 5245 south reads as a step with a cut face, no walkable slope across it; the hand rock line removed.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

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

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at 5245 south the hand line of boulders still closes the side and the ground in front of and behind it reads as one continuous surface, with no level step and no cut face (5245-side-south, 5245-play-south); pictures are at night but the side is lit enough to see the boulders and ground

Look at: 5245 south side, daylight, from the side at eye height across the 5245-5257 boundary

Pictures:
- <storage>/ticket-shots/shots1207-v1/FIX.615/5245-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.615/5245-side-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.615/5245-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.615/5245-close.png

## Retake 2026-12-07

Missing view: the same views in daylight (hour 12.5). The 2026-12-07 pictures were taken at night or dusk (FIX.978), so the verifier judged form only; a fail on form alone is held as a retake until the daylight pictures exist.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: in clear daylight, 5245-side-south (eye height looking south) shows the hand rock line (big grey slabs) still closing the side and, beyond it, the land running on at about the same level as a gentle walkable slope to the tree line; no level step and no cut face. 5245-play-south and 5245-overview show the same: the rock pieces across the south side and open gentle land south of the road, no cut face along the side. 5245-close: the road and the rock line, no step

Pictures:
- <storage>/verify/shots-1207-arch/FIX.615/5245-play-south.png
- <storage>/verify/shots-1207-arch/FIX.615/5245-side-south.png
- <storage>/verify/shots-1207-arch/FIX.615/5245-overview.png
- <storage>/verify/shots-1207-arch/FIX.615/5245-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (5c5d872761 2026-12-03 FIX.615: 5245 south is a hand face line, way down, the cut's height (w); not re-verified by picture.
