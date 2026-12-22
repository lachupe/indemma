---
id: "FIX.326"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.326"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.326 — test_quick_gate's serial-tests verifier test flaky under load (last-whole read before it was written)
## Goal and scope

`tests/test_quick_gate.py` `Verifier.test_the_serial_tests_wait_for_a_quiet_head_and_no_longer_than_the_third` failed
now and then while several gates ran on the desktop ("last-whole names an earlier head than the test's last"; twice on
2026-10-29), green alone. Owned path: `tools/verifier.sh` (the order it writes its state files).

## Acceptance

- The test passes however busy the machine is: what it asserts after the verifier's `last-seen` names a head is
  written before `last-seen`.

## Validation

`python3 -m unittest tests.test_quick_gate.Verifier` (alone, and with the machine loaded); `tools/quick_gate.sh`.

## Decisions and evidence

- Cause: `verifier.sh` wrote `last-seen` first and `last-green`, `last-whole`, `serial-debt` after it. The test (like
  any reader) waits until `last-seen` names the head, then reads `last-whole` at once; on a busy machine it read between
  the two writes and saw the head before.
- Fixed at the source, not by a wait in the test: `last-seen` is the "verified to the end" mark (the loop and the
  status readers key on it), so it is written last.

## Handoff / resume

Updated: 2026-10-29 (laptop agent)
Commit: branch fix/verifier-test-flake
Implemented: verifier.sh writes last-seen after last-green, last-whole and serial-debt.
Validation: see the hand-over in the laptop channel.
Next action: land.
Blockers / unverified: the race was reasoned from the code and the failure text, not reproduced on demand.
Proposed TODO / changelog text: "FIX.326: the verifier writes last-seen last, so a reader never sees a head's
last-seen before its last-whole (a flaky verifier test under load)."

Reconciled 2026-10-31 (arch agent): landed on main in 1acf171c1 (CHANGELOG 6d8d22c06); status set to done.
