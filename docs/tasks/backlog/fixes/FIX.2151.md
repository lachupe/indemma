---
id: "FIX.2151"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "101673 n, 5521 w, 14150 w and 117822 n read as their words say, no other side made worse"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing", "Bugfixing Ten 1227", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "db18f0915337 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "6f593549c8ca", "verdict": "land", "check": ["test_terrain_facts_readings.py"], "source": "storage/topics/bugfixing-1224b/review-independent-161.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "db18f0915337 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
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

## Decisions and evidence

2026-12-29, Bugfixing: the land half is restored on fix/2151-2139-readings-1229 @ 3c6de8df4ce184840484c3a2995c66ffe02d3ef0 (16 land facts on 8 room pairs; 14 rooms lose the excepted side). NOT for a bake yet: why the rim at 111495 south rises is not proven; the two rooms (111739, 112136) lie 23 and 11 cells from it. Next: a land run from step 5h with this branch, comparing the mouth's rim right after it is laid and at verify. No test has run on the branch.

## Independent review 2026-12-29 · 85ba41f4797e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 85ba41f4797e
- verdict: hold
- check: test_landform_facts.py
- source: storage/topics/bugfixing-1224b/review-independent-150.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · 9102a07c47da · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 9102a07c47da
- verdict: land
- check: test_terrain_facts_readings.py
- source: storage/topics/bugfixing-1224b/review-independent-155.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: the land trial passed (probe-2151-cure2-1229-1229-130303-2922250: release exit 0, 7y 87 ok, 0 FAIL, 111495 south rim up 0.469 down 0.000), the condition of review 155 is met. Merged on the combined branch with readings_sides.json written again: fix/2151-on-bake-1229 @ 6f593549c8. Not read from the heights: the way 8801-8802.

## Independent review 2026-12-29 · 6f593549c8ca · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 6f593549c8ca
- verdict: land
- check: test_terrain_facts_readings.py
- source: storage/topics/bugfixing-1224b/review-independent-161.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec, land trial of the rule facts (probe/2151-cure2-1229): release exit 0, 0 FAIL, cave-mouth rims 0 over, 111495 south rim up 0.469 / down 0.000. Way 8801-8802: floors 4.81 and 7.79, the land ramps 4.60 to 8.20 with a largest neighbouring step of 0.434; the kept_step note (2.98 over 2.4) is a note, not a failure. Steps after 7y were not run and no pictures were made. In fix/bugfixing-bake-1229p.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
