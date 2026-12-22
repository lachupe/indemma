---
id: "PERF.205"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.205"
verification: {"scenario": "No frame over 33 ms in the walk of 2026-12-22 comes from crowd, readback.source, prop dressing or side_draw.under_body"}
topic_plan: "self"
fast_check: "a smoke that counts decodes after loading, red on the old behaviour"
deep_check: "the drawn walk zz_walk_probe with probe-scopes, before and after, asked of Performance"
implementers: ["Claude fixer PERF.205", "a83f15eb-1ea2-4c76-b3b5-5c170db14641", "worker-fixer-PERF.205-ffc339ba"]
stage: "in-progress"
branch: "perf/205-no-long-step-frames"
worktree: "mume3d-worldstore"
assignment: {"session": "worker-fixer-PERF.205-ffc339ba", "name": "Claude fixer PERF.205", "machine": "archalpha", "worktree": "mume3d-worldstore", "branch": "perf/205-no-long-step-frames", "started": "2026-12-22T06:27:27Z"}
---

# PERF.205 — A step never holds one frame over 33 ms: creature bodies, model files read in play, wall tiles under the body, prop dressing
## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok". Filed from the drawn walk of
that day (Evidence below).
Outcome: no frame over 33 ms in that walk from a cause of ours. First what a player meets at every step: creature bodies,
model files decoded in play, prop dressing; then the wall tiles under the body. Not here: shader compiles, the change of
place, any raise of a limit for blocking calls.
Constraints: work that can be done ahead or on a worker leaves the frame; slices are the second choice. Every model is
loaded before play (ADR 0404, PERF.154); commands and text come first in every frame (ADR 0463).

## Acceptance

- In the drawn walk of 2026-12-22 run again (cold and warm), no frame over 33 ms comes from crowd, readback.source,
  prop dressing or side_draw.under_body.
- First part: a smoke counts the decodes of model files and pictures after loading, and is red on the old behaviour.
- No limit for blocking calls is raised, and the same bodies, props and walls are drawn as before.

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

## Evidence, 2026-12-22

From the drawn walk of 2026-12-22 (<storage>/perf/rooms-1222/walk/runs, four runs, desktop card, Full, forward_plus). Worst single frame of each scope in ms, main cold / branch cold / main warm / branch warm; scopes are own time, nested ones taken out: - crowd (room_occupants.gd): Bree 39 / 83 / 48 / 51, forest 43 / 64 / 44 / 226. It leads most of the long frames. bodies_per_frame is 2 with no look at the clock. - readback.source (gpu_readback.gd, a model's file decoded on the main thread in play): Bree 40 / 68 / 41 / 41, forest 48 / 25 / 33 / 83. - x.prop_dress (map_props.gd, dress() of a placed prop): Bree 37 / 54 / 40 / 41. - side_draw.under_body (side_draw.gd: every missing wall tile under the body in one frame): Bree 44 / 98 / 65 / 66; cave_shell 44 / 57 / 44 / 45. - At a change of place also step.surround 25 to 47, maze_mist 19 to 29, land 16 to 37, reach 15 to 27, fill.ahead 21 to 30. - render.shader_warmup 56 to 69 once in Bree in the warm runs. - Two frames of 0.9 to 1.3 s and 1.0 to 2.1 s in Bree in the cold runs name almost nothing: shader compiles most likely, not proved. Goal: no frame over 33 ms in the same walk from a cause of ours, first the ones a player meets at every step (crowd, readback.source, prop dressing). Root before budget: work that can be done ahead or on a worker leaves the frame; only then is it cut into pieces. The distance levels made in script (PERF.36, note of 2026-12-22) sit in the same place. The user's limit for blocking calls is not raised.
