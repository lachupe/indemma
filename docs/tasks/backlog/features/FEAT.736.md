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
review: {"reviewer": "preloadsecond", "model": "gpt-6-luna", "day": "2026-12-27", "sha": "08613ed34e53", "verdict": "land", "check": ["barrier_preload_smoke", "cover_plan_smoke", "exact_hand_smoke"], "source": "<storage>/trees794/live/preload2.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "handed-over"
branch: "feat/thorn-rose-736"
worktree: "mume3d-thorns736"
stage_note: "Verified 08613ed34e. Gate 11/11, 32 Python modules. Arch game views and 48-room evidence in <storage>/trees794/live. Requires package bake. Contains FEAT.818 @67354a3296. Separate shared ground issue FIX.2051."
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

## Note 2026-12-27

Scenery evidence from the 19 candidates. A Rose Garden 116170 (mume:12533864) independently describes planted rows of rose bushes, represented by flowers today. Evaluate after rose approval. Dreary Forest 6075 (mume:14140064) explicitly describes a huge western blackberry bush, currently a brambles accent. Check before adding. Dense Forest 112806 is conditional. Other contents alone do not justify static placement. See storage/trees794/all/missing/scenery.md.

## Note 2026-12-27

Scenery evidence. A Rose Garden 116170 (mume:12533864) independently describes planted rows of rose bushes, represented by flowers today. Evaluate after rose approval. Dreary Forest 6075 (mume:14140064) explicitly describes a huge western blackberry bush, currently a brambles accent. Check before adding. Dense Forest 112806 is conditional. Other contents alone do not justify static placement. Previews 42ec5bb443, see storage/trees794/all/species/shots. Triangles blackthorn 3987/1854/279, hawthorn 5247/1809/279, wild rose 4032/1809/297.

## Note 2026-12-27

User approval 2026-12-27 for all three previews at 42ec5bb443: “Yes, let’s use all three. Can we see them in the actual game? And do the Rose Garden and the blackberry bush in Dreary Forest too. Keep working!” Retain mob exclusions.

## Note 2026-12-27

User asked “And add all the missing ones your've found?” Extend placement to all verified local scenery gaps. Keep possible mobs and contents-only records excluded.

## Independent review 2026-12-27 · 4a70143fadb2 · livesecond

- reviewer: livesecond
- model: gpt-6-luna
- day: 2026-12-27
- sha: 4a70143fadb2
- verdict: land
- check: cover_plan_smoke, exact_hand_smoke
- source: <storage>/trees794/live/review2delta.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · 08613ed34e53 · preloadsecond

- reviewer: preloadsecond
- model: gpt-6-luna
- day: 2026-12-27
- sha: 08613ed34e53
- verdict: land
- check: barrier_preload_smoke, cover_plan_smoke, exact_hand_smoke
- source: <storage>/trees794/live/preload2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Note 2026-12-27

In-game evidence at 08613ed34e. Eight offline Forward+ captures on Arch using the changed readings over the existing world in <storage>/trees794/live/index.html. Confirmed actual scene mesh counts with visible.json after discovering BarrierPreload adopted old source meshes depending on visit order. 10 roses at 4032 triangles, 2 blackberries at 4707, 2 blackthorn at 3987, 2 hawthorn at 5247. All four requested High Grass shrubs shown. placements.csv checks 48 changed rooms, 143 requested instances incl two replacements, no unrelated props removed. Earlier user approval stands. FIX.2051 tracks shared grain cover in Rose Garden independently.
