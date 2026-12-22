---
id: "FEAT.620"
kind: "feature"
status: "done"
priority: "P1"
area: "tooling"
renamed_from: []
owner: "unassigned"
landed: "852ba2b1bfd4 2026-12-15"
proven: "109fe22c1752 2026-12-15 test_session_brief.py,test_status_board.py,test_status_dispatch.py,test_status_messages.py,test_status_page.py,test_status_runtime.py,test_status_service.py,test_status_store.py,test_status_wake.py"
closed: "2026-12-15"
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
Implemented: status redesign and bounded dispatcher landed c67f7f0eca. Persistent user service serves the board from
its clean workflow checkout. The unit generator correction landed in d20f00d17f. The gate at 109fe22c1752
passed 172 Python modules and closed the ticket on its declared proof.
Validation: main implementation gate passed 180 Python modules in 312 s, no reds. Focused state, request, identity,
service and dispatch checks passed. Browser navigation, unique IDs, all 37 archive sections and narrow fit passed.
Installed CLI authentication and full-access command probes passed without approvals. Live HTTP health and overview
returned 200; enabled unit and linger=yes verified. Crash probe replaced PID and restored online synchronization.
Evidence: <storage>/coordinator/status-service-deployment.json, status-service-final-gate-dec15 and
coordinator-command-check job records. Systemd parser regression validates generated units including a spaced path.
First dispatch on 2026-12-15 at 11:19:25 UTC followed the explicit service assignment at 11:19:04 UTC.
The online service and coordinator journal reported the same Codex run b815e2df90e3 with triggers
669be3826e91, 8965e0ec1e36 and 9a02281474fd. Board registration recorded coordinator-b815e2df90e3
with adapter wake at 11:19:33 UTC. The session read all three requests and posted progress on the board.
The status-systemd-gate-dec15 and land-status-rollout-dec15 job records confirm the correction and landing.
Next action: use the coordinator journal for the exit result and the board for subsequent work.
Unverified: no reboot performed. The shared checkout retains local image edits.

## Follow-up · 2026-12-15 session landing reports

The user requested “THis data has to be provided by the sessions themself, in a short prepared report form. For me.”
and “May be provide a screenshot, if there is one available etc”. An atlas landing showed only a branch and hash.

The Journal must show the author’s topic, ticket titles, change, effect and remaining work, and a labelled
preview of a selected recorded picture. A combined landing retains each report. A missing report is explicit.
A replaced screenshot, unrelated commit or draft must never be shown as evidence. Verify with
`tests/test_status_reports.py` and the live atlas example on desktop and phone layouts.

### Follow-up on 2026-12-15 — capacity and queue clarity

The user asked to rank Codex, Claude, prclaude and Antigravity for workers and coordinator and to
“Make sure the slots are clear, wait time are clear. If the slot is open or occupied, what is running, for how long.”
Show observed usage and separate role priorities. Hold when no configured profile has headroom.
Separate background watchers, combine launcher and package, show per-slot command and elapsed time,
and avoid guessing ticket ownership from duplicate checkout names. Verify with tests/test_status_providers.py.
