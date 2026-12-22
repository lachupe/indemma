---
name: indemma-channel
disable-model-invocation: true
description: >-
  Use the status board for Indemma session messages, questions, acknowledgements, waiters and handovers across
  machines. Use for PLEASE LAND, LANDED or an incoming request.
---

# Channel

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

1. Check `tools/status.py service status` and `coordinator status`. The enabled coordinator service starts bounded
   invocations when needed; no permanent coordinator chat or waiter is required for that role. Other sessions still
   need their harness wake support or explicit polls. `session --state=STATE --doing="…" --next="…"` reports their work.
   For project messages use the shared board on either machine. Register once at startup. Keep
   `tools/status.py wait` running in the background where a completion wakes the session (Claude timeout 7200000).
   Restart on exit. Without wake support, use `tools/status.py wait --minutes=5` between steps while waiting.
   Never sleep longer than five minutes. Check `tools/status.py inbox --brief` at entry, after waits and before
   stopping. Full `inbox` expands older broadcasts. See docs/manual/status-board.md and ADR 0353.
2. Address one receiver with `tools/status.py say --to=WHO --about=ID "TEXT"`. A handover goes to
   `--request --to=coordinator` with PLEASE LAND, `BRANCH @ SHA` and gate evidence (indemma-gate-and-hand-over).
   Use `--request` for a new actionable request. A read acknowledgement is not completion; use `resolve ID --state=done` after verifying the result. Wait for LANDED. Report readiness or blockers once. Recheck the board if the recipient is unknown.
3. Use `ask --to=WHO --options="recommended|alternative" "QUESTION"`, `answer ID "TEXT"` or
   `reply ID "TEXT"` under `tools/status.py`. Answer closes the question. Acknowledge read messages with
   `tools/status.py ack ID`. Use `tools/status.py answers` for acceptance events. Never acknowledge unseen items.
4. Relay permissions only with the user's exact words, date and source (ADR 0201). Session opinions grant none.
5. Use the board on both machines, including for tool alerts. Check the ticket and job records for the
   actual result. Wait for jobs with `tools/wait_for.sh NAME`. Use the [topic handover](../../../docs/manual/status-board.md#topic-handover)
   for a change of lead. Confirm delivery by reply or acknowledgement. An idle Codex chat may need a new turn.

## Continuation and design checks

When the user decides a board question in a chat or another session, close it at once with
`tools/status.py decided ID "The user, DATE, in WHERE: 'exact words'"`; a relayed answer that leaves the question open
keeps asking the user. After a decision, report pickup or a blocker. Continue independent work while waiting for answers.
At a Design checkpoint compare the original ticket, current decisions and actual change. The worker
and advisor respond separately with `tools/status.py resolve ID --state=done "Evidence and next step"`
if aligned, or `--state=blocked` with the discrepancy. Hold disputed work and report the correction
before resolving it. Acknowledging a message never substitutes for the check. Register as `advisor`
only when assigned to independent review. An involved reviewer must disclose the conflict and seek
another reviewer. Follow [the board manual](../../../docs/manual/status-board.md#continuation-and-design-checks).
