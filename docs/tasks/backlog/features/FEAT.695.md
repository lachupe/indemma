---
id: "FEAT.695"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Settings sends only confirmed current run reports with timings and system settings"}
topic_plan: "self"
fast_check: "run_report_smoke: isolate runs, bound samples and payload, exclude private data"
deep_check: "Exercise the settings action, cancellation, offline queue and Worker validation"
implementers: ["01a29315-33ed-7ed0-974d-c043744e6aee", "Run diagnostics"]
landed: "2b6335fbb2c4 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.695 — Let testers send a performance report about this run from the client
## Goal and scope

The tester can send a current-run performance report to the existing service. See original request and decision below. Respect ADR 0298 privacy constraints.

Fact and owner: FrameBudget supplies current frame metrics, SystemReport supplies system details, FindsShare owns transmission.

## Acceptance

- Settings offers Send report about this run. Confirmation shares only this run’s aggregate timings, slowest frame samples, graphics settings, system and version data. Cancel leaves no record.
- Stay within 16 KiB, exclude names, chat, commands, paths and pictures. Preserve unrelated sharing preferences and handle offline delivery.
- A new run starts empty. Project intake can read the performance report independently of map requests.

## Validation

Run run_report_smoke and check the existing requests Worker contract and intake.

## Original request

Can we add a button to "send report about this run"? Which then picks frames logs, some information about configuration and the system and sends a report?

## Decision 2026-12-20

User: A summary of the entire run plus detailed samples of the slowest frames, using the existing service

## Local verification 2026-12-20

2b6335fbb2. Godot 4.7.2 headless. 13 run report checks, 47 existing sharing checks, 17 Python intake tests passed. Real client confirmation through loopback requests Worker registration and POST to finds.pull returned one 50-frame report, zero pictures or map requests, cleared from Worker after storage. No production upload. Visible layout still needs a look.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
