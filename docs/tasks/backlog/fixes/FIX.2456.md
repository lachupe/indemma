---
id: "FIX.2456"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
review: {"reviewer": "indemma-reviewer (fresh, ab6bdc2a)", "day": "2026-12-31", "sha": "6ef85413dc14", "verdict": "land", "check": ["creature_entrances_smoke"], "source": "storage/topics/hardening-1230/review-2456.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
requests: []
dropped_requests: ["MAPEDIT.1791"]
verification: {"scenario": "A figure whose look is redrawn while its body still loads walks in and is seen"}
topic_plan: "self"
fast_check: "creature_entrances_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40"]
stage: "handed-over"
branch: "fix/newcomer-redrawn-1231"
worktree: "mume3d-hs-pics"
stage_note: "reviewed LAND; gate PASSED; 5 of 5 smokes"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-pics", "branch": "fix/newcomer-redrawn-1231", "started": "2026-12-31T03:18:27Z"}
---

# FIX.2456 — A newcomer whose look is refreshed while its body still loads stays invisible
## Goal and scope

Request: found by session Hardening on 2026-12-31 while picturing MAPEDIT.1791: both studio fighters threw shadows and had no body.
Outcome: a figure whose look is redrawn while it waits for its body comes in and is seen like any other. No bake.
Depends on: none
Constraints: a figure still waits out of sight until it has a body, then walks in.

Fact and owner: `src/runtime/world/room_occupants_bodies.gd`, redraw_all(). A probe showed fade 1, a body, and still waiting (`_entering`) 15 s later: the redraw (a shared player look arriving, a look picked in the mob panel, the spider setting) gave the body without RoomOccupants.body_came().

## Acceptance

- A newcomer whose look is refreshed before the body came walks in and is drawn whole (creature_entrances_smoke).
- demo_studio_smoke and riding_smoke stay green.

## Validation

creature_entrances_smoke (its new checks fail without the fix), demo_studio_smoke, riding_smoke, scripts_compile_smoke, architecture_smoke; `tools/quick_gate.sh --landing`.

## Decisions and evidence

Two throwaway probes on the demo studio traced it step by step; review in storage/topics/hardening-1230/review-2456.md.

## Handoff / resume

Updated: 2026-12-31
Commit: 6ef85413dc14b2850dc0c12f09bd39dc7c7e1c51 on fix/newcomer-redrawn-1231
Implemented: redraw_all() tells the room that the body came, as give_bodies() does.
Validation: 5 of 5 smokes and the landing gate passed at 6ef85413dc; the test alone fails on main. Not seen in a live game.
Next action: land; no bake
Blockers / unverified: none

## Independent review 2026-12-31 · 6ef85413dc14 · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 6ef85413dc14
- verdict: land
- check: creature_entrances_smoke
- source: storage/topics/hardening-1230/review-2456.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Request link 2026-12-31

only quoted: the fault was seen in its pictures (requests none. dropped MAPEDIT.1791, which held camera in room 108250 at 1420.3:9.8:851.22:55:10.9)
