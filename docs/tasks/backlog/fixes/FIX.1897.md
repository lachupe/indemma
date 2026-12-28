---
id: "FIX.1897"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the test refuses an untagged burning model"}
topic_plan: "self"
fast_check: "props_unlit_drawn_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "77edc3277942 2026-12-27"
landed_work: "81368e9a0b32"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "43abf0edb0c9", "verdict": "land", "check": ["props_unlit_drawn_smoke"], "remaining": "needs a props bake; nothing visible changes today", "source": "storage/topics/bugfixing-1224b/review-independent-55.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "77edc3277942 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1897 — A new burning model can still stand for an unlit lamp: the lit kinds accept untagged models, and the dwarven stone bowl lamp is untagged
## Goal and scope

Outcome: From the review of FIX.1784: the smoke knows burning models by a fixed list of 21 names, so a new untagged fire model is not refused; bmh_stone_bowl_lamp has a painted glow and is untagged (0 drawn unlit today).
Constraints: the cause is cured where it arises, for every place it affects; no room list, no hand row over a rule.

## Acceptance

- A lit kind that lists a model with a painted flame or glow without a state tag is refused by a test, without a list of names in the test.
- An unlit stone bowl lamp does not glow.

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

## Independent review 2026-12-27 · b4b213a6cc2f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b4b213a6cc2f
- verdict: land
- check: props_unlit_drawn_smoke
- remaining: a cold cauldron without the orcish sign, none on the map today
- source: storage/topics/bugfixing-1224b/review-independent-44.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 43abf0edb0c9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 43abf0edb0c9
- verdict: land
- check: props_unlit_drawn_smoke
- remaining: needs a props bake; nothing visible changes today
- source: storage/topics/bugfixing-1224b/review-independent-55.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
