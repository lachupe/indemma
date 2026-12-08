---
id: "FIX.981"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8ae58a572755 2026-12-07"
prove_by: "float_smoke,ground_edges_smoke,test_gate_results.py,test_handover_check.py"
asked_user: "2026-12-08 8ae58a572755 272d46959a627802 the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
---

# FIX.981 — The shared-reds rule compares the test name only: a red that changed its cause under the same name is accepted
## Goal and scope

ADR 0285's rule (tools/gate_results.py accepted(), land.sh quick_gate()) lets a landing gate pass when every red is one main's stored
result also has, compared by TEST NAME. A red that changed its cause under the same name is then accepted. Package nb1207e
(landed 9c186b2af7, 2026-12-07) is the case:

- main's stored red for ground_edges_smoke (main 543db6ff4) was "A room and a footprint stand apart only across a side the bake
  closes" (footprint levels by the game's mean);
- the bake's red was "FAILED CHECK: No seam between open grounds within 2.0: room|foot (1)" ((446, -42, 0) north
  123122|space:the-tunnel-under-trail-end, gap 0.01), a new fault (FIX.971's order: footprint levels read the side letters before
  closed_sides), accepted as "land.sh: ACCEPTED shared red: ground_edges_smoke (main 543db6ff4)".

Compare the failing CHECK lines of the gate record against main's, not only the test name; or, where the lines cannot be compared,
name both (main's line and this gate's) in the accepted line, so a changed cause is never accepted silently.

Owned paths: tools/gate_results.py, tools/quick_gate.sh (the record's failing lines), tools/land.sh, tests/test_gate_results.py.

Fact and owner: none (a landing tool rule, ADR 0285).

## Acceptance

- A gate record carries each red test's failing CHECK lines; accept() takes a red as main's only where main's record has the same
  test with the same failing lines; a red whose lines differ stops the landing, naming both.
- A rule test: the same test name with a different failing line is not accepted.

## Validation

tests/test_gate_results.py; tests/test_handover_check.py.

## Decisions and evidence

- 2026-12-07, the laptop coordinator and the Bake reshaping coordinator: "file the ADR 0285 follow-up as a FIX ticket (P2) ...
  compare the failing CHECK lines of the gate record against main's, or name both"; agreed.

## Handoff / resume

Updated: 2026-12-07
Commit: fix/shared-reds-check-lines
Implemented: tools/gate_results.py keeps each red's failing checks (checks_of(), from the test's log beside results.txt or in its
tests/ and python/ folders) in main's result and the gate record; compare() shares a red only on the same checks and returns the
changed ones; accepted() stops on a changed red naming both. ADR 0290 (amends 0285).
Validation: tests/test_gate_results.py (same test, other check: not shared, stops naming both; same check with other numbers: shared;
an old main record without checks: by name); on gate 510641's logs checks_of() reads float_smoke's and test_quick_gate's checks
Next action: land; the next stored main result carries the checks
Blockers / unverified: main's stored results before this landing carry no checks (compared by name until the next main-put)
