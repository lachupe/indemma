# 0378 — A one-minute worker gate with broader checks at landing and in the verifier
Status: accepted, revised in part by 0409, 0436
Date: 2026-12-15   Decided by: the user (scope), Codex (selection)
Tags: process, tests, landing   Tickets: PERF.119

## Decision

The user on 2026-12-15

> Implement the one minute quick gate. Narrow down the test selection so a change to a mine cart doesn't trigger 338 python modules. Move the remaining checks to the verifier or landing where they make sense.

Aim for one minute of worker feedback. Select direct checks, overlap independent work and report actual wall
time and slot waits. Never turn a timeout into a pass. Worker evidence authorizes handover only.

The merged landing retains indirect dependencies, integration checks and the input and world phases of ADR 0080.
For numeric prop transforms alone the worker checks the placed geometry and the landing adds world placement,
readers, scans and guards. Distant consumers in the regular Python suite wait for the full verifier.
Other edits in the same diff still have their full landing selection. If the comparison is uncertain, expand it.

## Consequences

The release bake stays with the coordinator (ADR 0140). The verifier schedule stays as in ADR 0025.
A distant regression can surface later. Use the [gate guide](../manual/tests-and-gates.md) to inspect selection
and add a relevant smoke to the worker run. Timing is evidence for tuning selection, never an assertion.
