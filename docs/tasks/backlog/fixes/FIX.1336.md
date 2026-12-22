---
id: "FIX.1336"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "indemma-libs readers and rules, fed the ticket's lines, give the result the acceptance names"}
worker_size: "medium"
topic_plan: "self"
fast_check: "the ticket's own test in indemma-libs"
deep_check: "indemma-libs ctest, all suites"
landed: "indemma-libs:99bb65052526 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "indemma-libs:923a4f244776", "verdict": "land", "check": ["indemma-libs:TestRoomContents", "indemma-libs:TestCombatLines", "indemma-libs:TestFollowers", "indemma-libs:TestLineEngine", "indemma-libs:TestLogRules", "indemma-libs:TestMumeSync"], "source": "<storage>/readings/cpp-review-1221/review-batch.md", "landed": "indemma-libs:99bb65052526 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1336 — Small faults from the C++ review of the shared libraries
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: each small fault below is fixed or answered here with the reason it stays.

mumeproto and mumesync (`mumeproto-mumesync.md`): 10 the sync drops its candidates above 50; 11 `onStepSent` has no caller, so `onRefused` does
nothing; 12 a weather event can set the clock an hour back; 13 an `off` reaction cancels earlier ones on lines it does not match; 15 the
core's log lines are never drained; 16 one unanswered ping makes later ones count as lost; 17 numbers cast to int before the range check;
18 the pass phrase's wipe clears a copy.
mumetext (`mumetext.md`): L1 an unclosed element keeps growing; L2 smother never listed; L3 one line gives two facts; L4 hunger and thirst
never end on three lines; L6 a new corpse inherits the old one's state; L7 a person's name hides objects; L8 two followers of one name are
one; L9 item wording and timeout; L10 overflow in number words; L12 watched room and letter case; L13 contradicting tables.
Shared with upstream MMapper, so to be offered there and not changed here: MudTelnet::onLoginCredentials puts name and password into JSON
without escaping (`"` or `\` breaks Char.Login); doubled IAC bytes in a subnegotiation pass the size cap.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: none new.

## Acceptance

- Every item is fixed with a test, or closed here with a reason.
- Files byte-identical to upstream MMapper stay so.

## Validation

The indemma-libs suites; one test per fixed item.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumeproto-mumesync.md`. Details, inputs and proposed fixes stand in the two files; their numbers are used here.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Shared with upstream, read last 2026-12-21

Two more for upstream, not changed here (branch-review.md S1, S2). S1: MMapper's TLS socket only warns when MUME's certificate fails its check and then goes on, so a remembered name and password would be sent to whoever answers; the game is not affected, Godot's TLS checks certificate and host name. S2, plausible: the fallback socket deletes a socket inside that socket's own error signal.

## The user's decision 2026-12-21

On S1, MMapper going on after a failed certificate check: "Leave it be." No change and no ticket.

## Fixed 2026-12-22

indemma-libs fix/review-batch-1222 @ 923a4f244776ea2f516f8dd54a7d271f8eb30c88, on FIX.1330. Worker's run: all 35 suites. A fresh review is running. FIX.1336's items one by one: <storage>/readings/cpp-review-1221/fix-1336-items.md. FIX.1333 adds complete:false to a listing left at the pager; the protocol spec must name it. PERF.163: an edited rule 77-103 ms before, 0.007 ms after.

## Ready to land 2026-12-22

indemma-libs fix/review-batch-1222 @ 56b0a5aad199a52d72dcfd38a3392589dca5b502: review findings repaired and read again by the lead session, 35 of 35 suites (worker's run). Lands after FIX.1406 and FIX.1330, on which it is built.

## Independent review 2026-12-22 · indemma-libs:923a4f244776 · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: indemma-libs:923a4f244776
- verdict: land
- check: indemma-libs:TestRoomContents, indemma-libs:TestCombatLines, indemma-libs:TestFollowers, indemma-libs:TestLineEngine, indemma-libs:TestLogRules, indemma-libs:TestMumeSync
- source: <storage>/readings/cpp-review-1221/review-batch.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
