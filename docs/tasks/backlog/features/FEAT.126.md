---
id: "FEAT.126"
kind: "feature"
status: "done"
priority: "P2"
area: "props/readings"
legacy_id: "FEAT.126"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.126 — Props from the room readings: one source, read in depth, every kind drawn or decided

## Goal and scope

The user, 2026-10-27: descriptions say "an archway to the east, built from the natural rock formation" and the room gets a
small wooden archway somewhere; "same applies to other props, I bet". And: "I didn't quite like the fact that only 148
of 720 props are drawn … some are common and we could work on this list; some are purely unique, but they can add a lot
to the immersion and quality of the map."

**What exists** (counted 2026-10-27, scripts only; `indemma-knowledge/proposals/review-2026-10-28/props-inventory.md`):
- One reading of every room: `data/world/readings/*.jsonl.gz`, 29,937 rooms, prompt rr-6, 2026-10-03. 21,009 props in
  13,161 rooms, 720 kinds, each `kind` + free-text `what` / `where` + `n` + quote `e`; exits carry a kind per side
  (244 archway exits).
- Material, shape and size are only in the free text: 3,347 `what`s (16 %) name a material word at all; 76 of 120
  archway props name none.
- Props come from two sources, in this order:
  1. The word rules (`data/props/rules.json`, 148 kinds, `tools/found_gd/rooms/room_props.gd`).
  2. The reading layer (`tools/readings_props.py` → `data/overlays/readings_props.json`). It adds 4,848 props in 4,380
     rooms, and only in kinds the client has, where the word rules do not already place that kind, one a kind, at most 6
     a room.
- The reading's material and look are dropped. Archway exits go to `src/runtime/rooms/way_openings.gd` /
  `barrier_opening.gd`, which pick the kit's archway by the area's style.

**Kinds by props, not by kinds:** 18,305 props (87 %) are in the 111 drawn kinds, 398 (2 %) in 45 aliased kinds, and
2,306 (11 %) in the 564 undrawn kinds. The undrawn are a long tail: 5 kinds with ≥ 50 props, 47 with 10–49, 126 with 3–9,
386 with 1–2.

What is undrawn, by sort (top 70 kinds read by hand), with the user's decisions of 2026-10-27:
- **Creatures and people** (horse, troll, wolf, warg, fish, snake, deer, orc, guard …): content, "too variable to render
  every time". Not props; never drawn from the reading.
- **Loose items** (sack, pickaxe, bread, coins, weapon, key, shovel, bucket …): "some items spawn here, but may not
  necessarily be there". Not drawn from the reading either; what is in the room is the game's business (live contents).
- **Fixtures** (chests, fountains, racks fixed to a wall, hearths, wells, statues …): what matters. The reading's `fixed`
  flag and the kind decide; this is the list to draw well.
- **Another system's business** (wall, door, stairs, gate, trapdoor, hatch, tower, pit): sides, doors and ways. Check that
  those systems draw what the reading names, in its material.
- **Catch-alls** (other, animal, item, pile, debris): the reader's vague kinds; re-kind them into the sorts above.
- **Room features with no piece** (moss, crack, mound, slab, platform, planks, beam, hooks, stake …): fixed parts of the
  room; alias to an existing piece or make a kit piece.
- **Unique set pieces** (dais, orb, stepping stones, crane/pulley, basalt pillars, burn scar, chimney smoke, graffiti, a
  foot-high keyhole …): one-offs that make a place; a hand list for models.

## Acceptance

- The reading is the one source of a read room's props; the word rules only fill rooms the reading does not cover. One
  path, the old precedence deleted, a contract test.
- Each drawn prop carries the reading's material, built or natural, size and position in a closed vocabulary
  (`data/props/kit_styles.json`, `readings_materials.json`); an archway "of the natural rock" is rock, on its side.
- Every one of the 720 kinds has a decision in data: drawn, aliased, another system's, crowd, or not drawn, with its
  reason. The undrawn list is ranked by rooms and by the sort above.
- A models list (unique set pieces and the most common missing pieces) for the Meshy queue after the credits reset.

## Validation

- `tools/quick_gate.sh` with the props smokes, plus a new contract test: the reading decides over the word rules, and
  every kind has a decision.
- The 575 hand rooms in `data/overlays/readings.json` as the reread's control: agreement measured and reported.
- The user's look at a sample of rooms with archways, columns and statues before and after.

## Decisions and evidence

- No new full reading (it exists). Instead a targeted reread of the props in drawable kinds and the archway exits only,
  about 5–8k, from the stored `what`/`where`/quote and the room's text, into the closed vocabulary: large Sonnet batches,
  an Opus check on a sample.
- Counts and method: `indemma-knowledge/proposals/review-2026-10-28/props-inventory.md`.

- 2026-10-28, the fixtures study (`mume3d-knowledge/proposals/fixtures-2026-10-28/`, FIXTURES.md and
  tickets.md T0-T9) is filed as FEAT.144 (door and opening rules: T0-T3, T8) and FEAT.145 (props word rules: T4-T7, T9,
  stalactites). The user's answers Q1-Q4 are recorded there (Q1 "yes": named rooms keep their furniture sets). The
  special archway looks are FEAT.143; exits and openings as a whole are FEAT.141.

## Handoff / resume

Updated: 2026-10-27 CET
Commit: dirty (this file)
Implemented: nothing; ticket only
Validation: none
Next action: census script per kind (drawn/aliased/system/crowd/none, rooms each) and where the word rules and the reading
disagree
Blockers / unverified: how many drawable-kind reading props the word rules shadow (not counted); placements per room
not dumped
Proposed TODO / changelog text: none yet

Fixture lines as a reading source (2026-11-03, the play-test session, FIX.349): tools/props_bake.py fill_contents() adds one prop of the registry kind a room-contents fixture line names to a read room that lacks it
(data/items/room_objects.json: 864 non-takable lines of the map's contents, sorted by a Sonnet batch reading with tools/room_objects.py; data/props/contents_kinds.json: nouns to registry keys; kinds the registry does not draw are left out).
Branch feat/fixture-props f30fc9986. Dry-run on the current world: +326 props (corpse 58, notice 56, boat 30, tree 29, campfire 21, boulder 19, shelf 15, bones 13, chest 12, ...). Not baked: the layer is stale until the integrator rebakes it (test_props_layer_fresh red on the branch until then).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
