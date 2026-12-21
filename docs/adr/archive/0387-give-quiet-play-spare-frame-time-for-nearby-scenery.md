# 0387 — Give quiet play spare frame time for nearby scenery
Status: superseded by 0463
Date: 2026-12-16   Decided by: the user
Tags: perf, streaming   Tickets: PERF.112

## Evidence

The user approved the quiet budget proposal on 16 December. Two offline Bree walks
using the laptop preset recorded 1,283 clear arrival frames with a 4 ms allowance.
The previous near target of 12 ms for main-thread work was independent of the selected
30 FPS cap. Several admitted jobs exceeded their entire allowance.

## Decision

After the link and text turn, derive quiet play headroom from the selected frame period
and measured non-streaming work. Allow up to 8 ms while walking and 15 ms while still.
With substantial nearby scenery missing, a stationary player can temporarily spend
up to 20 ms on scenery within a 40 ms frame target. Preserve the selected FPS setting.
Use the preset target when uncapped. Leave offline tools unchanged.

Keep ADR 0364 pressure, uncertainty and gradual recovery, and ADR 0369 queue fairness.
A reservation alone cannot increase the allowance. Stop optional starts when elapsed time
uses the remaining headroom. Report the effective target and catch-up state in play traces.

## Consequences

Quiet catch-up can approach 25 FPS. Actual frame times can be longer. A running operation
cannot be preempted. Separate room work into smaller scheduled pieces and time placement,
node construction and room completion independently. Judge visible completion and input
and text latency together under ADR 0363.
