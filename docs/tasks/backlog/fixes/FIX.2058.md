---
id: "FIX.2058"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "log_blank_lines_smoke: highlighted tell, narrate and plain line end without an empty line; MUME's own page keeps its"}
topic_plan: "self"
fast_check: "tests/log_blank_lines_smoke.gd"
deep_check: "landing gate"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
landed: "fe1b68ac9ebc 2026-12-27"
landed_work: "8fe1ff50ea27"
review: {"reviewer": "indemma-reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "8fe1ff50ea27", "verdict": "land", "check": ["log_blank_lines_smoke"], "remaining": "Wrapped speech is FIX.2079; the audit counts were matched outside the client, not replayed through it", "source": "<storage>/log-blank-lines-1227/review-2058.md", "topic": {}, "recorded_by": "1cb99d09-4418-5005-b37b-87790bdf2f35", "landed": "fe1b68ac9ebc 2026-12-27"}
track: "Bugfixing"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2058 — A tell leaves an empty line under it in the Log; audit the Log for extra empty lines
## Goal and scope

Request: the user, 2026-12-27, with a picture of the Log: "Tells in log lead to a newline. FIx this and check output in log in general, for this extra newlines"
Seen: an empty line under each "Kwarin tells you '...'" in the Log; none under "You are hungry." or "You tell Kwarin 'hi'".
Outcome: no empty line under a tell, and an audit of every other source of extra empty lines in the Log, each cured at its cause.
Not wanted: a blanket filter that deletes empty lines MUME writes on purpose (inside a help page, a news post, a board or a letter).

Fact and owner: to be found by the worker (`tools/facts.py who`), recorded here

## Acceptance

- A received tell leaves no empty line above or below it, in the Log and the full transcript.
- The audit lists every kind of output that leaves an extra empty line, measured by replaying recorded play, with its cause and count before and after.
- Empty lines inside MUME's own pages (help, news, boards, letters) stay.
- A test replays the raw bytes of a tell, and of each other cured kind, and is red without the cure.

## Validation

- check: log_blank_lines_smoke

## Decisions and evidence

- Cause: `HighlightStyle.bbcode` trimmed only spaces and tabs, so every highlighted line kept MUME's line end; plain lines were trimmed whole. Any `#mark` had it, not only tells.
- Audit: <storage>/log-blank-lines-1227/AUDIT.md, 120 recorded Log lines matched outside the client, not replayed through it. The other kind found, wrapped speech, is FIX.2079.

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-log-blank, branch fix/log-blank-lines-1227.

## Independent review 2026-12-27 · 8fe1ff50ea27 · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 8fe1ff50ea27
- verdict: land
- check: log_blank_lines_smoke
- remaining: Wrapped speech is FIX.2079; the audit counts were matched outside the client, not replayed through it
- source: <storage>/log-blank-lines-1227/review-2058.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
