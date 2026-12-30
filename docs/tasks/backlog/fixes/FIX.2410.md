---
id: "FIX.2410"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "7c9c9544-631c-59f0-8b4a-404938212f80"
verification: {"scenario": "entering 9606 the figure stands on the rock's flat top and 9601 up climbs its steps"}
topic_plan: "self"
fast_check: "tests/model_top_smoke.gd"
deep_check: "rented tests and pictures of rooms 9601 and 9606"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80"]
stage: "in-progress"
branch: "fix/2410-atop-the-carrock-1230"
worktree: "mume3d-last-mapedits-1229"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "7c9c9544-631c-59f0-8b4a-404938212f80", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "fix/2410-atop-the-carrock-1230", "started": "2026-12-30T13:53:35Z"}
---

# FIX.2410 — Atop the Carrock you stand beside the rock, not on its flat top
## Goal and scope

Request: MAPEDIT.1019 (the user's words there); the rock keeps its present size and place.
Outcome: entering 9606 the figure stands on the flat top of the rock model and 9601 up / 9606 down climbs the rock. Client only, no
bake; the low ledge of land beside the rock stays until a later bake.
Constraints: no input of the bake changes (gems_hand.json, roof_walks.json).

Fact and owner: new: room.model_top, src/runtime/world/model_top.gd

## Acceptance

- Entering 9606 the figure and the camera are on the flat top of the rock, about 13 m over 9601's floor.
- Going 9601 up and 9606 down the figure climbs the rock's east side between its foot and its top.
- People and things of 9606 stand on the top; free walking stays on it.
- A room with no row in the new data file stands and climbs as before.

## Validation

Fast: tests/model_top_smoke.gd. Pictures of rooms 9601 and 9606 on the rented machine.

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

## Note 2026-12-30

9606 Atop the Carrock is drawn beside the rock, 1.25 over its foot 9601. The rock's flat top (19.6 m2) lies about 15 m west and 5 m south of 9601's middle, about 12.5 m over its floor, above river room 8930's cell. Direction to try first: the stand spot and the climb set by the client on the model's top, as RoofWalk does for a roof, instead of a new room place in the bake; what the bake must then stop drawing (9606's own plate and stair) is to be measured. Part of MAPEDIT.1775.

## Note 2026-12-30

Handed over: fix/2410-atop-the-carrock-1230 @ dbc7b6201e, gate passed; it contains FIX.2409. The top and the climb are recorded in data/places/model_tops.json (owner: ModelTop). Reviewed at b1b5029872; after it a broken-off climb goes on from where the figure is, and the figure and the people of 9601 use one spot. Left: the climb seen in motion, the push at the edge of the top measures sides from the old plate, the low plate beside the rock stays until a bake, others walking up are not checked.

## Note 2026-12-30

The user, 2026-12-30: "Land everything, orga decides when it goes in, i will take a look later". The coordinator sets the time; the ticket stays open for the user's look.
