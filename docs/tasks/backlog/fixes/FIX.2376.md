---
id: "FIX.2376"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The acceptance's click or press acts at once on what the player aimed at"}
topic_plan: "self"
fast_check: "click_views_smoke"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "bff6347e72e5 2026-12-30"
landed_work: "26c881f1725a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "be2a0782b942", "verdict": "land", "check": ["keeper_card_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-179.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "bff6347e72e5 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2376 — People texts and coin pick-up still wait for the five second gate after a press
## Goal and scope

Request: a session, 2026-12-30, from reading the code (details in the notes below).
Outcome: what the player asks for by a press goes out at once, by the rule of ADR 0606.

## Acceptance

- People texts and picking up coins after a press do not wait for the quiet gate; a check red before.
- The first reads of the skills, sheet and spells windows are checked by the same rule, and named here.
- Automatic reads still wait as today.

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

## Found 2026-12-30

text_dialogs.refresh_people and ground_loot.try_coins ask behind the gate although the player pressed; trade_state answers 'Not now: the room is not quiet'. Rule: ADR 0606, a press is never held. Also check the first reads of the skills, sheet and spells windows.

## Independent review 2026-12-30 · be2a0782b942 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: be2a0782b942
- verdict: land
- check: keeper_card_smoke
- source: storage/topics/bugfixing-1224b/review-independent-179.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
