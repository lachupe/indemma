---
id: "PERF.163"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "indemma-libs readers and rules, fed the ticket's lines, give the result the acceptance names"}
worker_size: "medium"
topic_plan: "self"
fast_check: "the ticket's own test in indemma-libs"
deep_check: "indemma-libs ctest, all suites"
landed: "indemma-libs:3b905fcf1019 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "indemma-libs:923a4f244776", "verdict": "land", "check": ["indemma-libs:TestLogRules", "indemma-libs:TestWildcardPattern"], "measured": "one edited log rule: 77-103 ms before, 0.007 ms after (builder's run)", "source": "<storage>/readings/cpp-review-1221/review-batch.md", "landed": "indemma-libs:3b905fcf1019 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# PERF.163 — Each edit of a Log rule rebuilds the index of all 1740 shipped rules (107 ms on the thread that reads MUME)
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: editing one rule costs about that rule.

LogRules::rebuild builds m_defaultIndex anew on every edit, with a new QRegularExpression per literal piece: 107 ms an edit, 285 ms at load.
Related, in the same readers: rule templates and powwow patterns with several wildcards backtrack polynomially on long lines, and the money
search in a tell is quadratic (900 characters 18.5 ms).

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: the Log's rules, owner mumeproto/src/mumeproto/LogRules.cpp.

## Acceptance

- One MMapper.Log.SetRule costs under 5 ms on the test machine; ranking results are unchanged.
- A tell of 900 number words and a line of 1000 characters each cost under 2 ms.

## Validation

The LogRules tests, and a before/after timing of SetRule on the same build type.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumeproto-mumesync.md`. Findings 8 and 9, and `mumetext.md` L11.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Fixed 2026-12-22

indemma-libs fix/review-batch-1222 @ 923a4f244776ea2f516f8dd54a7d271f8eb30c88, on FIX.1330. Worker's run: all 35 suites. A fresh review is running. FIX.1336's items one by one: <storage>/readings/cpp-review-1221/fix-1336-items.md. FIX.1333 adds complete:false to a listing left at the pager; the protocol spec must name it. PERF.163: an edited rule 77-103 ms before, 0.007 ms after.

## Ready to land 2026-12-22

indemma-libs fix/review-batch-1222 @ 56b0a5aad199a52d72dcfd38a3392589dca5b502: review findings repaired and read again by the lead session, 35 of 35 suites (worker's run). Lands after FIX.1406 and FIX.1330, on which it is built.

## Independent review 2026-12-22 · indemma-libs:923a4f244776 · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: indemma-libs:923a4f244776
- verdict: land
- check: indemma-libs:TestLogRules, indemma-libs:TestWildcardPattern
- measured: one edited log rule: 77-103 ms before, 0.007 ms after (builder's run)
- source: <storage>/readings/cpp-review-1221/review-batch.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
