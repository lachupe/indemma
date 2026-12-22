---
id: "FEAT.622"
kind: "feature"
status: "done"
priority: "P1"
area: "tools"
owner: "unassigned"
verification: {"test": "All named reporting and compatibility checks pass"}
topic_plan: "self"
fast_check: "Run test_agent_efficiency.py with synthetic rollouts and stage events."
deep_check: "Compare local daily usage to independent counter sums, inspect outcome transitions on main and exercise the HTTP report."
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "849ffc96b7fa 2026-12-15"
proven: "f69313075b07 2026-12-15 test_agent_cost.py,test_agent_efficiency.py"
proof_landing: "849ffc96b7fa 2026-12-15"
review: {"reviewer": "01a27a58-48b1-7e30-a4f7-4aa5fa7e1f3d", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "9e08cd5a1a07e2acdb271bd6900b674fbfa995c2de2a5b3fe971778aefd101f4", "topic": {}, "checks": {"ticket-1": ["pass", "CLI text and JSON reported the interval, usage including cache, 38 compactions and 139 completed turns. test_agent_efficiency excluded other projects, copied parent history and duplicate token counts."], "ticket-2": ["pass", "test_agent_efficiency left overlapping, incomplete and branchless windows unassigned and excluded private content. For the 24h ending 15 Dec 15:36:45 UTC only 4.4% matched a ticket, leaving 1,181,646,591 tokens unassigned."], "ticket-3": ["pass", "First-parent diff at 897a0dbfba confirmed four distinct closures, none from user stage. The 24h period averaged 309,003,395 local tokens per completion. Delivery fixtures separated reopening, failed gates and verification returns. Individual billing is unknown."], "ticket-4": ["pass", "After deploy-board1215c the deployed /efficiency page returned four closures on 012fa477f5 at 15:52:38 UTC. The live link also worked on a temporary port. test_agent_efficiency confirmed no scan on ordinary refresh. All nine Claude report tests passed."], "fast_check": ["pass", "All nine test_agent_efficiency checks passed, including synthetic rollouts, stage intervals, copied history and missing counters."], "deep_check": ["pass", "For the 24h ending 15 Dec 15:36:45 UTC a separate sum of last request counters matched input 1,233,600,178 including 1,219,085,632 cached and output 2,413,403. First-parent transitions at 897a0dbfba and a real HTTP report confirmed four closures."], "test": ["pass", "land_stages.gate_proof confirmed f69313075b07 covered 849ffc96b7fa and both named suites. Independent rerun passed all 18 tests."], "regression": ["pass", "The status_page handler invokes the report only on request, escapes its output and keeps the static page unchanged. test_status_page and test_agent_cost passed. agent_efficiency.summary labels the ratio as a period average including unfinished work."]}}
closed: "2026-12-15"
---

# FEAT.622 — Measure Codex usage and ticket outcomes

## Goal and scope

User, 2026-12-15, “continue with the next topic?” following the development assessment and verification work.
Measure token use, time, cost per completed ticket and rework. First scope is local Codex usage, the shared
board and main. Keep the existing Claude report. ADRs 0160, 0365 and 0368 apply. No new service, bill estimates,
automatic verdicts or change to the ticket workflow. The report reads existing facts and owns no player state.

## Acceptance

- CLI text and JSON show the time window, measured local Codex input, cache, output, compactions and completed turn time. Exclude unrelated projects and repeated counts.
- Attribute usage only inside unique recorded fixing-to-gate windows. Show unknown coverage explicitly. Never split batches arbitrarily or expose transcript text.
- Compare usage with distinct tickets reaching done on main. Separate closures from user-stage completions, reopenings and failed checks. Show the period ratio as a throughput measure with missing data and zero denominators handled.
- Offer the daily report on demand from the live board. Normal refresh and the existing Claude report stay independent of usage scans.

## Validation

test_agent_efficiency.py and test_agent_cost.py

## Decisions and evidence

Use metadata and first-parent history. Exclude unobservable human intervention and unrecorded wait causes.
No billing data is available. Report token volumes and elapsed time, excluding monetary estimates.

## Handoff / resume

Updated 2026-12-15 16:03 CET, branch feat/agent-efficiency-dec15. The live board opens the report on demand.
The CLI accepts a duration or date and can emit JSON. No changes to the status service or Claude reporting.
91 focused tests passed including HTTP access, pre-window moves, forked history, missing branch and counter gaps.
The 24-hour sample ending 15:03:03 UTC matched the independent sum of individual request counters including cache.
Four completions confirmed by first-parent status changes at main 0d93293147. Only about 4% of local tokens matched
a single recorded ticket interval. Preserve this caveat when comparing periods. No per-ticket billing conclusion.
Next action is coordinator integration with the new review flow, independent closing review and board deployment.

## Independent review 2026-12-15 · 849ffc96b7fa 2026-12-15 · gpt-6.3-astra · 01a27a58-48b1-7e30-a4f7-4aa5fa7e1f3d

- ticket-1 pass · CLI text and JSON reported the interval, usage including cache, 38 compactions and 139 completed turns. test_agent_efficiency excluded other projects, copied parent history and duplicate token counts.
- ticket-2 pass · test_agent_efficiency left overlapping, incomplete and branchless windows unassigned and excluded private content. For the 24h ending 15 Dec 15:36:45 UTC only 4.4% matched a ticket, leaving 1,181,646,591 tokens unassigned.
- ticket-3 pass · First-parent diff at 897a0dbfba confirmed four distinct closures, none from user stage. The 24h period averaged 309,003,395 local tokens per completion. Delivery fixtures separated reopening, failed gates and verification returns. Individual billing is unknown.
- ticket-4 pass · After deploy-board1215c the deployed /efficiency page returned four closures on 012fa477f5 at 15:52:38 UTC. The live link also worked on a temporary port. test_agent_efficiency confirmed no scan on ordinary refresh. All nine Claude report tests passed.
- fast_check pass · All nine test_agent_efficiency checks passed, including synthetic rollouts, stage intervals, copied history and missing counters.
- deep_check pass · For the 24h ending 15 Dec 15:36:45 UTC a separate sum of last request counters matched input 1,233,600,178 including 1,219,085,632 cached and output 2,413,403. First-parent transitions at 897a0dbfba and a real HTTP report confirmed four closures.
- test pass · land_stages.gate_proof confirmed f69313075b07 covered 849ffc96b7fa and both named suites. Independent rerun passed all 18 tests.
- regression pass · The status_page handler invokes the report only on request, escapes its output and keeps the static page unchanged. test_status_page and test_agent_cost passed. agent_efficiency.summary labels the ratio as a period average including unfinished work.
