---
id: "FIX.1685"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["e8986ee3e6ebad9677b2d2dc78442b82"]
track: "House kit"
---

# FIX.1685 — 93651 Inside a Small Stone Building: terrain draws through the floor
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Request picture

- request e8986ee3e6ebad9677b2d2dc78442b82, 2026-12-25T00:18:44Z, room 93651 Inside a Small Stone Building
- the user: "terrain is drawing through the ground"
- picture: `<keep>/finds/request-pictures/MAPEDIT.1534.webp`

## Cause and cure

Cause: a held room (a model's room, left to the land until its floor draws) was cut from the land by whole mask texels only; a room under a texel's worth of its cell (the sentry house, 10 by 8 of 16 by 16) kept all the land under it, and the river banks at its corners stood above its slab. Cure: WorldTerrain.floor_cuts cuts the exact room rectangle once its floor draws (game code, no bake). Test: held_floor_land_smoke.

## Goal and acceptance

Goal: no terrain shows through the floor of 93651 (the sentry house before the north gate of Tharbad; the user: "terrain is drawing through the ground"). Acceptance: from the user's camera, at eye height west and from outside, the whole floor is cobbles with no dirt, grass or dark strip; every held room whose floor draws is cut from the land by its own rectangle.

## Validation

Fast test: held_floor_land_smoke (red with the cure taken out, green on the tip). Also green: built_floor_smoke floors_smoke land_holes_smoke land_idle_smoke instance_surround_smoke architecture_smoke scripts_compile_smoke. Pictures: same views before (tip 93b368f368) and after on the same baked world: 93651 loses the dirt wedge at the north-west and the dark west strip; 3174 and 17823 unchanged and clean. Measured from the baked fine heights: the land under the 93651 slab is below its floor (north-west 0.18, south-east 2.25 below), so the land is not above the slab; why it still draws through is unproven.
