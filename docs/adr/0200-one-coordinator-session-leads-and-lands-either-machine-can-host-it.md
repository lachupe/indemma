# 0200 — One coordinator session leads and lands; either machine can host it
Status: accepted
Date: 2026-12-01   Decided by: the user via the coordinator
Tags: process, landing

## The user's words
> Someone leads, both machines should be capable to do so. Coordinator decides

## Context
ADR 0143 (2026-11-26) made the desktop the controller of bakes and landings and the only baker; the overnight, run-batch and start-session skills said the same. The user moved the coordinator to the laptop for a day, and the audit asked who lands.

## Decision
One coordinator session leads and lands. Either machine can host it; the coordinator decides where it runs. This supersedes the part of ADR 0143 that fixes landing (and the coordinator) to the desktop. The rest of 0143 stands: the heavy calculation (tests, bakes, Godot runs, captures) still runs where the machine settings put it (`tools/machine.sh --show`, TEST_HOST).

## Why
The user's words above.

## Consequences
ADR 0143 is marked superseded in part (its desktop-only landing sentence); skills mume3d-overnight, mume3d-run-batch, mume3d-start-session and docs/COORDINATOR.md say one coordinator lands, on either machine. ADR 0140 (one builder) is unchanged.

## Sources
The user, 2026-12-01, answering the pre-public audit's open questions (given to the arch coordinator); the audit hand-over, section 4.
