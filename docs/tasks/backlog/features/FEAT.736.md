---
id: "FEAT.736"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
verification: {"judgement": "The user accepts each of the three close up, middle and far"}
topic_plan: "self"
fast_check: "tests/test_plant_levels.py"
deep_check: "far_levels_smoke"
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "in-progress"
branch: "feat/thorn-rose-736"
worktree: "mume3d-thorns736"
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-thorns736", "branch": "feat/thorn-rose-736", "started": "2026-12-27T07:56:35Z"}
---

# FEAT.736 — Find or make good blackthorn, hawthorn and wild rose models, with middle and far versions
## Goal and scope

Request: the user, 2026-12-23, after agreeing to drop our blackthorn, hawthorn and wild rose ("Yes, drop them"): "Add a ticket to find or create good models for them".
Outcome: three bushes that read as blackthorn, hawthorn and wild rose close up, each with a middle and a far version, standing again where they stood before FIX.1544. Other bushes and the ground cover are not part of it.
Depends on: FIX.1544 (takes the present three out).
Constraints: look for a free model first and make one only where none is good. Paid generation (Tripo, Meshy) needs the user's yes on the list and the price. Generated models are not cut or remeshed by machine; the middle and far versions are made as for the trees of FEAT.321. Each plant gets its own height (FEAT.113: the bush rule draws every plant 1.4 m high).

Fact and owner: `model.replacement`, data/props/rules.json:model_set

## Acceptance

- The user has seen each of the three close up and at the middle and far distance, and accepts it.
- Hawthorn and blackthorn can be told apart from hazel and juniper at play height; the wild rose has flowers.
- Each has a middle and a far version of at most 2,000 and 300 triangles, without a visible jump in brightness or outline at the switch.
- Source, licence and prompt (if made) are recorded, and the rows in docs/model-requests.md are up to date.

## Validation

Fast: tests/test_plant_levels.py. Deep: `far_levels_smoke` and a line-up with tools/bush_lineup.gd --levels, which draws the mesh the game builds.

## Decisions and evidence

- The free Tevy index (keep/tevy/shrubs-2026-12-21/models.json, CC0) has no blackthorn, hawthorn or wild rose. Nearest, by description only, not looked at: red-rose-bush (a garden rose with deep red blooms, 0.9 m), spreading-thornbush, savanna-thornbush and dead-thornbush (African thornbushes with tiny dusty olive leaves).
- Other free sources have not been searched yet.
- The models of 2026-11-21 (PERF.35) are the ones dropped: the blackthorn is a plain dark dome, the hawthorn lost its blossom.

## Handoff / resume

Updated: 2026-12-23
Commit: none
Implemented: nothing yet
Validation: none
Next action: search other free sources, then show the user candidates beside the Tevy ones
Blockers / unverified: none

## Note 2026-12-27

2026-12-27 missing shrubs. User: “That is a serious rule. Vines, roots etc are mobs”. Retain the November exclusion of ambiguous growing plants. No static or live props from shrub contents alone. Separate independently described landscape planting from creatures. Evidence storage/trees794/all/missing.
