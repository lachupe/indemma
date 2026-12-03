---
id: "FEAT.468"
kind: "feature"
status: "needs-verification"
priority: "P0"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "d775ca3c4097 2026-12-03"
stage: "shots"
branch: "feat/tied-feed-1"
stage_note: "landed 2026-12-03, test-only: python3 tools/verify_tickets.py prove FEAT.468 (no pictures)"
prove_by: "test_fixes_trailer.py,test_landing.py,test_room_changes.py,test_stage_evidence.py,test_tied_feed.py,test_verify_tickets.py"
---

# FEAT.468 — The verification feed, slice 1: tied edits feed themselves from the package's prints; pass or fail only; test-only tickets close on their gate; per-root report
## The user's words

> We haven't fixed anything but the two bugs I accepted?

(2026-12-03, at night.) Evidence: the Fable review of the bugfixes, `<storage>/fable-1203-bugfix-review/REVIEW.md`, findings
F1, F8, F9 and Answers 3 and 4: only a hand-written `Fixes:` trailer staged a ticket for pictures, so of 148 active map
edits tied to the root-cause tickets FIX.791-798 ("Covered by FIX.79x" in their records) only 5 ever reached pictures.

## Goal and scope

Slice 1 = the review's 3.A, 3.C, 3.F and 3.G (3.B, the print of the ask instead of the room, is slice 2), and E prepared.

- A. Tied edits feed themselves. A branch names its root: a `Root: FIX.NNN` trailer, else the record whose `branch:` field
  names the branch; its `Fixes:` tickets are roots too (tools/land_stages.py roots(), the one rule). tools/land_package.sh
  prints the rooms of every active ticket tied to those roots (a body line "Covered by ROOT" or `covered_by:`) before and
  after the package (tools/room_prints.sh, the one print runner); those whose print changed get `landed:` and stage
  `shots` from tools/land_stages.py feed, in one text-only landing after LANDED; unchanged ones stay and are listed. A
  trial bake: tools/room_changes.py trial keeps the prints by ticket; verify_tickets.py apply --trial keeps the verdicts;
  they stand after the landing where the landed print equals the trial's.
- C. Verdicts are pass or fail: "weak", "not judged", "unsure" (as a verdict or in a pass's reason) make a retake: the
  ticket stays at shots with a `## Retake` section naming the missing view (required), never the user. The verifier's
  brief quotes the user's exact words, the request picture, and asks one question: "is what the words ask visible in
  this picture, yes or no, where".
- F. Test-only tickets (no map edit, the record names tests, the branch changed only tests, tools or text) are proven at
  landing from the landing's passed gate record and close (ADR 0222); without it they land with `prove_by:`, capture
  skips them, `verify_tickets.py prove` closes them. Never a room on the page.
- G. The package report per root ticket: tied edits changed / pictured / passed / failed / unchanged (steps.log
  `report:` lines, `<storage>/packages/NAME/feed-report.txt`, `room_changes.py report --package=NAME`).
- E. `python3 tools/room_changes.py backfill w3b w4 w5 [--roots=...] [--print [--fetch]] [--apply]` (tools/feed_backfill.py):
  a dry run by default.

Fact and owner: which tickets a landing stages for pictures: tools/land_stages.py (move() for `Fixes:`, feed() for tied,
both through stage_one()). Not a player-visible fact, so no row in docs/contracts/facts.json.

## Acceptance

- A tied ticket whose print changed is staged shots by the tool; an unchanged one is not; a weak verdict does not reach
  the user; a test-only ticket gets proven and no room; the report counts per root (tests/test_tied_feed.py).

## Validation

tests/test_tied_feed.py, test_room_changes.py, test_fixes_trailer.py, test_stage_evidence.py, test_verify_tickets.py,
test_landing.py; quick gate.

## Handoff / resume

Updated: 2026-12-03
Implemented: slice 1 (A, C, F, G) and E prepared (not run) on feat/tied-feed-1.
Next action: the coordinator lands it, then runs E (a Godot slot) and the next package's feed shows in steps.log.
Blockers / unverified: no package has run the feed yet (needs a package with Godot); E's prints are untested end to end.
