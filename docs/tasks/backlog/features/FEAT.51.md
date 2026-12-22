---
id: "FEAT.51"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.51"
owner: "unassigned"
superseded_by: "FEAT.141"
closed: "2026-12-21"
---

# FEAT.51 — A join pass ahead of runtime: plain compass exits whose rooms do not touch closed by a reviewed tool run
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

- 2026-10-28: the exits study (FEAT.141, package 3 and rule R2: a ROAD, water, RANDOM or through-way exit is
  never closed) reads the same edges; its EdgeWay record (FEAT.142) is where a join pass's result would be read.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

Audit 2026-12-17: still open: the record is an unfilled template (no goal or acceptance written); the join pass was never built (no tool in tools/), and FEAT.141 (exits study, open) reads the same edges. Needs refinement or merge into FEAT.141.

## Superseded 2026-12-21 by FEAT.141

Same edges; this record is an unfilled template. Audit 2026-12-21, reviewed by Fable.
