---
id: "FIX.2192"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Hardening"
verification: {"scenario": "no paved strip along the palisade of the Orkish Outpost"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/2192-palisade-strip-1228"
worktree: "mume3d-bf-2192"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2192", "branch": "fix/2192-palisade-strip-1228", "started": "2026-12-28T18:33:56Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "a80fbdb04458", "verdict": "land", "check": ["structure_dial_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-127.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2192 — Orkish Outpost 112256: a pale paved strip lies along the inside of the palisade on forest ground

## Goal and scope

Found by the graphics session in the post-bake pictures of 0.5.1, 2026-12-28.
A bright, squared stone paving about two metres wide runs along the inside of the outpost's palisade, on both long sides. The room's words name a wooden palisade, with “small platforms made of wood and stone” on a few locations, and no paving. The terrain is FOREST. It was there before the nb5 bake too.
Outcome: the ground runs up to the palisade. Fix the rule that lays the strip, not this room.
Capture rooms: 112256

## Acceptance

- No paved strip along the palisade at 112256 and its neighbours. Paved strips under real stone town walls stay.
- Count the places where the same strip lies beside a palisade before and after.

## Decisions and evidence

<storage>/trees794/eight/post/fence.jpg, c_strip.jpg, and before the bake <storage>/trees794/seven/before/fence.png. View: 112256 orbit 285 0.62 28, hour 13. Cause not found.

## Independent review 2026-12-28 · a80fbdb04458 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a80fbdb04458
- verdict: land
- check: structure_dial_smoke
- source: storage/topics/bugfixing-1224b/review-independent-127.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
