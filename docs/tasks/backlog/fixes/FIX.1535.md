---
id: "FIX.1535"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "FIX.1535, 1533: Tharbad bridge from below, north exit"
requests: ["a88182084c7b6ed78df2493224aa2218"]
verification: {"scenario": "Standing under the deck: seen through in high view and third person, solid in first person, both ways without a step"}
topic_plan: "self"
fast_check: "tests/bank_storey_smoke.gd"
deep_check: "tests/under_bridge_smoke.gd on the real map"
review: {"reviewer": "fresh Opus agent a8bf8c24bd6f178bf", "model": "opus", "day": "2026-12-23", "sha": "c33f8932f281", "verdict": "land", "check": ["bank_storey_smoke"], "source": "storage/topics/stabilize-1223/review-FIX.1535.md", "topic": {}, "recorded_by": "26d77c52-2f2b-4d5e-add6-d10774e65f63"}
implementers: ["26d77c52-2f2b-4d5e-add6-d10774e65f63", "FIX.1535, 1533: Tharbad bridge from below, north exit", "fix-1535-1533 Greyflood bridge"]
stage: "baking"
branch: "fix/1535-ceiling-first-person-1223@c33f8932f281a00a73ece4920e00cfd1e4f35b43"
worktree: "gifted-bohr-e1074d"
stage_note: "package nb1224"
assignment: {"session": "26d77c52-2f2b-4d5e-add6-d10774e65f63", "name": "FIX.1535, 1533: Tharbad bridge from below, north exit", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "gifted-bohr-e1074d", "branch": "fix/1535-ceiling-first-person-1223@c33f8932f281a00a73ece4920e00cfd1e4f35b43", "started": "2026-12-23T21:05:16Z"}
---

# FIX.1535 — Ceiling disappears seen from below in first person at The Greyflood (11593)
## Goal and scope

Request: the user in play, 2026-12-22: "From below, in FPS, the ceiling disappears. It should not"
Outcome: the ceiling stays drawn seen from below in first person.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- the ceiling stays drawn seen from below in first person.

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

## Request

The user in play, 2026-12-22, version 0.3.0, at The Greyflood (11593), verbatim: "From below, in FPS, the ceiling disappears. It should not"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| a88182084c7b6ed78df2493224aa2218 | 11593 | From below, in FPS, the ceiling disappears. It should not | <keep>/finds/request-pictures/a88182084c7b6ed78df2493224aa2218.webp |

Capture rooms: 11593

Done when: the ceiling stays drawn seen from below in first person.

## Note 2026-12-23

Root cause: WallFade.update_bridge() (src/runtime/world/wall_fade.gd) makes every room of the storey over the body's room see-through and never asks for the view regime. In first person transparent_walls is off, but update_bridge() and its over_rooms do not read it; update_cover() in the same file already leaves ViewRegime.EYES alone, and ViewRegime says of EYES 'nothing cut'. The file is held by Performance (perf/idle-scans-1223): the lead is asked where to build.

## Note 2026-12-23

In first person WallFade.over_rooms is empty, so not only the deck but also the roofs, space lids, way-in models and kit walls of the storey overhead stay solid (their fade keys hold over_rooms.hash()). That is wanted: the user's picture shows the houses over the river as glass too. High view and third person are unchanged. Built on perf/idle-scans-1223; lands after or with it.

## Note 2026-12-23

Proof: bank_storey_smoke (view_modes_under_the_deck) passes at 94f266ac16 with under_bridge_smoke and first_person_smoke; with the old wall_fade.gd it fails only in first person (deck solid, its pieces drawn solid, roofs and walls follow). Not covered: the mountain shells of window_roofs.gd (Zirakzigil, Barazinbar, Bundushathur) are still cut open overhead in first person; a code comment records that cut as the user's choice, so it is his to say whether it should hold in first person.

## Independent review 2026-12-23 · 94f266ac16a5 · fresh Opus agent a8bf8c24bd6f178bf

- reviewer: fresh Opus agent a8bf8c24bd6f178bf
- model: opus
- day: 2026-12-23
- sha: 94f266ac16a5
- verdict: land
- check: bank_storey_smoke
- source: storage/topics/stabilize-1223/review-FIX.1535.md
- recorded_by: 26d77c52-2f2b-4d5e-add6-d10774e65f63

## Independent review 2026-12-23 · c33f8932f281 · fresh Opus agent a8bf8c24bd6f178bf

- reviewer: fresh Opus agent a8bf8c24bd6f178bf
- model: opus
- day: 2026-12-23
- sha: c33f8932f281
- verdict: land
- check: bank_storey_smoke
- source: storage/topics/stabilize-1223/review-FIX.1535.md
- recorded_by: 26d77c52-2f2b-4d5e-add6-d10774e65f63
