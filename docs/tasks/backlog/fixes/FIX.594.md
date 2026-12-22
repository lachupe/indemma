---
id: "FIX.594"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.594 — Verifier red: vertical_entrance_smoke: 5 SCRIPT ERRORs after the spaces are laid out again in place
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

tests/vertical_entrance_smoke.gd map_checks() (line 186-194) lays the spaces out again (set_decks, apply_spaces, apply_elevation) and then reads each vertical space: `Invalid access to property or key of type 'String' on a base object of type 'Dictionary[String, Dictionary]'` (MapCatalogue._field_body), `key 'exit:'` (an empty way), `Out of bounds get index '0'`, `key 'display'`: layout.space(id) comes back empty or without its front room and way. Either re-laying loses spaces (a real bug) or the test's re-lay path is not the loader's any more (then the test must follow the loader, not be deleted). Possibly tied to the drop_no_exits error (FIX.590).

## Acceptance

- vertical_entrance_smoke green with no SCRIPT ERROR.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: none needed (branch fix/verifier-sizes carries only this note)
Implemented: nothing; reproduced on arch at main 52f6d13ec: vertical_entrance_smoke passes with no SCRIPT ERROR (24 checks; 376
spaces entered by a way up or down, 372 meet). The errors the verifier saw at 69ae7bd64 came from the re-lay reading rooms that
drop_no_exits() had edited in place in the shared parse; FIX.590 (147b2466b, after 69ae7bd64) copies the rooms it changes, and the
re-lay is whole again. The test's re-lay path was kept as it is.
Validation: tests/run_all.sh --no-cache vertical_entrance_smoke on arch: green.
Next action: close with FIX.590 once the verifier's next run agrees.
