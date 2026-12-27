---
id: "FIX.2079"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "1cb99d09-4418-5005-b37b-87790bdf2f35"
verification: {"test": "the LineTagger C++ test: rows of a wrapped message join without an empty line"}
topic_plan: "self"
fast_check: "the LineTagger C++ test"
deep_check: "the library's whole test suite"
review: {"reviewer": "reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "indemma-libs:0bab1c36c9b4", "verdict": "land", "check": ["indemma-libs:TestLogRules", "indemma-libs:TestSpeech"], "remaining": "client pin and log_blank_lines_smoke after the libs are taken in", "source": "<storage>/log-blank-lines-1227/review-2079.md", "topic": {}, "recorded_by": "1cb99d09-4418-5005-b37b-87790bdf2f35"}
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
stage: "handed-over"
branch: "fix/wrapped-speech-1227"
worktree: "indemma-libs-wrapped"
assignment: {"session": "1cb99d09-4418-5005-b37b-87790bdf2f35", "name": "1cb99d09-4418-5005-b37b-87790bdf2f35", "machine": "archalpha", "worktree": "indemma-libs-wrapped", "branch": "fix/wrapped-speech-1227", "started": "2026-12-27T12:52:26Z"}
---

# FIX.2079 — A tell or other speech MUME wraps shows an empty line between its rows
## Goal and scope

Request: the user, 2026-12-27: "Tells in log lead to a newline. FIx this and check output in log in general, for this extra newlines" (second kind found by the audit of FIX.2058)
Cause: indemma-libs, mumetext/src/mumetext/LineTags.cpp, `LineTagger::finish` joins the rows of one message with `\n` though the held text already ends with its own line end, so the text reads `first row\r\n\nsecond row`.
Outcome: the rows of a wrapped message follow each other without an empty line, in the Log and wherever `MMapper.Log.Line` text is shown.

Fact and owner: the joined text of a line: `LineTagger::finish` (indemma-libs)

## Acceptance

- A tell of two and of three rows has no empty line between its rows; every row's words and colours stay.
- The Log keeps leaving out empty rows, inside a message too: the parser gives the tagger no blank row, as before. (Corrected 2026-12-27 by the session: the first wording asked to keep them, against the request.)
- `plain` (rows joined by a blank) is unchanged.

## Validation

- A C++ test of LineTagger, red before the cure; log_blank_lines_smoke for the client side after the library is taken in.

## Decisions and evidence

- Audit: <storage>/log-blank-lines-1227/AUDIT.md, row 2.

## Handoff / resume

Next action: Sonnet worker on indemma-libs, then the client's pin.

## Independent review 2026-12-27 · indemma-libs:0bab1c36c9b4 · reviewer

- reviewer: reviewer
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: indemma-libs:0bab1c36c9b4
- verdict: land
- check: indemma-libs:TestLogRules, indemma-libs:TestSpeech
- remaining: client pin and log_blank_lines_smoke after the libs are taken in
- source: <storage>/log-blank-lines-1227/review-2079.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## The user's word on wrapped messages, 2026-12-27

The user, 2026-12-27: "If Gandalf has spoken a very long like / Gandalf says aaaaaaaa bbbbb zzzzzz / Then it should stay one line, without extra line anywhere - within (between bbbbb and zzzz) or after. And one line is also correct". So a wrapped message is one line, with no line end inside and no empty line after it. The library commit b80974a (FIX.1968) joins the rows; FIX.2079 goes on top of it.
