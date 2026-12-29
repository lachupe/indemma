---
id: "FIX.2011"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the open side of each of the four rooms follows its words, in pictures"}
topic_plan: "self"
fast_check: "a red test at the rule"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e54702266c1d 2026-12-29"
landed_work: "e54702266c1d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "0d1c77ea61b9", "verdict": "land", "check": ["test_model_inside.py"], "remaining": "The bake; then a look from inside at 2227, 105510, 105511 (doors, windows, people), 106417 and 101639, and small_town_smoke. Two wrong fact texts to correct in the joint branch (docstring of tools/model_doors.py, facts row house.ruin).", "source": "storage/topics/bugfixing-1224b/review-independent-96.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e54702266c1d 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2011 — Holed and half-gone roofs: the four rooms whose house model is the building keep a whole roof, and the open side does not follow the words
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The rooms whose house model is the building itself show their roof as their words say: holed or half gone, not whole.
- The open side of a half-gone roof lies where the words put it; where they name no side, one rule decides it.
- Pictures of the four rooms before and after, from inside and outside.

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

## Evidence

From FIX.1956 (27 Dec), whose rule cuts the ceiling RoomCeiling builds. (1) No such ceiling in 101639 (half: 'the northern part of the roof has fallen down'), 104072 (half: 'The broken walls barely provide enough support for the collapsing roof', names no missing part, so the baked half is doubtful), 2227 (holed: 'Several large holes in the roof'), 707 (holed: 'composed of large branches, wooden plates, and gaping holes'). (2) The open side comes from the room id. 121511 (east missing) happens to be right; 106417 opens east although 'walls to the east and north carry what is left of the ceiling'; 101639 says north. Needs a baked side fact from kit_house.roof_fact, a word rule, a hand value, and left_out() choosing the side in world terms: a bake.

## Decisions and evidence

Corrected on 28 Dec: the premise that four house models keep whole roofs was wrong. Pictures (storage/rented/results/fix-2011-1227-1228-011517-1517533/pics) show 707 and 104072 broken as their words say. 101639 shows the whole west room open, its words name only the northern part: the design has to leave out the north slope (new fact roof_open_side). 2227: the viewer stands inside pale lumps, most likely the model's own rubble; a model may keep its inside only where one can stand in it, else the room gets a built inside with the holed ceiling. 106417 takes the hand value west (its words keep the south, east and north walls).

## Decisions and evidence

28 Dec: pictures accepted (simulated data, not a bake): 101639 keeps the south slope and loses the north one, 101638 whole, 106417 open to the west as its words say. Branch fix/2011-1227 @ 0d1c77ea61 on the laptop's 1227m. Gate red only on small_town_smoke 117690, known until the bake. For the next bake (steps 3r, 3l, 3 and the side steps). Views after it: 2227, 105510, 105511 inside and outside, 101639, 101638, 106417. Review 96 asked.

## Independent review 2026-12-28 · 0d1c77ea61b9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 0d1c77ea61b9
- verdict: land
- check: test_model_inside.py
- remaining: The bake; then a look from inside at 2227, 105510, 105511 (doors, windows, people), 106417 and 101639, and small_town_smoke. Two wrong fact texts to correct in the joint branch (docstring of tools/model_doors.py, facts row house.ruin).
- source: storage/topics/bugfixing-1224b/review-independent-96.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
