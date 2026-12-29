---
id: "FIX.2042"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "119239 north reads as ice in a picture"}
topic_plan: "self"
fast_check: "a red test at the cause"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e54702266c1d 2026-12-29"
landed_work: "e54702266c1d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "d0231fa5c24b", "verdict": "land", "check": ["test_cave_ice_rooms.py"], "remaining": "A gate on the joint branch, the bake (shell and step 8), then a look at 8608, 60219, 119239 and 14962, and test_readings_shipped_plain_run.py again.", "source": "storage/topics/bugfixing-1224b/review-independent-93.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e54702266c1d 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2042 — Ice cave 119239: an ochre patch of other stone over the north door
## Goal and scope

Request: the ice hall 119239 shows an ochre patch of other stone over its north door.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The wall round the door of 119239 north reads as the room's ice, and so in every ice room (list them).
- The pinkish hard-edged floor patches at 8608 south and 60219 north are explained; the same cause is cured here, another gets its own ticket.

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

## What is seen (2026-12-27)

Room 119239 (Hall of Ice), looking north (view 119239:eyes:0): above the door a rough ochre patch of other stone, with hard straight edges against the ice. It was there before FIX.1926 and stands out more now that the ice is blue-grey. Cause not examined. Pictures: storage/bugfix-1226/1926-pics/sheet_values.png, third row. Acceptance: the wall around the door reads as the room's ice in every ice room.

## Also seen (2026-12-27)

Pinkish patches with hard edges on the floor at 8608 (south) and 60219 (north), also clearer against the blue-grey ice. Cause not examined; possibly the same.

## Decisions and evidence

28 Dec: the rust-brown patch on 14962's north wall was a mineral stain: 'encrusted ... by a thin layer of ice' was read as a mineral crust. Cured at fcaf2457bd (14962, 60220, 60814). Before and after pictures accepted. Branch fix/2042-ice-patch-1227 @ d0231fa5c2, for the next bake. Landing gate at 119642c915 red: ruff (fixed in d0231fa5c2, whole gate not rerun) and small_town_smoke 117690, red the same way on the base until the bake. Review 93 asked.

## Independent review 2026-12-28 · d0231fa5c24b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: d0231fa5c24b
- verdict: land
- check: test_cave_ice_rooms.py
- remaining: A gate on the joint branch, the bake (shell and step 8), then a look at 8608, 60219, 119239 and 14962, and test_readings_shipped_plain_run.py again.
- source: storage/topics/bugfixing-1224b/review-independent-93.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
