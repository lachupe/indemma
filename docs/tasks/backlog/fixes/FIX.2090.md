---
id: "FIX.2090"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "effects_strip_smoke passes with its checks unchanged"}
topic_plan: "self"
fast_check: "effects_strip_smoke"
deep_check: "landing gate"
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
landed: "68d554a98aeb 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "f0ac4252beff", "verdict": "land", "check": ["effects_strip_smoke"], "source": "<storage>/reviews-1227/review-hud-reds.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "68d554a98aeb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2090 — effects_strip_smoke: the fullest fight row check at 1280 is red on main
## Goal and scope

Request: found by the landing gate's smokes on 2026-12-27, no request in game
Outcome: At 1280 logical, with every skill and spell cell taken, the fight row is whole and inside the band.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 1280 logical, with every skill and spell cell taken, the fight row is whole and inside the band.
- Each condition is a check of its own, so a failure names itself.

## Validation

- `tests/effects_strip_smoke.gd`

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

## Found 2026-12-27

effects_strip_smoke is red on main 049c22b380 and on the joined client fixes in one check, 'at 1280 logical the fullest fight row ... is whole and inside the band'. The printed row (460, 512 wide) lies inside the band (460, 516 wide), so the width is not what fails: it is another condition of the same check (four skill cells, spell cells equal to the places, the buffer shown, the row's least width, or the line's place over the cells). Which one is not known: the check prints none of them. Skills and spells are both 254 wide. Found beside FIX.2075, whose change does not cause it.

## Independent review 2026-12-27 · f0ac4252beff · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: f0ac4252beff
- verdict: land
- check: effects_strip_smoke
- source: <storage>/reviews-1227/review-hud-reds.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
