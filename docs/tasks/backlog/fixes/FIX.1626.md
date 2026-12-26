---
id: "FIX.1626"
kind: "fix"
status: "needs-decision"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "From 109989 looking north a doorway stands in the hollow trunk at platform height and zoom scaling keeps it seated"}
topic_plan: "self"
fast_check: "building_fronts_smoke"
deep_check: "picture of 109989 north near and zoomed out"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1626"]
stage: "in-progress"
branch: "fix/1626-hollow-trunk-doorway-1226"
worktree: "mume3d-bf-1626"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1626", "branch": "fix/1626-hollow-trunk-doorway-1226", "started": "2026-12-26T00:13:12Z"}
---

# FIX.1626 — The hollow trunk beside On a Branch has no doorway at the platform
## Goal and scope

Request: none from the user. Found by the review of FIX.1367, 2026-12-24.
Outcome: from the platform 109989 one sees a doorway in the trunk that leads into the hideout 109988. Since FIX.1367 the trunk stands on the ground and the way in is at the platform's height, but the model's own opening is at its foot, so the player walks into bark.
Depends on: FIX.1367
Constraints: the trunk model is a hand's pick, do not swap it. Look at the picture after the bake with the user first.

## Acceptance

- From 109989 looking north a doorway stands in the trunk at the platform's height, and the way in goes through it.

## Validation

- building_fronts_smoke; picture of 109989 north, near and zoomed out.

## Decisions and evidence

The reviewer's proposal: stand the existing timber gate doorway (wallkits/timber/gate) on the bark at the deck, by one rule for every front with a way in above its model's own opening.
Seen in the same review: BuildingFront.sized() shrinks a far building about its base, so a way in at a deck drops below it when zoomed out.
