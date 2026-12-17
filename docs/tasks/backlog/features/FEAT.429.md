---
id: "FEAT.429"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.429 — Words facet beside culture looks: neutral pieces (feast table, drafting desk, drapes, wall lantern) reach rooms elsewhere whose words name them
## Goal and scope

The Blue Mountains models include culture-neutral pieces that fit rooms elsewhere: feast table (about 70 rooms name a feast or banquet), drafting desk (map rooms and scribes), crimson drapes and the ebony high seat (lords' halls), fur armchair (northern halls and inns by a fireplace), boot shelf, travel gear wall, wall lantern. Today they are named looks placed by hand. A kind's `facets` (PropLooks.faceted) choose a look by the room's words but replace its culture looks unless `cultures` maps every one; let a words rule pick a look beside the culture looks, so "feast" in a room's words draws the feast table in any culture where it fits.

## Acceptance

- A room whose words name a feast draws the feast table; a dwarven room without those words keeps the dwarven table.
- Culture looks of every touched kind are unchanged where no words rule matches (a contract test on PropLooks).
- Each words rule lists the cultures it may not reach (no oak feast table in an elven hall if the user says so).

## Validation

A unit smoke on PropLooks (words + culture), one trial bake through the coordinator, pictures of a few rooms per rule.

## Decisions and evidence

The user, 2026-11-30: "For each model consider if it may be used outside of blue mountains city too" (answer: storage/bm-halls/models-1130/world-census.txt; the table in the Blue Mountains session). Wired already without code: axe rack and iron cart as dwarven looks, the ale stand in every inn (registry flag set mob:RENT).

## Handoff / resume

Updated: 2026-11-30 Europe
Commit: feat/bm-props2-285 @ 66dbdcad2 (asset_find.py, skill indemma-curate-rooms)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: design the rule shape in rules.json (e.g. `words_looks`: [[look, pattern, cultures]]) and read it in map_props.gd beside culture_appearance
Blockers / unverified: none
