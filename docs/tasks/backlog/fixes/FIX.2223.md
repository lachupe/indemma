---
id: "FIX.2223"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"test": "exit_lines_smoke run alone leaves 0 objects"}
topic_plan: "self"
fast_check: "exit_lines_smoke"
deep_check: "six direct runs"
closed: "2026-12-29"
superseded_by: "FIX.2175"
---

# FIX.2223 — exit_lines_smoke ends with about 60 leaked RefCounted objects
## Goal and scope

Request: found by the worker on FIX.2211 (exit line error), 28 Dec.
Outcome: exit_lines_smoke frees what it makes, or the client code that keeps it is cured.
Measured: run alone, exit_lines_smoke is marked LEAK 60>50 (rented run 202138-2642926). Main's version of the test leaves the same 60 RefCounted (run 204355-2928541), so it is older than FIX.2211.

## Acceptance

- exit_lines_smoke run alone stays under the leak limit; the limit is not raised.
- It is named whether the test or the client keeps the objects.

## Validation

exit_lines_smoke run alone, with its leak count before and after.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-29

Cured by FIX.2175 (1f62bf01ac), the client's fault and not the test's. The engine leaves one RefCounted with count 0 for every resource a worker task reads from disk; a house draft's worker read part files itself. The 60 have that signature: all plain RefCounted, count 0. Measured 29 Dec on the rented machine, exit_lines_smoke with the cure in: through run_all alone 0 at 1c8cc2bb31, 4baee52b47 and twice at c3dd84469f; started directly, six runs with 0. Before: 60 (runs 202138-2642926, 204355-2928541). The limit was not raised.

## Superseded 2026-12-29 by FIX.2175

the same leak from the same cause, cured by FIX.2175 (1f62bf01ac, on main); measured 0 objects in four runs alone through the runner and six direct ones
