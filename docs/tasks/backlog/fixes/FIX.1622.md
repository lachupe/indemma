---
id: "FIX.1622"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"visual": "104736 east at noon shows no black sky"}
topic_plan: "self"
fast_check: "a smoke of the rule found"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer of the hut's sky", "model": "sonnet", "day": "2026-12-24", "sha": "a65fb7feaf61", "verdict": "land", "check": ["lighting_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1622.md; its two changes were to the ticket's text and are made", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.1622"]
stage: "handed-over"
branch: "fix/1622-hut-black-sky-1224@a65fb7feaf614007879a9abd95a0e201a2e5b464"
worktree: "mume3d-bf-1622"
stage_note: "Landing gate green 2026-12-24 on the rented machine, reviewed, pictures right at noon and night, no bake needed."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1622", "branch": "fix/1622-hut-black-sky-1224@a65fb7feaf614007879a9abd95a0e201a2e5b464", "started": "2026-12-24T11:10:27Z"}
---

# FIX.1622 — Black sky at noon through the open door of the Lumberjack's Hut (104736 east), the wood outside is dark
## Goal and scope

Request: seen by the Stabilize session in FIX.1485's pictures, 2026-12-23 (note below); not a request of the user.
Outcome: The sky seen through the open door of 104736 is the sky of the room outside at that hour.

About 176 roofed rooms drawn on the land itself see out through a door and change with it (58 huts, 25 towers, houses).

## Acceptance

- At noon the sky through the door of 104736 east is not black.
- A wood the map marks sunless may stay dark.

## Validation

Capture rooms: 104736

Named check: lighting_smoke (house_walk_checks: a roofed room standing in the world shows the open sky only if a door leads out);
red on the old code, green on the fix.

## Decisions and evidence

Cause: `map_lighting.gd` `target()` gave a roofed room the outside's sky, haze and exposure only in an instance frame.
Four of the rooms border a shaded wood (105509, 105510, 21365, 97154): the sky through their door is the plain open sky, not dimmed
by the trees. Kept (Bugfixing session, 2026-12-24): houses in their own frame already do so. Rooms the map marks sunless were not counted.
Review: `storage/topics/bugfixing-1223/review-1622.md`; findings: `b6-1622-findings.md` in the same folder.

## Handoff / resume

Updated: 2026-12-24
Commit: a65fb7feaf on fix/1622-hut-black-sky-1224
Implemented: the frame no longer decides; whether a door leads out does.
Next action: pictures of a hut beside a shaded wood, a tower and the hut at night; then the landing gate.

## Note 2026-12-23

Seen 2026-12-23 (same folder, other-hut-104736-black-sky.png), 12:30, clear, Enhanced; same before and after FIX.1485. Check first whether the room outside is marked sunless in the map (then dark may be right, a black sky not). The picture also shows tall grass growing on the hut floor. Cause not looked for.

## Note 2026-12-24

Fixed on fix/1622-hut-black-sky-1224 @ a65fb7feaf, in review. The grass on the hut's floor has another cause: FIX.1637.

## Independent review 2026-12-24 · a65fb7feaf61 · fresh reviewer of the hut's sky

- reviewer: fresh reviewer of the hut's sky
- model: sonnet
- day: 2026-12-24
- sha: a65fb7feaf61
- verdict: land
- check: lighting_smoke
- source: <storage>/topics/bugfixing-1223/review-1622.md; its two changes were to the ticket's text and are made
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Pictures at the fix, all right: /home/aza/mume/storage/rented/results/fix-1622-hut-black-sky-1224-1224-114359-787053/pics (hut 104736 at night, hut 105509 beside the shaded wood at noon, tower 97493 at noon and night, the wood 105508 itself, whose own sky is open and bright too).
