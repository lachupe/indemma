---
id: "FIX.615"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5c5d8727619d 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
