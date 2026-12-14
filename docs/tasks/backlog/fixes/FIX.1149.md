---
id: "FIX.1149"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Codex"
stage: "gate"
branch: "fix/ux-review-dec14"
---

# FIX.1149 — Exercise the current layout loading steps in the Start-up monitor smoke test

## Goal and scope

Check the current map loading stages and exercise the Start-up details checks further down
startup_monitor_smoke. StartupMonitor.STAGES and BakedMapLoad supply the runtime steps.

## Acceptance

- The synthetic loader reports layout, ground and edges. Opening the view explains all skipped loader steps.
- The real layout count matches the spaces loaded from the baked layout.

## Validation

startup_monitor_smoke with the stored map, including the synthetic monitor and panel checks.

## Decisions and evidence

The old test stopped with invalid dictionary accesses for the retired spaces and seat steps.
Use the loader's actual stage names and compare the reported count to the running app.
