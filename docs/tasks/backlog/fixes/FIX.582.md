---
id: "FIX.582"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fd8d7110484e 2026-12-04"
asked_user: "2026-12-08 fd8d7110484e 92e84ab4276fa811 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.582 — A block of large tree crowns floats over the hills north-west of the Old Forest (seen from 3185)

## Goal and scope

Found by the coordinator's distance-dial check, 2026-11-20: full-size crowns with no trunks over the hills NW of the Old
Forest, seen from 3185; already in FEAT.295's own pictures (storage/dial-filler/raw-after3/a-3185-low.png).
Pictures on arch: the sibling storage/check294/woods/3185-low.png (top left).

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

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

## Cause and fix (UI Fixes, 2026-12-04, lane 6)

Seen again in the laptop's development picture (storage/wide-1203/lane6/laptop/crowns582-low.png: a block of crowns in the sky at the top
right, from 3185). The cause: MapFiller.pieces_of() lifted every band tree by its seed room's storey (entry[2] * LEVEL_HEIGHT) on top of
the world's ground, which is already the land's height; and ForestBand.settle() opened a cell on the seed's storey only. The tree-top
rooms east of the Old Forest (118067, 118068, 118069, 118070 High in a Tree / Tree Top, 118101 Top of an Enormous Yew; storeys 1 and 2,
FOREST, so seeds of the band) grew a band a storey or two up over the forest rooms of the ground.
Fix (fix/filler-seat-582): the band's trees stand on the land whatever their seed's storey; a cell takes a seed's band only where it is
open on the seed's storey and on the land's (ForestBand.open_for()). tests/forest_filler_smoke.gd: a tree-top seed on storey 1 beside a
ground room; every piece the window draws on the land; no band cell on the ground room; the rule checks read open_for().
Pictures for shots: 3185 low and north-west (the view of the study), and the tree-top rooms 118068, 118101.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture looks north-west over the hills: side-north is blocked by near trees, side-west shows the west horizon at dusk (all trees have trunks), and the top-down views cannot show whether crowns float
Missing view: 3185, low camera (the a-3185-low distance-dial view) facing north-west across the hills north-west of the Old Forest, daylight

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: the hills north-west of the Old Forest are not in view in any picture. 3185 pictures (clear daylight): play-north/play-west/close are top-down on the forest around 3185; side-north and side-west are at eye height but the near oaks block all distance; overview is top-down and cannot show crowns floating. The low NW distance view the last retake asked for was not taken. Note: the brief says 3185 did not change in the landing ('unchanged room' fail rule) - the coordinator may apply that, but the pictures themselves cannot answer the words
Missing view: 3185, daylight, low camera (the a-3185-low distance-dial view, a few metres up, above the near canopy) facing north-west across the hills north-west of the Old Forest, far draw distance, showing whether full-size crowns without trunks float over the hills

Capture rooms: 3185
Capture views: far

## Retake 2026-12-08

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows it (daylight, clear): the hills north-west of the Old Forest are in no picture. 3185-side-north is blocked by the near oaks, 3185-side-west looks due west at eye height (trees there all have trunks, no hills), play-north/play-west/close/overview/far are top-down (far at 300 m shows the forest edge and the land north-west from overhead, where floating crowns cannot be told from standing trees). The low north-west distance view asked by both earlier retakes was not taken again
Missing view: 3185, daylight, camera a few metres above the near canopy facing north-west (yaw 315, a near-level pitch such as orbit:315:0.15:60, not top-down), far draw distance, looking across the hills north-west of the Old Forest (the a-3185-low distance-dial view), so crowns without trunks over the hills would show against the sky
