---
id: "FEAT.145"
kind: "feature"
status: "done"
priority: "P2"
area: "props"
legacy_id: "FEAT.145"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.145 — Props word rules from the fixtures study: clause guard, word senses, counts, name rules, sides, new kinds (T4-T7, T9)

## Goal and scope

Type: task. Depends on: none (T4 first; T7 and T9 after T4). Linked from FEAT.126 (props).

The fixtures study's props group, all in `RoomProps.derive()` and `data/props/rules.json`: one worker at a time.
Details, code anchors and acceptance rooms: `indemma-knowledge/proposals/fixtures-2026-10-28/tickets.md` (T4-T7, T9) and
`FIXTURES.md` §2.3, 2.6, 2.7, 2.9 and §3.

| # | Item | Size |
|---|---|---|
| T4 | One clause guard (negation, simile, hypothetical, elsewhere) before every word match; word senses in data (barrel roof, flower beds, rock shelf, pond to `pool`, ...) | M |
| T5 | A kind's count in a room is the largest count of any one source, not the sum; synonym groups count once | S |
| T6 | Name rules: landmark rules (well, fountain, cairn, ...) keep adding a kind; the 21 dressing rules (cellar, barracks, temple, ...) see Q1 below | M |
| T7 | A fixture's side comes from its own clause or the reading's `where`, not a nearby clause | S |
| T9 | Fixture kinds to add: T9a word rules for existing kinds (S); T9b new kinds ranked (curtain, cupboard, basin, pillar, ...) (M) | M |
| Q4 | Stalactites: to the rock ceiling, not to `stalagmites-*` (below) | S |

## Acceptance

As in `tickets.md` per item: rule tests on synthetic rooms in `tests/props_smoke.gd` and `tests/props_seeding_smoke.gd`
(one per guard, one per sense, negation controls), and the data scans named there. No test pins a map room; map-wide
counts (`tools/fixtures_today.gd`, `tools/fixtures_rates.py --map-wide`) are checked after, not asserted.

## Validation

`props_smoke`, `props_seeding_smoke`; `tools/quick_gate.sh` once per landing.

## Decisions and evidence

The user, 2026-10-28:
- **Q1**, "Should a room named Cellar, Barracks or Temple still get furniture when its text names none?": "yes". So T6
  keeps the dressing sets: a room named Cellar, Barracks or Temple is furnished even when its text names no furniture.
  T6 shrinks to the landmark/dressing split, the dressing set giving the look of named kinds, and the sets' own kinds
  where nothing is named (the study's "about 3,300 name props go" no longer applies). T6's acceptance item "Abandoned
  Warehouse: no barrel, no crate" is dropped; the Barracks and Well items stay.
- **Q4**, stalactites: "New? I thought we had it as ceiling type. Yes". Checked in the code (2026-10-28): there is no
  stalactite ceiling kind. `RoomCeiling` (`src/runtime/rooms/room_ceiling.gd`) has the kinds rock, hewn, cut, vault and timber,
  and every natural-rock ceiling (`rock`) already hangs 3-8 rough cones of rock (`hanging_rock()`) whatever the words
  say; `cut` hangs none. The words "stalactite(s)" only mark a room as roofed or under rock (`rule_settings.gd`) and,
  in props, become floor stalagmites (`object_view.gd` `build_stalagmites()`: "a room has no ceiling to hang
  stalactites from", which is out of date). So the ticket is to **wire the words to the existing rock ceiling**: where
  the text names stalactites, the room's ceiling is rock with more and longer hanging forms (crystal or ice where the
  words say so, as `build_stalagmites()` variants do), and the words stop adding stalagmites. Add a ceiling kind only
  if a cut or built roof names stalactites.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing
Validation: none
Next action: T4
Blockers / unverified: none
Proposed TODO / changelog text: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
