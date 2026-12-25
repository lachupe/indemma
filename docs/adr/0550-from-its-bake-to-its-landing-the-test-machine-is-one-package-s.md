# 0550 — From its bake to its landing the test machine is one package's
Status: accepted
Date: 2026-12-24   Decided by: the user
Tags: landing, bake, process, tooling   Tickets: BAKE.189

## Evidence
The user's plan for the bake, 2026-12-24: tests before the bake run "for candidates, when they enter the candidates list"; "Bake once, fix fast,
resume fast"; after the bake "run all, fix failed, rerun them", then land. It "requires" a "hold" of the machine.

## Context
Packages failed after a long bake on tests that could have run days before, and other sessions' test runs took memory and slots while a failed
package was being repaired, so that a small repair waited for a free machine.

## Decision
- A package with a bake has the test machine from the start of its bake until it has landed (`tools/machine_lease.py`). Every failure and every
  resume keeps it. It ends with the landing, 30 minutes after the last sign of work, with a reboot, or when it is released by hand.
- Meanwhile others' slot jobs and Python runs end at once with 75, neither pass nor failure, and other packages wait. The user's own game is never
  refused or delayed.
- A branch meant for the next bake is put on the candidates' list when it is ready and is tested then (`tools/bake_candidates.py`), several together
  where that is cheaper. The list shows whether the gate was green at exactly that commit. It refuses nothing and starts nothing.
- After the bake only the failed tests are repaired and run again; the bake is resumed, not restarted.

## Why
The bake is the dearest step. What can be known before it is found before it, and a repair after it meets a free machine.

## Consequences
Other sessions test on the rented machine while a package has the lease. A package without a bake never takes it. The queue's own hold for a missing
slot (FIX.1345) is another thing and stays. ADR 0517 (one record, resumed where it stopped) and ADR 0524 (what lands alone) stand.

## Sources
BAKE.189; `docs/manual/landing.md`, "The machine lease" and "Candidates of the next bake".
