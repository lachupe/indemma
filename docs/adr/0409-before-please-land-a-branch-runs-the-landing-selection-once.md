# 0409 — Before PLEASE LAND a branch runs the landing selection once
Status: accepted, revised in part by 0436
Date: 2026-12-17   Decided by: the user   Revises in part: 0378
Tags: process, tests, landing   Tickets: FIX.1210

## Decision

The user on 2026-12-17, asked whether every branch should run the landing test selection once before it is handed
over (advice: storage/advice-2026-12-17/landing-and-spool-race.md, change 1):

> Yes

Before PLEASE LAND, the owner runs `tools/quick_gate.sh --landing` once on the branch tip, the selection the landing
gate will run on it, including the integration, architecture and map checks ADR 0378 left to landing. A branch that
wakes the side steps also runs the side preflight. The one-minute plain gate of ADR 0378 stays the feedback loop while
working; the landing run is the hand-over gate, run once, never repeated or re-merged between rounds.

## Consequences

On the night of 2026-12-16/17, 4 of 12 failed package attempts were a branch's own reds that first ran inside a
package; each failed every branch in it. A landing run costs about 6-7 minutes per branch against a 30-60 minute
package cycle. handover_check and the gate guide follow this record. The release bake stays with the coordinator
(ADR 0140); the verifier schedule stays as in ADR 0025.
