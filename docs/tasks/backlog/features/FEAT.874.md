---
id: "FEAT.874"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "two minutes of play show no automatic command and no answer to one in the Transcript; with the option off both show"}
topic_plan: "self"
fast_check: "console and log settings smokes"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "7020f559fa7f 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "2a4a39e95d3d", "verdict": "land", "check": ["auto_transcript_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-124.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "7020f559fa7f 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.874 — Option, on by default: hide the client's automatic commands and their answers in the Transcript
## Goal and scope

Request: the user, 2026-12-28: "We need an option (on default) to hide the actual auto commands and their responses in transcript."
Today: "Automatic commands in Log" (off) covers the Log only (console_panel.gd log_hides()); write_auto() always adds the "· info (auto: character sheet)" line to the Transcript.
Outcome: one setting in Log & Transcript, on for everyone who never touched it, hides both the note and the answer. Off, both are shown.
Related: FIX.2195 (an answer that leaked), FIX.1970 (the same lines in the Log).

## Acceptance

- On (default): no automatic command and no answer to one in the Transcript, from any source in AutoCommands.SOURCES. What the player types, and its answer, always shows.
- Off: the command and its answer are shown, also for those read quietly.
- Changing it applies at once; the choice is kept over a restart.
- Other players' and the world's lines between are never hidden.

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

28 Dec: built and tested (red then green, worker's rented runs), pictures accepted by Bugfixing (874-sheet-1.png, 875-876-sheet-1.png). It is what the user ordered, so it lands without a further look (the user, 28 Dec: "No time for screenshots and complete proof"). With the reviewer (124).

## Decisions and evidence

Left visible on purpose: answers that come as plain text without marks (account list, look in, ordinary look and get); hiding them by timing could swallow the player's own answer or a world line.

## Independent review 2026-12-28 · 2a4a39e95d3d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 2a4a39e95d3d
- verdict: land
- check: auto_transcript_smoke
- source: storage/topics/bugfixing-1224b/review-independent-124.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
