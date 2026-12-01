---
id: "FIX.674"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/lid-fit-11365"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.674 — buildings_smoke lid survey pairs an instance-drawn building with its unlaid map neighbours (12035 Inside the Shed vs 11365)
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

## Request and captured context

The coordinator, 2026-11-27 (from the user): fix the pre-existing red in tests/buildings_smoke.gd (blocks FIX.672): lid_fit at MapRoom_11365: DoorFrame/InlaySlab 3.65, InlayRecess, DoorLeaf, DoorLeafB 1.25 into the lid of building 12035.

## Diagnosis (A3 worker, 2026-11-27)

- survey_clearance() builds each sampled building and the rooms beside it on the map UNLAID (one frame, MMapper's cells). 12035 Inside the Shed is an instance since FEAT.271 wave 1 (layout_hand space:house-12035, Small_Shed outside on 11365's west). Unlaid, it stands west of 11365 and gets a lid at its cell (base 4.55); 11365's west side then draws the door into it as an inlay (leaves 5.9 high, slab 8.7) reaching 3 units into 12035's cell: 3.65 into the lid.
- Laid (LayoutPipeline, as the game): 12035's frame is space:house-12035, 11365 the world's, and 11365 draws no door or inlay pieces at all (a probe of MapRoomView 11365 on the laid map). No lid stands at 12035's map cell. So nothing in the game reaches a lid: the check paired rooms the game never draws together. It entered the sample when the building count changed.
- Not the door's height, not the lid's: the check is wrong. Fix: the unlaid survey leaves out a building with a room an overlay space holds, and a neighbour in a space; lid_fit_checks() checks their lids laid out (as it already does). Coverage stays above the sample floor.

Validation: tools/quick_gate.sh buildings_smoke (with the map) on fix/lid-fit-11365.
Capture rooms: none (a test fix)

## Handoff / resume

Updated: 2026-11-27 (A3 worker), branch fix/lid-fit-11365.
Implemented: survey_clearance() lays the map as the game does (LayoutPipeline.load, not committed) and leaves out every building with a room drawn in a frame of its own, before sampling: 749 of 910 buildings (towns, miniatures, instances; 8946 rooms), the 161 left all sampled; worst now 0.15 short of a lid (105509's door arch).
Validation: tools/quick_gate.sh --map=... buildings_smoke PASSED (gate-lidfit4).
Next action: a follow-up may survey the framed buildings laid (in their frames): today their clearance is unchecked (lid_fit_checks checks only the lids' fit), and the tree-beside sample found none on the world frame.
Blockers / unverified: none.
