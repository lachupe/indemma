---
id: "FIX.251"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
legacy_id: "FIX.251"
owner: "unassigned"
---

# FIX.251 — offline_avatar_smoke aborts the shared runner's Godot at exit (exit 134)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Found by T3 (2026-10-21): the test passes alone but aborts the shared runner's Godot at exit (exit 134), so it was tiered `map` with a comment. Likely an exit-time free/teardown order issue; see the exit-crash recipe in the workflow/history.

## Acceptance

- `offline_avatar_smoke` passes inside `tests/run_all.sh` (shared runner) without the runner's Godot aborting at exit; then it may move from `map` to `fast` in tests/tiers.txt.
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
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>
