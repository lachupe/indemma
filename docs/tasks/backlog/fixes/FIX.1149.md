---
id: "FIX.1149"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0fc5d52c029f 2026-12-15"
closed: "2026-12-16"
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

## Closure on 2026-12-16

0fc5d52c02 replaced retired loader keys with the actual stages. The startup monitor test passed against the full map with the actual space count. The two minimap fixture diagnostics concern separate fixtures.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
