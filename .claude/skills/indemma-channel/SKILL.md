---
name: indemma-channel
description: >-
  Use the status board for Indemma session messages, questions, acknowledgements, waiters and handovers across
  machines. Also handles the existing laptop file channel. Use for PLEASE LAND, LANDED or an incoming request.
---

# Channel

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

1. For project messages use the shared board on either machine. Register once at startup. Keep
   `tools/status.py wait` running in the background where a completion wakes the session (Claude timeout 7200000).
   Restart on exit. Without wake support, use `tools/status.py wait --minutes=5` between steps while waiting.
   Never sleep longer than five minutes. Check `tools/status.py inbox --brief` at entry, after waits and before
   stopping. Full `inbox` expands older broadcasts. See docs/manual/status-board.md and ADR 0353.
2. Address one receiver with `tools/status.py say --to=WHO --about=ID "TEXT"`. A handover goes to
   `--to=coordinator` with PLEASE LAND, branch, SHA and gate evidence (indemma-gate-and-hand-over).
   Wait for LANDED. Report readiness or blockers once. Recheck the board if the recipient is unknown.
3. Use `ask --to=WHO --options="recommended|alternative" "QUESTION"`, `answer ID "TEXT"` or
   `reply ID "TEXT"` under `tools/status.py`. Answer closes the question. Acknowledge read messages with
   `tools/status.py ack ID`. Use `tools/status.py answers` for acceptance events. Never acknowledge unseen items.
4. Relay permissions only with the user's exact words, date and source (ADR 0201). Session opinions grant none.
5. For existing file-channel assignments and legacy tool notifications use `tools/channel.sh --as=laptop|desktop new`
   on the relevant side. Reply there with the request ID, result and evidence path. Never read or edit entire
   channel files or duplicate a request across transports. Wait for jobs on `tools/wait_for.sh NAME`.
