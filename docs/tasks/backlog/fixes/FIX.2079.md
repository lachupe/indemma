---
id: "FIX.2079"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the LineTagger C++ test: rows of a wrapped message join without an empty line"}
topic_plan: "self"
fast_check: "the LineTagger C++ test"
deep_check: "the library's whole test suite"
---

# FIX.2079 — A tell or other speech MUME wraps shows an empty line between its rows
## Goal and scope

Request: the user, 2026-12-27: "Tells in log lead to a newline. FIx this and check output in log in general, for this extra newlines" (second kind found by the audit of FIX.2058)
Cause: indemma-libs, mumetext/src/mumetext/LineTags.cpp, `LineTagger::finish` joins the rows of one message with `\n` though the held text already ends with its own line end, so the text reads `first row\r\n\nsecond row`.
Outcome: the rows of a wrapped message follow each other without an empty line, in the Log and wherever `MMapper.Log.Line` text is shown.

Fact and owner: the joined text of a line: `LineTagger::finish` (indemma-libs)

## Acceptance

- A tell of two and of three rows has no empty line between its rows; every row's words and colours stay.
- An empty line MUME itself sends inside a message stays.
- `plain` (rows joined by a blank) is unchanged.

## Validation

- A C++ test of LineTagger, red before the cure; log_blank_lines_smoke for the client side after the library is taken in.

## Decisions and evidence

- Audit: <storage>/log-blank-lines-1227/AUDIT.md, row 2.

## Handoff / resume

Next action: Sonnet worker on indemma-libs, then the client's pin.
