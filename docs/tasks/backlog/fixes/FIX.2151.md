---
id: "FIX.2151"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "101673 n, 5521 w, 14150 w and 117822 n read as their words say, no other side made worse"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "7c6f715720a0 2026-12-29"
landed_work: "8825646e2054"
review: {"reviewer": "independent Opus reviewer (fresh, read only); its three data corrections checked by the lead", "model": "opus", "day": "2026-12-28", "sha": "7c6f715720a0", "verdict": "land", "check": ["test_rises_way.py", "test_landform_facts.py"], "remaining": "after the bake: 16357 falls north and south; 110496 e, 112845 s, 114089 e fall; 101673 n and w rise; 117822 n no drop", "source": "storage/bugfixing-ten-1227/review-2150.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "7c6f715720a0 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: after the bake: 16357 falls north and south; 110496 e, 112845 s, 114089 e fall; 101673 n and w rise; 117822 n no drop; a review of what landed (2 commit(s) with changes after the judged 7c6f715720a0) \u00b7 planned: scenario \u00b7 101673 n, 5521 w, 14150 w and 117822 n read as their words say, no other side made worse"
---

# FIX.2151 — Four walls are still read up or down wrongly by the word rule: 101673 north, 5521 west, 14150 west, 117822 north
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: 101673 north, 5521 west, 14150 west and 117822 north read up or down as their room's words say.

## Acceptance

- The four walls read as their words say, and no other side of the map is made worse; every side that changes is listed with its words.

## Validation

Checks: the word rule's Python test (new cases).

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

## Independent review 2026-12-28 · 7c6f715720a0 · independent Opus reviewer (fresh, read only); its three data corrections checked by the lead

- reviewer: independent Opus reviewer (fresh, read only); its three data corrections checked by the lead
- model: opus
- day: 2026-12-28
- sha: 7c6f715720a0
- verdict: land
- check: test_rises_way.py, test_landform_facts.py
- remaining: after the bake: 16357 falls north and south; 110496 e, 112845 s, 114089 e fall; 101673 n and w rise; 117822 n no drop
- source: storage/bugfixing-ten-1227/review-2150.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Note 2026-12-29

nb10 (00cbffb4b0): the land half was held back, it raised the rim at cave mouth 111495:south to 6.5/2.1; the side-reading half landed. Needs a new cure for the land half.
