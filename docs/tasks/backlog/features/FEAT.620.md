---
id: "FEAT.620"
kind: "feature"
status: "open"
priority: "P1"
area: "tooling"
renamed_from: []
owner: "Coordinator"
branch: "feat/status-service-dec15"
stage: "gate"
prove_by: "test_status_runtime.py,test_status_service.py,test_status_dispatch.py,test_status_page.py,test_status_messages.py,test_session_brief.py"
---

# FEAT.620 — Persistent status service and readable session/topic reporting

## Goal and scope

The user, 2026-12-15, coordinator conversation:

> Ok, review the status board, clean up the design, messages and make sure I get all the important information in readable and clean form.
> I am mostly interested in sessions, topics state, decisions required, issues and report on where sessions stand on the topics.
> Then refactor the status tool, make sure it runs on arch always and session setup knows how to work with it.
> Align with the Streamline project organisation session, it is refactoring our orga docs

Outcome: readable overview and messages, neutral session progress, current topic reports, durable board service,
and service-dispatched short-lived coordinator runs. A refresh-only web server does not fulfill the coordinator target.
Preserve brief, hello, inbox --brief and explicit handoff from FIX.1155. Existing Done / Archive folders remain.
No release publication or live character test. Existing shared image edits stay intact.

Constraints: ADR 0200 (one coordinator), 0212 (one owner), 0306 (event store), 0366 (board transport), 0368 (this design).
Fact and owner: status.event at status_store.append, status.machine_snapshot at status_store.put_machine;
new status.session_state, status.topic_report, status.request_state, status.service_health, status.coordinator_run.

## Acceptance

- Overview shows sessions, current work/next/blockers, topic state, decisions/reviews and issues. Detailed tickets,
  history and tool noise are secondary; each track retains finished tickets in Done / Archive.
- Read acknowledgements never close explicit action requests. A later reply raises its conversation in the list.
- Generic identities and Codex/Claude discovery share one session fold; stale reports become unknown and tool actors
  cannot register as agents. Topic startup shows current progress while retaining its explicit handover.
- Board runs continuously on the integrator under an enabled restarting user service with linger, independently of
  this chat. Health and delayed synchronization are visible. Restart proof uses the actual deployed process.
- Explicit service assignment enables bounded coordinator runs with one lock, durable triggers/results and failure
  reporting. New messages and active landing/queue work are observed without a permanent chat. Other harnesses can
  implement the same stdin command contract. Setup documents takeover and provider-specific wake limitations.

## Validation

Focused modules: test_status_store.py, test_status_board.py, test_status_messages.py, test_status_page.py,
test_status_wake.py, test_session_brief.py, test_status_runtime.py, test_status_service.py, test_status_dispatch.py.
Gate and handover check required. Render the overview at desktop and narrow widths. Deployment checks: HTTP health,
enabled unit, linger, crash/restart, and real installed CLI adapter authentication/invocation.

## Decisions and evidence

ADR 0368 records the user target and owner check. Organisation combined tip landed as 1077bc3bf4; transferred status
runtime, manual and startup ownership. A running foreground board waiter cannot wake an idle Codex Desktop chat.
Service dispatch creates a fresh bounded CLI run instead. Failed dispatch must remain visible and stop repeated attempts.

## Handoff / resume

Updated: 2026-12-15 Europe/Berlin
Implemented: implementation in progress on the named branch.
Validation: nine focused status modules passed, isolated tool-fixture checks passed, Codex CLI authentication probe passed. Desktop and narrow browser checks confirm navigation and fit; duplicate legacy disclosure IDs corrected. Full gate running; deployment not yet verified.
Next action: finish documentation, gate, land and deploy; record actual service and CLI proofs.
Blockers / unverified: deployed service and real CLI adapter not yet verified; shared checkout has unrelated image edits.
