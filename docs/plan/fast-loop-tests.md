---
status: current
checked: 2026-12-15
---
# Fast-loop tests

[Goal 4](goals.md) targets a minute of worker feedback. The user asked on 2026-12-15 to track
these follow-ups to PERF.119, the one-minute worker gate. The [bake and tooling track](bake-track.md)
covers the wider release process. The linked records own status and evidence.

| Work | Ticket | Next check |
|---|---|---|
| Scratch tests | [FIX.1170](../tasks/backlog/fixes/FIX.1170.md) | Reproduce false alerts using a disposable parent board. Cover direct runs as well as the runner protected by [FIX.1167](../tasks/backlog/fixes/FIX.1167.md). |
| Godot queue | [PERF.120](../tasks/backlog/perf/PERF.120.md) | Identify why compilation waited 156 s in a 225 s gate. Compare equivalent workloads. [FEAT.591](../tasks/backlog/features/FEAT.591.md) proposes separate queues and still needs a design decision. |
| Landing retries | [PERF.80](../tasks/backlog/perf/PERF.80.md) | Plant a failure in a scratch package. Check that the retry runs the failed phase and checks affected by the fix. Change a shared input and confirm wider checks return. |
| Map memory | [PERF.58](../tasks/backlog/perf/PERF.58.md) | Verify peak memory on the current fixtures and complete the outstanding guarded placement check. Account for retired tests. |
| Shared map loading | [PERF.59](../tasks/backlog/perf/PERF.59.md) | Measure whole-tier savings against separate loads. Confirm a mutating test cannot corrupt the next reader's result. |

## Topic acceptance

- Keep simulated failures in disposable stores. A genuine failure must still reach its intended recipient.
- Preserve the distinction between worker feedback and merged landing evidence. A failed check, timeout or missing slot cannot become a pass.
- Compare equivalent work and report actual elapsed time, distinguishing queue waits from execution. Keep memory and thermal protections in force.
- Show that reusing a result or world preserves correctness, including when inputs change or a test mutates state.

Apply each check to the work it covers. Record proof separately for each ticket. Timing observations guide
improvements without making a slow run a correctness failure.
