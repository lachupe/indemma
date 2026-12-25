---
id: "FEAT.100"
kind: "feature"
status: "done"
priority: "P2"
area: "mmapper"
legacy_id: "FEAT.100"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.100 — MUME data for animations: delayed-action starts and ends, mob specials, dodge and bash
## Goal and scope

What the animation library (FEAT.98) needs from MUME that MMapper does not send yet
([doc, triggers](../../../current/animation-library.md#what-mume-and-mmapper-give-triggers)):

- Start and end lines of non-cast delayed actions (pick, search, hide, track, bandage, corrupt, create focus),
  as `Combat.Event` phases like cast's started/done/broken; corrupt and create focus are not parsed at all.
- The player's own bash start where MUME prints one; a killing-blow marker if MUME has any.
- Mining, digging, herb gathering and fall-damage lines.
- A per-mob specials table (breath, web, tail sweep, roar, poison bite, ...) from MumeDB/the wiki and logs, beside
  `data/mobs/mobs.json` (whose `attacks` is only a damage category), so a mob's special line picks its clip.

Parsing goes in MMapper (`src/parser/CombatLines.*`); the table in Indemma data.

## Acceptance

- Each item above arrives as a documented package field (the frontend protocol spec) with an example line.
- The specials table names the MUME line and the clip family for each special it lists.

## Validation

MMapper's CombatLines tests with the matrix lines (`data/combat/combat-help-matrix*.tsv`); live lines where the
matrix has none.

## Decisions and evidence

- Open questions: which source the user wants for mob specials (MumeDB, the wiki, logs) and whether to start
  with the super mobs that already have special clips (Mithnaur, Mormaeg, Brood Mother, Frychra, Fornost
  Cephalopod, Scaly).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
