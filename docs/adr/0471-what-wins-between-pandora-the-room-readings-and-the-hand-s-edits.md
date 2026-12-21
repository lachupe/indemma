# 0471 — What wins between Pandora, the room readings and the hand's edits
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-10-08 to 2026-12-01)
Tags: readings, layout, pandora, heights, overlays, tests   Tickets: MAPEDIT.55

Note: Accepted (merges five accepted decisions; no new rule).

## Evidence
- 2026-10-08: "Pandora is NOT perfect, apply what the reader says. I will manually fix again, if I wont like it." (0008)
- 2026-10-21: "I do not want this layer to freeze the zones in stone." (0020)
- 2026-11-01: "pandora was just seeding positions! Seeding, not holding" (0118)
- 2026-12-01, on a reading that disagrees with a hand layout: "depends on the situations and age. Probably worth asking.
  Hand layouts may be valuable. Room readings might bring new data" (0202)

## Decision
**Pandora seeds**
1. Pandora data (`data/world/pandora_areas.json`, `pandora_match.json`, the other Pandora tables and the areas' masks)
   gives a first position and nothing more. Readings, hand edits and solves move it freely. (from 0118)
2. No bake rule holds or freezes a room because it lies in a Pandora area. No reading is skipped there. No verify check
   or test requires Pandora's positions or pins its zones. No layer treats Pandora as authority. (from 0118, 0020)
3. Code or a brief that treats Pandora as fixed, an anchor, a mask or ground truth is removed or flagged. Check workers'
   briefs for "held" or "shipped area" logic tied to Pandora. (from 0118)
4. The Pandora layer is applied and finished. It is not kept equal to the Pandora area tables, and no hand edit is undone
   for it. Its sources and generator stay. Regenerating is a deliberate act, followed by a review of the hand edits it
   would override. (from 0020)

**Readings and hand edits**
5. A reading of the room texts overrides Pandora and rule layouts, Moria included. (from 0008)
6. Land as many place readings as possible first, then edit by hand. (from 0008)
7. The user's own hand corrections stand over a reading. (from 0008, the coordinator's reading of the quote) Later hand moves win over
   Pandora. (from 0020)
8. When a place reading and a hand layout disagree, there is no blanket rule either way: the case goes to the user with
   both, the hand layout's age and what new data the reading brings. Workers and reading runs list such cases instead of
   picking a side. The user's own recent hand moves still stand. (from 0202)

**Heights**
9. The relief reading (`tools/relief_read.py`: each outdoor room's place between valley floor and summit, read from its
   name and description against the heightmap) is a reading, not Pandora data. It is on everywhere as the land's height
   prior, not only in the Misty block. (from 0119)
10. Removing Pandora inputs never disables or bypasses it. Strip only the Pandora inputs it took (slopes, z orders,
    mask). (from 0119)
11. Moria is a special case for heights for now, to be revisited. (from 0119)

## Why
Pandora mostly follows the exit graph but is not the best layout, and the readings carry the text's facts. A
recommendation that freezes zones blocks the edits that improve on it. Pandora gave positions only, never heights.

## Consequences
- The layer order is `MapOverlay.DEFAULTS`; edits are overlay entries ([0010](0010-edits-are-overlay-entries.md)).
- Pandora's z stays only an order between rooms ([0005](0005-pandora-z-is-an-order.md)).
- Today's files: `data/overlays/pandora_seed.json`; the original layer is in `data/world/readings/retired/pandora.json`.

## Replaces
- 0008: all clauses carried (5, 6, 7). Dropped: nothing.
- 0020: all carried (2, 4, 7). Dropped: the note that `pandora_areas_smoke` was removed (done) and the old path
  `data/overlays/pandora.json` (the file is `pandora_seed.json` today).
- 0118: all carried (1, 2, 3).
- 0119: all carried (9, 10, 11). Dropped: the 167 to 86 m summit incident (history).
- 0202: all carried (8).

## Sources
ADRs 0008, 0020, 0118, 0119, 0202; the project's current decisions page, "Overlays, readings and the land".
