---
id: "FEAT.587"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "item_notes_smoke: key uses and herb names show on item card/tooltip from data/items/item_notes.json, spell words named in Log from data/spells/spells.json, core.txt cleaned"}
topic_plan: "self"
fast_check: "tests/item_notes_smoke.gd"
deep_check: "tests/item_stats_smoke.gd"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "4eeb7d41b9a2", "verdict": "land", "check": ["item_notes_smoke", "item_stats_smoke", "test_spell_table.py"], "source": "storage/small-fixes-1225/review-587.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/587-reading-aids-1225@4eeb7d41b9a202efa32839cc7ab14268c3f85c4a"
worktree: "mume3d-reading-aids-587"
stage_note: "reading aids moved to item_notes.json and spells.json; merged with main, reviewed LAND, gated"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-reading-aids-587", "branch": "feat/587-reading-aids-1225@4eeb7d41b9a202efa32839cc7ab14268c3f85c4a", "started": "2026-12-26T08:25:50Z"}
---

# FEAT.587 — Reading aids move from the core template into the game: key uses and herb names on the item card, spell words named in the Log
## Goal and scope

The core template (FEAT.577) holds three reading aids as about 250 `#action ... =#print` lines taken from the user's
twenty-year-old powwow setup: herbs by their looks (70), keys and what they open (147), spell words (40). The user,
2026-12-09: "These you can likely update using khazduls config or so and think of wherer to put and how to improve. We
have examine in inventory, we have additional info - this may be used!"

Design (Fable's, the user left it open):

- Keys and herbs are facts about items, so they live with the items: one data file `data/items/item_notes.json`,
  keyed as ItemDatabase keys items (the name, lower case, no article), each entry a short note ("opens: the trapdoor
  in the ruin near Grey Havens"; "herb: baneberries") and its source. The item card and tooltip show the note under
  the item's name, where the examine words and Faine's stats already stand; nothing is printed into the Log.
- A room line that shows a herb plant by its looks gets the name the same way the room's objects are read
  (`data/items/room_objects.json`): the hover of that object names the herb.
- Spell words are facts about spells: a `words` field in `data/spells/spells.json`; the Log line "X utters the words
  '...'" gets the spell's name after it. Reading MUME's line belongs to MMapper (the cast event already comes from
  it); the game adds only the name from the table.
- The three sections leave `data/config/templates/core.txt` in the same branch; nothing stays in two places.
- Sources, in this order: the user's powwow files (the keep folder's powwow copy; converted lines are in git at
  b45ed59bf1:data/config/templates/core.txt), then a newer player's setup to bring the lists up to date. The user
  named "khazduls config"; no file of that name is on arch (looked 2026-12-09 in keep, storage and the knowledge
  repository), so the user is asked where it is. Entries the two sources disagree on keep both, with their sources.

Fact and owner: new: items.notes (owner: the reader of data/items/item_notes.json); spell words join the spells table's
existing row.

## Acceptance

- Pointing at a key in the inventory shows what it opens; at a herb, its name; neither prints a line.
- A cast whose words are in the table is named in the Log.
- The core template has no herb, key or spell-word action left.

## Validation

- check: item_notes_smoke
- check: item_stats_smoke

## Decisions and evidence

- The lockpick marks already went this way (FEAT.56, `src/runtime/hud/item_examine.gd`); the 12-09 review of the
  template dropped that section for it.
- Not checked: whether the item window already names a herb from its keywords (items.json holds "baneberries" as a
  keyword of "some white, egg-shaped berries").

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: ask the user for the newer setup's file, then build
Blockers / unverified: the newer setup's file

## Independent review 2026-12-26 · 4eeb7d41b9a2 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: 4eeb7d41b9a2
- verdict: land
- check: item_notes_smoke, item_stats_smoke, test_spell_table.py
- source: storage/small-fixes-1225/review-587.md
- recorded_by: unregistered
