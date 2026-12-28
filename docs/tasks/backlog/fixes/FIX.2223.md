---
id: "FIX.2223"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Hardening"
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
