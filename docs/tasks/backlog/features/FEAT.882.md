---
id: "FEAT.882"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"test": "chimney_smoke_smoke: pending"}
topic_plan: "self"
fast_check: "chimney_smoke_smoke"
deep_check: "warm_kinds_smoke, plain_roof_smoke and pictures by day and night"
stage: "baking"
branch: "feat/chimney-smoke-1228"
worktree: "mume3d-chimney-smoke"
stage_note: "package nb15"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-chimney-smoke", "branch": "feat/chimney-smoke-1228", "started": "2026-12-28T20:47:17Z"}
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-29", "sha": "c7443300c8b9", "verdict": "land", "check": ["chimney_smoke_smoke"], "source": "review agent, delta after the merge, 2026-12-29", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
---

# FEAT.882 — Smoke from the chimneys of houses, and over the weaponsmiths' and armourers' workshops
## Goal and scope

Request: "Add smoke coming out of the ehhh, this smoke pipes, fireplaces out pipe on the houses. Where weaponsmith and armourer work too." (the user, 2026-12-28)
Outcome: every chimney the client draws on a lived-in house smokes; weaponsmiths' and armourers' houses smoke thicker and darker, also without a chimney of their own.
Left out: the small model of a whole village on the map (`TownModel`) does not smoke.
Constraints: one draw call a plume, no script work per frame; the smoke goes with an opened roof.

Fact and owner: new: house.smoke (`src/runtime/houses/chimney_smoke.gd:hearth_of`)

## Acceptance

- Smoke rises from the chimneys of the kit houses, the plain roofs, the smials and the homes in the open land.
- Ruined and abandoned houses do not smoke.
- A house with a weapon or armour shop, or named a forge or smithy, smokes thicker and darker; a tailor's does not.
- The smoke is hidden when the roof is opened.

## Validation

- `chimney_smoke_smoke`; `warm_kinds_smoke`, `plain_roof_smoke`, `smial_roofs_smoke` for regressions.
- Pictures by day and at night, looked at.

## Independent review 2026-12-29 · 83336d3a4892 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-29
- sha: 83336d3a4892
- verdict: land
- check: chimney_smoke_smoke
- source: review agent, three passes, 2026-12-29; only the smithy's shade changed after it
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Independent review 2026-12-29 · c7443300c8b9 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-29
- sha: c7443300c8b9
- verdict: land
- check: chimney_smoke_smoke
- source: review agent, delta after the merge, 2026-12-29
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
