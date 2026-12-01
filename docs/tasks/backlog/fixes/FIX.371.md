---
id: "FIX.371"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.371 — Long climb ways (33 units, Below a Ledge 8551 up to 8563) drawn as a spiky cliff with a stair: needs a believable ramp or switchback
## Goal and scope

The user, 2026-11-04: Below a Ledge 8551 "totally broken", "the up exit is totally unbelievable": a tall cliff of sharp triangular rock fins with a stair. Evidence: ../storage/borders-p1/triage-look-1.md (2026-11-04, the user's look at bake 3 of feat/borders-p1; land identical to main, so pre-existing).

Where: 8551 Below a Ledge (floor 100.74) and 8563 Dark Valley (67.67), one cell, a climb way of 33 units; faces nR1eC3sR3wR3; relief_land.py round-4 fins.

Wanted: A climb way spanning more than about 8 units between floors gets a believable ramp or switchback over at least 3 cells, the land eased to it, the face height capped and no fins on the climb's cells. A rule for all long climbs, not this pair. The Dark Valley's dip itself is fine (the user).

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

Epic: FEAT.272 (exits down and up), 2026-11-17
