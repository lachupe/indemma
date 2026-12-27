---
id: "FIX.1926"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "27 of 27 ice rooms take the ice tint, no other cave changes"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture"
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-27", "sha": "ec95ec1356", "verdict": "land", "check": ["test_cave_ice_colour.py"], "source": "Claude subagent review; pictures 8608 60219 119239 and the 8607 seam seen by the builder and the lead", "topic": {}, "recorded_by": "f84ba557-bd72-40c9-9e92-6ef8eaad1623"}
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "handed-over"
branch: "fix/bugfixing-laptop-1227j@6ede0de0ab977f346f703ebd3682dd7c66cfd1aa"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bugfixing-laptop-1227j@6ede0de0ab977f346f703ebd3682dd7c66cfd1aa", "started": "2026-12-27T17:48:47Z"}
---

# FIX.1926 — Ice caves are drawn as brown rock (8608 Icy Cave)
## Goal and scope

Outcome: an ice cave reads as ice, not as brown rock.
Constraints: cured at the cause for every place it affects; no room list.

## Acceptance

- 8608 Icy Cave: walls, roof and floor read as ice in the game's muted colours.
- All 27 ice rooms take the ice's own tint, none another rock's; every other cave is unchanged.
- A rule test is red before and green after.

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

The ice look is chosen but takes the brown rock of its frame (STONE_OWN 0 for ice in cave_shell_top.gdshader), its blue is capped (tone.py TINT_MOST) and ochre streaks lie over it (surface.py). 12 of 27 ice rooms wear another rock's tint. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Cure (2026-12-27): the shader gives the ice layer the ice colour

src/runtime/world/shaders/cave_shell_top.gdshader: where a point's layer is ice (ICE_LAYER 1) its base colour is ICE_BODY = vec3(0.624, 0.694, 0.722), the bake's tone.ICE_ROCK 9fb1b8, whatever the frame's rock; the ice picture gives only its grain (STONE_GRAIN 0.37). tests/test_cave_ice_colour.py holds the two together. Do NOT give ice a STONE_OWN share (drawing the ice picture in its own colour): tried at 0.85, it read as veined green marble under the lantern and darkened the ice-frame caves that already looked right, because the picture averages (123,136,135) with strong dark cells. No bake. 27 of 27 ice rooms are on the ice layer. The vertex shades (ochre, creases) no longer reach ice pixels.

## Independent review 2026-12-27 · 32c27648c3 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-27
- sha: 32c27648c3
- verdict: land
- check: test_cave_ice_colour.py
- source: Claude subagent review, pictures 8608 60219 119239 and the 8607 seam seen by the builder
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Final ice colour (2026-12-27): ICE_BODY differs from tone.ICE_ROCK on purpose

fix/ice-1227 ec95ec1356: cave_shell_top.gdshader ICE_BODY = vec3(0.44, 0.62, 0.82). It is NOT the bake's tone.ICE_ROCK (9fb1b8 = 0.624, 0.694, 0.722) on purpose: the lantern is warm, and at ICE_ROCK's own value the ice read as beige marble. The shader's value is compensated for that light so it renders a muted blue-grey. Do not align the two. A lantern sheen was tried and dropped: it drew orange streaks. This replaces the values in the earlier Cure note.

## The test (2026-12-27)

tests/test_cave_ice_colour.py no longer compares the shader with tone.py (the earlier Cure note says it does): it runs the shader's colour lines and asserts ice over a brown frame is a muted cool colour and other rock keeps the frame's.

## Independent review 2026-12-27 · ec95ec1356 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-27
- sha: ec95ec1356
- verdict: land
- check: test_cave_ice_colour.py
- source: Claude subagent review; pictures 8608 60219 119239 and the 8607 seam seen by the builder and the lead
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623
