---
id: "FEAT.240"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.240 — Eaves strip on roofed rooms: thatch, shingle, slate, hide and turf, tried in Bree first
## Goal and scope

The user, 2026-11-12 (decision 2): an eaves strip, as recommended, tried in Bree first, with all five materials. The room words describe a roof in 187 rooms (thatch, hides, shingles, fallen in) and nothing draws it; 1,080 rooms are called a room in a house by the readings, 579 of them wear the plain dungeon wall.

Design: a roof-edge strip as a kit slot, laid on the outer face of a roofed room's wall top, seen from the street side; the room stays open to the camera. Material by the people and the words: thatch (Men of Bree-land, the Shire's sheds, Beornings), wooden shingle (Bree town, Tharbad), slate (Fornost, the dwarves' few surface houses), hide (Dunland, orcs: "hides strung between poles"), turf (hill-men, Rohan's earth forts).

First trial: Bree, rooms 117620 Narrow Alley between Wooden Houses, 117654, 117078 (the Prancing Pony); then Dunland 13964 and Fornost 3926 as the other materials' check. Owned: the kit slot and the roof-material reading in the wall-kit rule (`wall_kit_rule.gd` family), data for the roof words (`built.roof`, 187 rows). Models: model request rows 1 (five strips, 4 m wide, all new; Meshy), filed with Model generation, not per row here.

Later widening beyond Bree waits for the trial look (study decision: Bree first).

## Acceptance

- In Bree a roofed room's street-side wall top wears a strip whose material follows the words (thatch where "thatched", shingle where "shingles", and so on); rooms without roof words get none.
- All five materials appear at least once in the trial set (Bree, Dunland 13964, Fornost 3926, a hide and a turf room).
- The camera is never blocked: no roof covers the room.
- No strip on a wall the readings say is open or ruined without the roof word.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule test: roof word to material, per room above. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 2, decision 2.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: the five eaves models (model request rows 1) must exist before the look can be seen; models are made by Model generation on the desktop

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
