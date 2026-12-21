# 0510 — Workers started by the board are off; how they run when the user turns them on
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-15 and 2026-12-16   Decided by: the user (0388's window and accounting: Codex; 0405: the coordinator, on the user's "You decide")
Tags: process, sessions, tooling   Tickets: FEAT.620, FEAT.636, FEAT.638, FEAT.646

## Evidence
> Just turn the workers amount to 0, i will provide the sessions. Coordinator lives off board service (2026-12-16, 0399)
> I want to be able to set higher limits. Like 6 workers in parallel total, actually up to 10 (2026-12-16, 0397)
> set default to no limit (2026-12-16, 0389: the five-hour token budget)

## Context
The board could start workers itself. Its ticket governance put routine items in front of the user, who chose to provide the
sessions directly (0399).

## Decision
**In force**
- Managed workers are off: `tools/status.py workers limit 0`, and no ticket is queued to them. The user provides the working
  sessions. The coordinator keeps running as bounded runs launched by the board service. The board stays the place for the
  journal, landings, statistics and project messages (from 0399).

**When the user turns them on again** (`workers limit N`, on the user's word only; from 0399)
- The user sets the parallel limit from 0 to 10, and each account's "Max at once" up to 10; the global limit still applies.
  Sessions do not raise it. Machine limits (Godot slots, memory, `machine.conf`) still govern what workers run (from 0397).
- Account allowances are editable. Count each start, failures included, and each distinct topic in the rolling five hours.
  Check simultaneous workers separately. Manual sessions share the provider quota. Observed external workers count toward the
  global limit. A changed allowance leaves running sessions and the coordinator assignment alone. Missing percentages stay
  unknown. The edit machine's work account stays manual (from 0388).
- No local five-hour token ceiling and no per-run cutoff by default. Reported tokens are still counted. An explicit finite
  budget keeps its reservation before launch and its cutoff. Provider quotas, timeouts and assignment checks stay (from 0389).
- The service starts one isolated CLI per assignment. Only an explicit assignment, or a coordinator selection tied to an active
  request, qualifies. Missing capacity holds work, with one Codex slot allowed on fresh weekly-only telemetry. Interrupted
  work is kept for inspection. Workers get no landing authority (from 0368).
- A Claude worker runs in auto permission mode with Bash. Its limit is the run time, 30 minutes, the same as a Codex worker;
  there is no turn cap. Worker and coordinator runs carry `INDEMMA_WAKE=adapter`, so the hooks never ask them for a waiter.
  They follow every rule of AGENTS.md (from 0405).
- Codex is not started as a worker (0455, 2026-12-22); the Codex clauses above apply only if the user changes that.

## Why
A worker without a shell can only hand back untested edits (0405). The user manages capacity by account, starts and
concurrency (0389).

## Consequences
A session's own cap of workers is separate (0160, now ADR 0507).

## Replaces
- 0388, 0397: carried whole, still suspended by 0399.
- 0389, 0399, 0405: carried whole. Dropped: 0405's list of failed runs and commits.
- 0368: its managed assignments only.

## Sources
ADRs 0368, 0388, 0389, 0397, 0399, 0405, read with 0455.
