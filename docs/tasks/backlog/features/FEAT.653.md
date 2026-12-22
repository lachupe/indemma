---
id: "FEAT.653"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "b58de988e0b8 2026-12-17"
implementers: ["bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
review: {"reviewer": "fresh Sonnet reviewer", "day": "2026-12-17", "sha": "b58de988e0", "verdict": "land", "check": ["test_status_messages.py", "test_status_wake.py"], "source": "<storage>/reviews/claude/feat-board-routing-1217.md, Re-review @ b58de988e0: VERDICT LAND", "landed": "b58de988e0b8 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# FEAT.653 — Board messages reach one session: unique addressing, owner-only ack, broadcasts shown once
## Goal and scope

Request: the user, 2026-12-17: "Please, look into fixing the messaging system. And not just for claude, but for other
possible agents as well." Later: "Yes, please. Go for the board fixes and context improvements." and "We have to avoid
broadcast messages."
Outcome: a board message reaches exactly the session it names; broadcasts are refused except alerts; hooks stop
repeating broadcasts. The rules live in tools/status*.py so every harness follows them. Excluded: push delivery
through the Claude session socket (waiter churn), a new transport.
Depends on: none
Constraints: ADR 0411 (new), ADR 0353 (waiter, no stop with a message unread), ADR 0366 (board is the one channel).

Fact and owner: none; board tooling, no facts.json row.

## Acceptance

- `say --to=NAME` where two live sessions hold NAME is refused and lists both ids; with one holder the message is
  stored with that session's id and shown with the name.
- A message pinned to a session stays unread for it until that session acks; another session's ack does not count.
- A reply to a session's message goes to that session's id.
- `say --to=all` without `--alert` is refused with the note/owner/alert hint; with `--alert` it is stored as an alert.
- The prompt hook shows a broadcast once per session and acks it for that session; directed messages and questions
  stay until acknowledged or answered.
- Roles and machines remain group addresses (a session named like a role does not capture the role).
- The board page applies the same routing.

## Validation

tests/test_status_messages.py, tests/test_status_wake.py, tests/test_status_page.py (board page posting).

## Decisions and evidence

Evidence: storage/coordinator/agent-context-1217/plan.md (measured 2026-12-17: 30 broadcasts, ~23 KB per hook;
two live sessions named mume-bf). Decision: ADR 0411, the user.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch feat/board-routing-1217
Implemented: see Acceptance
Validation: pending
Next action: gate and hand over
Blockers / unverified: none

## Independent review

Reviewer: a fresh Sonnet reviewer, 2026-12-17. Judged SHA: b58de988e0. That is the landed commit. Verdict: LAND, after a HOLD at 3d2b229ede. Original: <storage>/reviews/claude/feat-board-routing-1217.md.

## Independent review 2026-12-17 · b58de988e0 · fresh Sonnet reviewer

- reviewer: fresh Sonnet reviewer
- day: 2026-12-17
- sha: b58de988e0
- verdict: land
- check: test_status_messages.py, test_status_wake.py
- source: <storage>/reviews/claude/feat-board-routing-1217.md, Re-review @ b58de988e0: VERDICT LAND
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
