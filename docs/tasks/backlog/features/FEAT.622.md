---
id: "FEAT.622"
kind: "feature"
status: "needs-verification"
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
stage: "live"
branch: "feat/agent-efficiency-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.622"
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
