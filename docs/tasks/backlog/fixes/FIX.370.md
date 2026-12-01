---
id: "FIX.370"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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
