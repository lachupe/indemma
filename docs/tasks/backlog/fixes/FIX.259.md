---
id: "FIX.259"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.259"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.259 — mapedit_request_smoke crashes in the editor's clash code under a full gate, passes alone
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
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

## Evidence (the coordinator, 2026-10-23)

FEAT.83 step 8's gate (branch feat83/8-every-way at 02e4dca5e, desktop, 266 tests): `mapedit_request_smoke` crashed inside
the clash code landed with FEAT.78 (`ops_clashes.gd` / `geometry_editor.gd`, 118934e2e). Alone it passes on main and on the
branch; on main d24c24851 in a five-test gate it passed too. Like FIX.258 (body_scale), it fails only under a full, loaded
gate: find the crash in that gate's log (storage/tmp on the desktop, step 8 session's gate) and fix the order or timing
it depends on.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: tests/mapedit_request_smoke.gd rewritten since (5d454a32eb baked layout); now tier fast
