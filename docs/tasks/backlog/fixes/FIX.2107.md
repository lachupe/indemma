---
id: "FIX.2107"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Unsent reads end immediately and another client cannot satisfy a read"}
topic_plan: "self"
fast_check: "quiet_read_smoke and shared_input_smoke"
deep_check: "combined client landing gate"
---

# FIX.2107 — End unsent quiet reads immediately and distinguish requests across clients
## Goal and scope

User “Proofreading our network code.” and “Ok, go one, point per point”. Keep the existing core queue under ADR 0520. User “About dynamic weather and sky - don't we have it already? The game controls the dynamic we draw?” Retain existing server-driven weather.

## Acceptance

- Return local refusal without claiming a command, package, purchase or filter was sent.
- End failed quiet reads immediately. Distinguish replies between clients and preserve synchronous replies.
- Pass absent, clear and sheltered weather through the decoder.

## Validation

quiet_read_smoke, shared_input_smoke, weather_smoke, link_transports_smoke and transcript_filter_smoke.

## Decisions and evidence

See storage/readings/indemma-info/protocol-audit.md. Local acceptance cannot prove execution. No new automatic traffic.

## Handoff / resume

Review and gate on fix/link-acceptance-1227.
