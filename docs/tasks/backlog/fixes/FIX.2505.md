---
id: "FIX.2505"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "walk_round_smoke: a short last stretch keeps the facing of the stretch before"}
topic_plan: "self"
fast_check: "walk_round_smoke"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/client-bundle-b-0101"
worktree: "mume3d-bf-2505"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2505", "branch": "fix/client-bundle-b-0101", "started": "2027-01-01T09:26:55Z"}
---

# FIX.2505 — A walk that ends within 10 mm of a floor corner leaves the figure facing its old way
## Goal and scope

Request: found 2027-01-01 by the second review of FEAT.924 (see the note below).
Outcome: a walk that ends just past a corner leaves the figure facing the way it last went, not the way it faced before the walk.

## Acceptance

- A walk whose last stretch is under 10 mm ends facing along the stretch before it.

## Validation

Test: walk_round_smoke. Independent review 394 on 2027-01-01 (storage/topics/bugfixing-1230/review-392-397.md).

## Decisions and evidence

Mended: src/runtime/world/walker.gd takes the facing from the piece walked (fix/facing-and-rock-0101 @ 50a45cc661, in fix/client-bundle-b-0101).

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: land, then close

## Note 2027-01-01

Found 2027-01-01 by the second review of FEAT.924 (f73daefbb7): walk_through and come_out_of_way in walker.gd return facing_of(figure) when the last stretch is under 10 mm, which is the facing before the walk, and the navigator stores it for camera, input and crowd. Only when the goal lies 2 to 10 mm past a corner of an open floor. Low; not fixed in that branch.

## Validation

Test only: walk_round_smoke, a walk whose last stretch is under 10 mm ends facing along the stretch before it.
