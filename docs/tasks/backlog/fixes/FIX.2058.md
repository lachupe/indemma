---
id: "FIX.2058"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2058 — A tell leaves an empty line under it in the Log; audit the Log for extra empty lines
## Goal and scope

Request: the user, 2026-12-27, with a picture of the Log: "Tells in log lead to a newline. FIx this and check output in log in general, for this extra newlines"
Seen: an empty line under each "Kwadir tells you '...'" in the Log; none under "You are hungry." or "You tell Kwadir 'hi'".
Outcome: no empty line under a tell, and an audit of every other source of extra empty lines in the Log, each cured at its cause.
Not wanted: a blanket filter that deletes empty lines MUME writes on purpose (inside a help page, a news post, a board or a letter).

Fact and owner: to be found by the worker (`tools/facts.py who`), recorded here

## Acceptance

- A received tell leaves no empty line above or below it, in the Log and the full transcript.
- The audit lists every kind of output that leaves an extra empty line, measured by replaying recorded play, with its cause and count before and after.
- Empty lines inside MUME's own pages (help, news, boards, letters) stay.
- A test replays the raw bytes of a tell, and of each other cured kind, and is red without the cure.

## Validation

- check: the worker names the smoke it adds or extends, by file name

## Decisions and evidence

- none yet

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-log-blank, branch fix/log-blank-lines-1227.
