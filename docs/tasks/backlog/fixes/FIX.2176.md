---
id: "FIX.2176"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
worker_size: "medium"
requests: ["FIX.1909"]
track: "Bugfixing"
verification: {"scenario": "100528 from above shows no sky colour round the rock and no flat hard-edged squares, and the look out of its way stays"}
topic_plan: "self"
fast_check: "a smoke red before the cure"
deep_check: "landing gate and pictures"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "f7690821d994", "verdict": "land", "check": ["instance_surround_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-154.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2211"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2211", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:51Z"}
---

# FIX.2176 — A cave with a way out stands in sky blue and on flat square tiles when seen from above (100528)
## Goal and scope

Request: the user, 2026-12-28, on a picture of 100528 from above: "Whats up with all the blue around it?", then "yes, improve terrain. Also squares are not so nice".
Reported room: 100528
Outcome: seen from the raised camera, a cave with a way out has no sky colour round its rock, and the land outside does not lie there as flat, hard-edged squares.
Constraints: the look out through the way stays ("Simple view / Keep today's sky and flat plain at the exits, only with the right light and weather").

## Acceptance

- 100528 from above shows no sky blue round the rock, by day and at night.
- No flat hard-edged square of land shows round it from above.
- In first person the view out of the way is the same as before.
- A cave without a way out looks the same as before.

## Validation

- A smoke red before the cure; the landing gate; pictures of 100528 and two other caves, before and after.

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

Split from FIX.1909, whose branch is already handed over for landing. The user, on a picture of 100528 from above: 'Whats up with all the blue around it?'. Asked whether the blue round caves should go away seen from above (recommended: yes), the user, 2026-12-28: 'yes, improve terrain. Also squares are not so nice'. Read as: no sky colour round the rock from the raised camera; the land outside a way must not lie there as flat, hard-edged squares, but read as terrain or not be seen from above; the look out through the opening stays. Cause: the sky is one background for the whole room (MapLighting.target(), way_out). Earlier choice that still holds for the look out: 'Simple view / Keep today's sky and flat plain at the exits, only with the right light and weather'. Picture on arch: storage/rented/results/mapedit-1132-1227-1228-074907-3181020/pics/passage.png. No code yet. Build it on fix/1938-hidden-cave-ways-1228 or after that has landed; whether it needs a bake is not known.

## Independent review 2026-12-29 · f7690821d994 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: f7690821d994
- verdict: land
- check: instance_surround_smoke
- source: storage/topics/bugfixing-1224b/review-independent-154.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
