---
id: "FIX.370"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.370 — Miniature side pieces drawn at the wrong size: CliffSide.land_scale clamps room scale to 0.25-1 (Fornost spikes at 3973 too big; lip rocks and hedges too small)
## Goal and scope

The user, 2026-11-04, on small places: "things are really drawn broken in miniatures. Some are too small, some are too big." Fornost, End of the Old Street 3973: a half-ring of rock spikes 3-4 times the player's height in the street. Evidence: ../storage/borders-p1/triage-look-1.md (2026-11-04, the user's look at bake 3 of feat/borders-p1; land identical to main, so pre-existing).

Where: Miniature spaces, e.g. a-space-in-fornost-1 (52 rooms in about 16x26 units, scale ~0.15-0.2): 3973, 3985.

Wanted: Every piece a miniature draws is at the space's scale: room-frame pieces (lip rocks, hedges, walls) and land-unit reads (CliffSide.land_scale, cliff_side.gd:135, clamps the room scale to 0.25-1, making rim and step pieces 1.3-1.7x too big). One scale path, the clamp gone; a rule test. Unverified by measurement: confirm with one headless world_capture first.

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

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> Not sure about size, but fornost west zone is still broken, should be an instance

Pipeline 2026-12-01 (ticket cleanup): branch fix/batch-d gone (2026-12-01); back to the open pool.

2026-12-02 (Cities session): fixed by two landings, nothing left to code. (1) The clamp: CliffSide.land_scale() is minf(scale, 1.0), no
0.25 floor (src/runtime/ground/cliff_side.gd); the side pieces of a miniature are the bake's at its scale. (2) The user's 2026-11-27 words
("fornost west zone is still broken, should be an instance"): MAPEDIT.1107 made space:a-space-in-fornost-1 (52 rooms, 3933..3985, 116756)
an instance of its own (layout_hand.json, its evidence quotes this ticket), judged at the user's acceptance. To verify: the ruins entered
from 3902 west draw at full size.

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the size part holds (no ring of spikes 3-4 times the player's height at 3973; the boulders and the wattle fence stand at about the player's scale in 3973-close and 3973-side-west), but the user's last words 'fornost west zone is still broken' are seen again: around 3973 the zone stands in a flat untextured olive plane with hard straight seams where the room's grass ends (3973-close left edge, 3973-play-west lower half), the stone ruin west of the street sits alone on that empty plane (3973-play-west, 3973-overview), and the overview shows jagged stair-step dark lines across the plane (left diagonal, top centre) and a black band on its left edge (3973-overview)

Look at: room 3973 and the ruins entered from 3902 west, overview and play height facing west, daylight: the ground between the rooms, the seams and stair-step edges, the ruin standing off the street

Pictures:

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (f43c62c2ad 2026-12-02 Fixes trailer for fix/fornost-gate-765 (FIX.791 rule)); not re-verified by picture.
