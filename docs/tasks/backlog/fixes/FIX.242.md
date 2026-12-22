---
id: "FIX.242"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.242"
owner: "unassigned"
proven: "470966baa114 2026-12-11 waterfront_smoke"
closed: "2026-12-12"
---

# FIX.242 — waterfront_smoke: 4015 keeps its walls passes only from earlier checks' window state
## Goal and scope

`tests/waterfront_smoke.gd`'s check "4015 keeps its walls" fails when room 4015 is built on its own: it shows two
walls. It only passed before because the checks run ahead of it left the window in a state that hid the problem.
Found by the kits-integrate worker (FEAT.3/FEAT.5, 2026-10-17); it fails the same way on base code, without that
branch. Decide whether 4015 really should keep more walls (fix the drawing) or the check's expectation is wrong
(fix the test), and make the check independent of the ones that run before it.

## Acceptance

- The check gives the same result run alone and as part of waterfront_smoke.
- 4015's walls match its waterfront reading (or the check is corrected with the reason recorded).

## Validation

`tools/quick_gate.sh waterfront_smoke`, plus the check run on its own.

## Decisions and evidence

Gate logs: /home/db/mume/storage/kits-integrate-2026-10-17/ and /tmp/indemma-gate-328228.

## Handoff / resume

Next action: reproduce 4015 on its own, then decide drawing vs test.
