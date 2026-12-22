---
id: "PERF.116"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "879ab39480f5 2026-12-15"
closed: "2026-12-16"
---

# PERF.116 — Show recent command and output delays alongside frame and streaming activity in play
## Goal and scope

The user, 2026-12-15, on the need to see stalls while playing (ADR 0363)

> I would even argue, we need adaptive fps react on network throughput, text rendering and actual combat or not detection. If there is no fight, char stands more or less still, allow fps to drop or rather allow render budget to go higher.

Show the recent delays on the existing FPS display. Keep a bounded local release trace for
the play conditions behind them. PERF.112 owns future changes to scheduling.

## Acceptance

- DelayMeter owns input.send_delay and output.show_delay. Measure recent peaks independently
  of the longer series. Preserve arrivals across samples. Separate unknown time from zero.
- FrameBudget logs counts without message bodies. MapExplorer reads ActionFacts and existing
  queues. Distinguish a missing combat signal from a known negative.
- The display respects View → Frame times and the space available. The tooltip keeps the detail.

## Validation

Run input_output_delay_smoke and frame_budget_smoke in the quick gate. Timing targets remain
diagnostic. No live session or performance tour requested for this change.

## Handoff / resume

Updated 2026-12-15 CET. The headless delay smoke passed 26 checks including interval rollover,
privacy, unknown threats and backlog. Real GPU presentation, HUD fit and live traffic remain
unverified. Read docs/current/performance.md for the trace fields and limits.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
