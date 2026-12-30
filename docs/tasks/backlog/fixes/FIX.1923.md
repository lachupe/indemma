---
id: "FIX.1923"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "cave walls at 8610, 118598, 109840 and 9397 show no streaks from close by"}
topic_plan: "self"
fast_check: "pictures before and after"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "97e5c994e065", "verdict": "land", "check": ["test_rock_parallax.py"], "source": "storage/topics/bugfixing-1224b/review-independent-174.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-1923"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1923", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:54Z"}
---

# FIX.1923 — Cave rock looks smeared and full of black flecks (all caves)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Cave walls at 8610, 118598, 109840 and 9397 show no smeared streaks from close by, before and after pictures.
- The frame time does not get worse.

Capture rooms: 8610, 118598, 109840, 9397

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

## Cause (study of 2026-12-26)

Smears: src/shared/world/shaders/rock_parallax.gdshaderinc, three times: the blend between two march steps is multiplied by -1 and so always clamped to 0; the ray lands on the step before the hit. Sign checked by hand in the code. Gradients and one march for all three projections add to it. Flecks: cave_shell_top.gdshader and rock_mass.gdshader bend the normal by the picture's height without a limit (up to 46 degrees), so grains turn away from the lantern: 91 % of the fleck pixels of 8610 lie there, none without bump. 3,253 of 3,708 cave rooms. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Flecks fixed, streaks not yet

fix/1923-rock-look-1226 @ 59238d0cb9: the parallax hit is computed right and no normal is turned away from the light. Pictures of six views: black flecks gone in all four caves, outdoor and stone walls unchanged. Left: streaked bands on steep ledges (8610), likely because the projection follows the smoothed normal instead of the true surface; round 2 running. Frame time not measured.

## Streaks fixed

fix/1923-rock-look-1226 @ f32cdb83cf: the streaks came from the depth effect folding where the smoothed normal swings over a narrow ledge; it now fades there, and no projection the true surface stands edge-on to is read. Looked at: six views and three 2x crops. Left: faint seams only at 2x, a few ribs on one ledge. Frame time still not measured (shared machine, readings 0.8 to 3.5 ms). Needs review and the landing gate.

## Frame time

Room 8610, first person, RTX 5070 Ti, shared machine, two runs per version. GPU ms sits on three levels (about 0.8, 1.7, 3.4) for every version, probably the card's clock; the clock column in gpu.csv is empty, so not proven. On the same level: main 0.78-0.81 against f32cdb83cf 0.82-0.85, and main 3.49-3.56 against 3.39-3.46. No clear cost in this one view; weak cards and other views not measured.

## In main 2026-12-27

f32cdb83cf is in origin/main (through the orc-land branch). Checked by Bugfixing laptop from git only, no picture looked at. Needs a look before it is closed.

## Note 2026-12-27

Looked at 27 Dec on main 049c22b380 (9225, 9362, 8610, 9397, 9317, first person): black flecks are gone, streaks are NOT: the rock is drawn out in curved streaks that follow its bends, furniture beside it is sharp. Not closed. Measured: the depth itself stretches the stone pictures hardly at all (under 6 % of the points more than twice, flat wall), so the bend of the smoothed normal is suspected; three variants of the same views are being photographed on probe/rock-smear-1923-1227. Pictures: storage/rented/results/probe-cave-mouths-today-1227-1227-125337-3811010/shots.

## Note 2026-12-27

Moved to the laptop. Three variants of the depth effect are being photographed (job cave-pictures-1227, folders new, none, early); they decide the cause.

## Note 2026-12-27

2026-12-27: pictures of 8610 with the depth effect off, fading early and as is show the same streaks, so the depth effect is not the cause of what is left. Rooms 9225, 9317, 9362, 9397 much cleaner. Study started.

## Note 2026-12-27

2026-12-27: cause of the streaks that are left, by study (no game run): the stone picture is too coarse near the camera (1024 texels over 13 units, a texel 2.7 to 6.4 pixels long in 8610, 8606, 118598, 109840) and slanted rock draws each texel into a dash. A model of the baked mesh without depth effect, bump, light or screen effects shows the same streaks. Proposed, not built: cave_shell_top.gdshader stone_read() and stone_tilt() read the same stone again about 4.3 times finer, only where it is enlarged; in the model streaks fall from 1.85 to 1.43-1.50, not to none. 6 to 12 more texture reads a pixel near the camera, so frame time must be measured. Proof: 8610, 118598, 109840, 9397. Study: storage/topics/goblin-shape/STREAKS-1227.md (laptop).

## Independent review 2026-12-30 · 97e5c994e065 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 97e5c994e065
- verdict: land
- check: test_rock_parallax.py
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
