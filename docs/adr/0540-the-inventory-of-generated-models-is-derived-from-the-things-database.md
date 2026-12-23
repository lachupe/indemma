# 0540 — The inventory of generated models is derived from the things database
Status: accepted
Date: 2026-12-23   Decided by: the user (what is wanted), the coordinator's worker (how)
Tags: models, assets   Tickets: FEAT.746

## The user's words
> They are named in a wrong way! Tripos download invented some silly named, we never renamed. Please, go over old documents, find tripo made models.

> And then rename models always when importing, if this helps you find them later

> Please, go over everything we generated, find everything we decide to keep. Make sure it is in game, used, documented properly, in our asset database. And that we have skills and tools for searching in this databases - for all tasks you just did. We need a) inventory of what we ever generated b) inventory of what is used

(the user, 2026-12-23, after a trout and a songbird were proposed as new models though both were installed as Fish_Tripo and Songbird_Tripo.)

## Context
A creature body's file name must avoid the catalogue's pool words, or the body is drawn for unbound mobs, so the name cannot
say what the body is. Nothing else said it: 426 generation jobs and installed bodies had no record, and a search for an ordinary word found nothing.

## Decision
1. **The words live in the thing record.** A model's row in data/things says what it shows (`shows`), what somebody would
   search (`names`), its job under keep/ (`source`), the picture it was judged by, the verdict, and `take_of` for an earlier
   take. An installed file keeps its name: its path is in the store, the release set and made_for.json.
2. **Both inventories are worked out, never kept.** `tools/assets.py made` (everything ever generated, exactly one state each)
   and `tools/assets.py used` (every model file the game uses) come from the thing records, keep/, the kit catalogues, the
   asset census and made_for.json. Without keep/ or a store checkout they give no totals.
3. **An install says what it installs.** tools/images/tripo_install.py and tools/player_bodies.py refuse a body without
   `--shows` and a name, before any work, and write the row in the same step.
4. **The gate holds it.** tests/test_made_things.py fails on a released creature body no record describes, on a malformed
   row, and on a record, kit or provenance row that names a deleted job as its source.
5. **A deleted model keeps its row**: verdict `deleted`, the user's words in `deleted`, its old folder in `was`, no `source`.
6. **Search before asking for a model**: `tools/assets.py find WORDS --sheet=OUT.jpg`, and look at the sheet.

## Why
One owner for each fact: a separate inventory file would drift like the lists it was meant to replace.

## Consequences
- Refines 0254 point 6 (a model is named after its mob: still so, and the plain words are in the record) and 0161 (the asset
  list stays the source of what is placed).
- Used means drawn: a table that only lists models (`asset_list.CATALOGUE_FILES`) is no use, and without the packs the state says "installed, use not known on this machine".
- A new batch leaves `unrecorded` jobs until each is looked at and recorded, rejects too.

## Sources
FEAT.746; tools/thingsdb/core.py, tools/thingsdb/made.py, tools/assets.py; the pictures judged: the picture library's inventory-1223.
