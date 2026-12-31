---
name: indemma-curate-rooms
disable-model-invocation: true
description: >-
  Dress a zone room by room as a curator: read the rooms' words as a book with the lore, judge each room in pictures,
  then place props, murals, columns, ceilings and floors, resize rooms, find models we already have and order the
  missing ones. Use for "curator mode", "go room by room", "furnish/dress this zone", "fill the halls/shops/guilds",
  "what should this room hold", "match this picture to our assets", or a zone pass like the Blue Mountains (FEAT.285).
---

# Curate rooms

Runs: this session (the user takes part: taste and spend are theirs); a fresh Sonnet worker only for a mechanical bulk
step, e.g. writing many hand lines from finished cards ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The user, 2026-11-29: "when you go line by line, room by room ... read the descriptions as a book and keeping the lore in
mind, add or remove or adjust things on the map"; "We will apply it zone per zone, carefully. BM is a case study." And
2026-11-30: "Later in the world, we will apply the same skill to all 30k rooms." The Blue Mountains (FEAT.285) is the worked
example. Under the root printed by `python3 tools/store_paths.py knowledge`, read
`readings/blue-mountains-halls-2026-11-15/levels-and-room-size-2026-11-24.md`.
The original survey is in `page.tpl.html` beside it. Check both against current decisions.

Work in a worktree branch; the coordinator lands and bakes (indemma-gate-and-hand-over). A worktree that makes or installs models
is a library checkout: `tools/store.sh pull --local --library` first (ADR 0196). Pinned `hand` lines show in a capture from
the branch without a bake (looms, wheels and a furnace, 2026-11-30): look before hand-over. `suppress`, flag sets and new looks
are not proven that way, and baked layers need their tool or the package. Work in BLOCKS of rooms: one branch, one package.

## The pass, per zone

1. **Cards.** `python3 tools/zone_rooms.py --area "AREA"` (or `--rooms ID,...`; `--areas` lists them) writes
   storage/zones/<area>/cards.md: each room's words, key, exits, what it draws today, its hand lines, and an empty card.
   Read them in walking order, as a book, with the lore of the place and age (who lives here, when).
   Then list, per HALL or STREET, what its words say and what holds for the whole place though one room says it (a floor, a
   ceiling, a painted sky); one-room things (a park, a well) stay in their room. Show the user the list before editing.
   [Connect clues across rooms](../indemma-looksmaxing/references/read-and-study.md#connect-facts-before-choosing-assets)
   as you read, including what should be seen or hidden from the next street or level.
2. **Shape first.** Use those relationships to choose layout, levels, ceilings, landmarks and ground
   (indemma-map-edits, indemma-place-assets for landmarks). Dressing waits until the shapes stand.
3. **Pictures before.** `tools/verify_capture.sh VIEWS OUT` (CHECKOUT defaults to this one): one line a view,
   `name:mapid:eyes:BEARING[:PITCH]` at eye level (pitch in radians, 0.6 looks up at a ceiling) or
   `name:mapid:orbit:YAW:PITCH:SIZE` from above (e.g. `:orbit:0:0.8:55` a room, `:orbit:0:1.2:110` a cavern). Never while a
   package runs (`tools/godot_slot.sh --package-status`); a new worktree needs `tools/worktree_setup.sh` and
   `tools/class_cache.sh ensure DIR` first. Make one sheet a block; show the user.
4. **Fill each card.** What is this place (smithy, shop, guild, home, hall, shrine)? What the words name that is missing
   or wrong? What such a place of that people and age holds though no word names it (ours: mark it so)? Which edits?
5. **Reuse first.** For every thing on a card, and for each object in a scene picture: skill indemma-request-model step 1
   (`tools/assets.py find WORDS [--culture C] [--sheet OUT.jpg]`; `--sheet` puts the candidates' pictures side by side
   with the new one). A piece that exists is placed, not remade.
6. **Missing models.** One request row each (indemma-request-model), a picture batch quoting the rooms' words (indemma-picture-batches;
   the paste copy: indemma-where-files-go, "Picture batches"), Meshy only on the user's word with the price (indemma-create-models),
   review sheets off screen, a thing record per model (indemma-manage-assets), install (`tools/assets.py install CATALOGUE`:
   install.py, then the release set, ADR 0197).
7. **Edit**, each with its evidence (the words quoted, or "ours: ..."), one block a branch. The recipe per layer (props
   by hand, looks, new kinds, murals, columns, floors, room size): docs/manual/curate-rooms.md "Edit recipes"; read it
   before the first edit of a block.
8. **Hand over the block**, then **pictures after** with the same views, side by side with before, a verdict per room;
   what floats, blocks a way out or clutters is fixed in the next block's branch.
9. **Reuse beyond the zone.** For each new model: which other rooms of the world could use it? A culture look reaches
   every room that people built; a culture-neutral piece needs a words rule or a flag set; a one-room piece stays by hand.
   Record the answer in room-kinds.md and the request row.

Lessons of the Blue Mountains (one hall, one floor; ensembles; tiling; regenerate after a rule): docs/manual/curate-rooms.md.
