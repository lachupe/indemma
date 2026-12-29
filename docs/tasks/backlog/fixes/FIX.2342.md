---
id: "FIX.2342"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Entrances stand the same from any start room"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "5925a4f5e984 2026-12-30"
landed_work: "4f63dac24e6a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "d8241f7c18ea", "verdict": "land", "check": ["start_storey_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-168.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "5925a4f5e984 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2342 — Entrance models stand too high or too low when the game starts in a room above or below the ground storey
## Goal and scope

Request: found 2026-12-29 by the House kit partner by reading (HKP-P4L-2, storage/topics/house-kit-proofread-1229/findings.md); not reported by a player.
Outcome: entrance models, their foot of rock and their place at water are the same whichever room the game started in. ModelFooting mixes world heights (GroundHeight.at_local, LandPoints.ground_through) with window heights, which are shifted by the start room's storey (4.6 m each); only support_house() allows for it.
Depends on: none
Constraints: client only, no bake expected; LandPoints and GroundHeight are shared code and bake inputs: cure the caller side or prove the bake's results equal

## Acceptance

- The same places started from a room at storey 0, one above and one below give the same footings.
- First proven that the start storey really reaches this code in play; if not, the ticket is closed as no fault.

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

## Decisions and evidence

29 Dec: the House kit partner reports the same mix in src/runtime/world/shaft_bottom.gd:142, 151-152, 192-194 (HKP-P4M-1): add_wall() uses world heights, add_ice() window heights, so shaft walls would part from the ice floor where the start storey is not 0. Belongs to this ticket; verify first.

## Independent review 2026-12-29 · d8241f7c18ea · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: d8241f7c18ea
- verdict: land
- check: start_storey_smoke
- source: storage/topics/bugfixing-1224b/review-independent-168.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
