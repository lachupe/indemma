---
id: "FIX.2338"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Lamps and columns meet the ceiling in rough-cut rooms"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "19a6d61ecc70 2026-12-30"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "47bb8d75ef25", "verdict": "land", "check": ["ceilings_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-170.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "19a6d61ecc70 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2338 — Lamps hang below and columns stop short of the ceiling in rough-cut cave rooms
## Goal and scope

Request: found 2026-12-29 by the House kit partner by reading (HKP-P4D-1, storage/topics/house-kit-proofread-1229/findings.md); not reported by a player. Cause confirmed in the code by Bugfixing.
Outcome: RoomCeiling.height_over() (src/runtime/rooms/room_ceiling.gd:144) gives the drawn height of a CUT ceiling. Today it knows ROCK, HEWN and VAULT only and returns the flat edge height, while mesh_for() draws CUT with the same rock vault as ROCK.
Counted by the finder, to be measured again: 1,122 rooms with a CUT ceiling, 57 of them with a column, chandelier, lamp or hearth.
Depends on: none
Constraints: client only, no bake expected

## Acceptance

- In a CUT room height_over() equals the drawn ceiling at the same point, for hanging lamps and for columns.
- No thing goes through the ceiling, and rooms of the other kinds do not change.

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

## Independent review 2026-12-29 · d4efbea5450e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: d4efbea5450e
- verdict: hold
- check: ceilings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-169.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec, after review 169 (hold): fix/loading-faults-1229 @ 47bb8d75ef. The 0.33 at 41093 was the check's own fault: the point lies in the stair opening, where the ray met the lid of the shaft. The check leaves openings out and is back at 0.25 for rough-cut, hewn and vaulted ceilings. Rock ceilings are FIX.2349, cave-shell rooms FIX.2350: this ticket claims only rough-cut ceilings that are drawn as such (room 36), so its landing line must not name lamps in shell caves.

## Decisions and evidence

29 Dec, pictures: the column of 105602 (a cave-shell room) reaches the ceiling with the change and did not before (storage/topics/bugfixing-1224b/2338-columns.png).

## Independent review 2026-12-29 · 47bb8d75ef25 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 47bb8d75ef25
- verdict: land
- check: ceilings_smoke
- source: storage/topics/bugfixing-1224b/review-independent-170.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
