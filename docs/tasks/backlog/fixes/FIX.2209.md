---
id: "FIX.2209"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Hardening"
verification: {"scenario": "the Shepherdess' cabin shows its kit cabin with the door at the way"}
topic_plan: "self"
fast_check: "entrance_models_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "c3dd84469fa8", "verdict": "land", "check": ["entrance_models_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-119.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
stage: "baking"
branch: "fix/2209-cabin-kit-1228"
worktree: "mume3d-bf-2208"
stage_note: "package nb9"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2208", "branch": "fix/2209-cabin-kit-1228", "started": "2026-12-28T18:33:32Z"}
---

# FIX.2209 — Shepherdess' cabin 580 keeps its old model although its kit cabin exists
## Goal and scope

entrance_models_smoke: space:shepherdess-home draws Village_Timber.glb. By reading: portal_fits (src/runtime/houses/house_kit_crown.gd) wants leaf kit and opening 1.7 x 3.6, the baked way 580 south has a plank leaf and 2.7 x 3.41. No bake if the crown's row is fitted to the way.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- 580 shows the kit cabin with its door where the way is.
- The other outer kit homes are counted for the same mismatch.
- entrance_models_smoke is green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

entrance_models_smoke; a picture of 580.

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

## Independent review 2026-12-28 · c3dd84469fa8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: c3dd84469fa8
- verdict: land
- check: entrance_models_smoke
- source: storage/topics/bugfixing-1224b/review-independent-119.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
