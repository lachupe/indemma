---
id: "FIX.2175"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the three smokes end at or under the limit"}
topic_plan: "self"
fast_check: "the three named smokes"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "1f62bf01ac0c 2026-12-28"
landed_work: "c8ca8ebea32e"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1f62bf01ac0c", "verdict": "land", "check": ["containers_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-114.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "1f62bf01ac0c 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2175 — Three tests leave more objects behind than allowed on main: containers_smoke 77, placement_contract_smoke 63, portal_icons_smoke 130 (limit 50)
## Goal and scope

Request: found by Bugfixing's gates on 27 and 28 Dec 2026, not reported by a player.
Outcome: what these tests leave behind is freed by its owner; if the running game leaves it too, that is the fault to cure.
Measured on main: containers_smoke "LEAK 77>50" @ 57462a6cf2 (run main-1228-132359-3910598), placement_contract_smoke "LEAK 63>50" @ 6bd69ee953, portal_icons_smoke 130.
Constraints: the limit in tests/run_all.sh is not raised and no exception is added. Client only, no bake.
See FIX.1833 and FIX.1767 (earlier leaks) before starting.

## Acceptance

- Each object left behind is named by class and by the code that made it.
- The three tests end at or under the limit on main's data, with the limit unchanged.
- It is said for each cause whether it also grows while playing (rooms entered and left many times).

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

## Independent review 2026-12-28 · 1f62bf01ac0c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1f62bf01ac0c
- verdict: land
- check: containers_smoke
- source: storage/topics/bugfixing-1224b/review-independent-114.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: plans_late_smoke too leaves 0 objects on fix/bugfixing-nobake-1228h @ 025a286bff, 82 on main.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
