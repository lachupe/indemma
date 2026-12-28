---
id: "FIX.2079"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "the LineTagger C++ test: rows of a wrapped message join without an empty line"}
topic_plan: "self"
fast_check: "the LineTagger C++ test"
deep_check: "the library's whole test suite"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
landed: "079b2f6a17f6 2026-12-27"
review: {"reviewer": "reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "ab89ac541ebf", "verdict": "land", "check": ["indemma-libs:TestLogRules", "indemma-libs:TestSpeech", "log_blank_lines_smoke"], "remaining": "Communications still shows two rows (follow-up ticket). Lands only after the native library holds indemma-libs b80974a; libs tests branch 88dc843 judged too", "source": "storage/log-blank-lines-1227/review-2079b.md", "topic": {}, "recorded_by": "1cb99d09-4418-5005-b37b-87790bdf2f35", "landed": "079b2f6a17f6 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Communications still shows two rows (follow-up ticket). Lands only after the native library holds indemma-libs b80974a; libs tests branch 88dc843 judged too; a review of what landed (22 commit(s) with changes after the judged ab89ac541ebf)"
track: "Bugfixing"
---

# FIX.2079 — A tell or other speech MUME wraps shows an empty line between its rows
## Goal and scope

Request: the user, 2026-12-27: "Tells in log lead to a newline. FIx this and check output in log in general, for this extra newlines" (second kind found by the audit of FIX.2058)
Cause: indemma-libs, mumetext/src/mumetext/LineTags.cpp, `LineTagger::finish` joins the rows of one message with `\n` though the held text already ends with its own line end, so the text reads `first row\r\n\nsecond row`.
Outcome: a message MUME wraps over several rows is one line, as FIX.1968 (indemma-libs b80974a) builds it; this ticket adds the checks. The first cure (one line end between rows, 0bab1c3) is withdrawn.

Fact and owner: the joined text of a line: `LineTagger::finish` (indemma-libs)

## Acceptance

- A say or tell of two rows, of three rows, and with a blank row inside gives one line in MMapper.Log.Line: words joined by one blank, no line end inside, colours kept.
- No empty line follows it in the Log, the Transcript or Communications.
- `plain` is unchanged.

## Validation

- A C++ test of LineTagger, red before the cure; log_blank_lines_smoke for the client side after the library is taken in.

## Decisions and evidence

- One line, not rows: the user on FIX.1968, 2026-12-26, "output of gandalfs says is broken in several lines in log"; and, as the session "Live session bugs" relays it, 2026-12-27, "Then it should stay one line, without extra line anywhere".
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

## Independent review 2026-12-27 · ab89ac541ebf · reviewer

- reviewer: reviewer
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: ab89ac541ebf
- verdict: land
- check: indemma-libs:TestLogRules, indemma-libs:TestSpeech, log_blank_lines_smoke
- remaining: Communications still shows two rows (follow-up ticket). Lands only after the native library holds indemma-libs b80974a; libs tests branch 88dc843 judged too
- source: storage/log-blank-lines-1227/review-2079b.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35
