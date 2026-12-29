---
id: "FIX.2195"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a character unknown at war plays two minutes and the Transcript shows no marked info answer"}
topic_plan: "self"
fast_check: "indemma-libs TestCommandRunner, character_sheet_smoke"
deep_check: "library ctest and landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2195 — The Transcript shows the whole answer of the client's own info read when the war fame has no number (unknown at war)
## Goal and scope

Request: the user, 2026-12-28, with a picture of the Transcript: "Transcript logs info fully. This needs to be fixed".
Outcome: the answer to a marked read of the client's own never reaches the Transcript, and its figures reach the character sheet.
Cause (read in the code, not yet run): indemma-libs mumetext/src/mumetext/MarkedInfo.cpp, parse(): the war fame must match "words (number)". MUME answers "unknown at war" for a character without fame, so parse() returns nothing, append() never closes the answer, QuietCapture releases the lines as other text, and the sheet gets no figures.
Follow-up of FEAT.819 and FEAT.838 (another session's, landed in the library).

## Acceptance

- "unknown at war" (no number) is read as the war fame; the 14 fields of the pictured answer reach the sheet.
- A line that carries the read's own marker is held back from the Transcript even when a field cannot be read; ordinary traffic between its lines still shows. A failed read stays a failed read and is not repeated faster.
- Tests red before the cure: the wrapped two-line answer of the picture, and one with an unreadable field.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Decisions and evidence

28 Dec, cause confirmed by a red test; aa3446b in indemma-libs cures the fame without a number and hides a closed unreadable answer. Added on a report of the session Cockpit tickets: a marker answer that arrives after the read ended still shows; hidden by sent token for about 60 s, on the same branch.

## Decisions and evidence

29 Dec: independent reviews 162, 164 and 165: LAND for the one library branch indemma-libs fix/quiet-rest-1229 @ 0a6c00395f4257df67547957c45dc54a4df58cc0 (library main 59e58cf merged, suite 41 of 41, storage/rented/results/main-1229-165727-3234626). Live check ordered from Live testing (f2b3fbf8ccd2, ae92c168b4ea).

## Decisions and evidence

29 Dec 19:57-20:04, tried live by the Live testing session (client 13cd8ce2c8, library 0a6c00395f, room 117091; board 32cd60ad277b): no automatic info, stat or score in the transcript in 60 s and at login; typed info and stat once and whole, with the war fame line.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
