---
id: "FIX.2150"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No closed side goes against an answer of the sides reading, counted over the map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "7c6f715720a0 2026-12-29"
landed_work: "8825646e2054"
review: {"reviewer": "independent Opus reviewer (fresh, read only); its three data corrections checked by the lead", "model": "opus", "day": "2026-12-28", "sha": "7c6f715720a0", "verdict": "land", "check": ["test_rises_way.py", "test_landform_facts.py"], "remaining": "after the bake: 16357 falls north and south; 110496 e, 112845 s, 114089 e fall; 101673 n and w rise; 117822 n no drop", "source": "storage/bugfixing-ten-1227/review-2150.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "7c6f715720a0 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2150 — Side facts from a reading's rises rows never ask the sides reading: five closed sides go against it
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: an up or down fact taken from a reading's rises rows never goes against an answer of the sides reading (as FIX.1940 rules elsewhere).

## Acceptance

- No closed side goes against an answer of the sides reading, counted over the map; the named ones include 12739 north and 16357 north.

## Validation

Checks: tests.test_side_facts (new cases).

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

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
