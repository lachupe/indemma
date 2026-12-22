---
id: "FEAT.127"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/landmarks"
legacy_id: "FEAT.127"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.127 — Famous landmarks missing from the map: list what lore and the words say should be there, check it against the land

## Goal and scope

The user, 2026-10-27: "such 'known' facts as Bree hill, that are sort of spread across descriptions, common Tolkien lore,
MERP or something, may be we should hunt for great misses on our map? As for example, today I fixed Caradhras, which was
just missing. We just found out that the Bree hill was missing."

Find the big terrain and building pieces of MUME's world that the map lacks or shows wrongly. These are things no single
room states clearly, but that lore, the area's room names and many descriptions together make certain (Caradhras before
MAPEDIT.126/138-147, Bree-hill).

Known case: Bree's town is a local space on a flat floor (`docs/tasks/archive/space-model/miniatures-2026-10-26.md:42`), and the
hill is meant to be in the overworld around 117986 Southern Base of Bree-hill (213,-79) and 118170 Field North of
Bree-hill (`data/world/bake.json`, the "Bree" point). Whether the land rises there is not checked yet.

## Method (cheap first)

1. **List what should be there:**
   - From our data, by script: the Arda places the bake fits to (`data/world/bake.json`, the store's `arda/`), room names
     with landform or building words (hill, tor, mount, ridge, dale, falls, gate, tower …), and the readings' height facts
     (`data/world/reading_facts.json`) and landforms.
   - One strong agent (lore): the famous terrain and buildings of Tolkien and MERP in MUME's area, each with where it should
     be and what it should look like.
2. **Check each against the map, by script:** relief at its cells (the bake's height table), a built piece or a special
   place, or a local space on a flat floor.
3. **Rank the misses** by fame and how visible they are. A few Sonnet agents read the descriptions of the top candidates
   only.
4. **Output:** a ranked list in `mume3d-knowledge/proposals/`. Each miss becomes a MAPEDIT (one place) or a FEAT (a class,
   such as relief inside local spaces).

## Acceptance

- A ranked list of misses with evidence for each: lore source, room ids and quotes, what the map has there now.
- Bree-hill measured: the land's height around 117986/118170, and a decision on relief inside the Bree town space.
- Each confirmed miss filed as a MAPEDIT or FEAT, or closed with a reason.

## Validation

The user's look at the top of the list. The scripts are rerunnable from committed inputs.

## Decisions and evidence

- Related: FEAT.126 (props from the readings), FEAT.55 / `docs/tasks/archive/height-field/SPEC.md` (outdoor height field; local
  spaces are outside it).

## Handoff / resume

Updated: 2026-10-27 CET
Commit: dirty (this file)
Implemented: nothing; ticket only
Validation: none
Next action: Bree-hill height check, then the list scripts
Blockers / unverified: whether the land rises at Bree-hill
Proposed TODO / changelog text: none yet
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the landmark study is finished; FEAT.137 is the plan
