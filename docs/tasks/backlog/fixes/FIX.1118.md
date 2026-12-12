---
id: "FIX.1118"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1118 — A cave crystal formation stands on open ground at Rocky Hills (113543); flat untextured stone blocks to its west
## Goal and scope

The user: "crystals?? and the stone west also look not so good". A crystals cluster is the cave formation kind; it stands only where
its kind's `terrain` in data/props/rules.json says (TUNNEL, CAVERN, INDOORS), whichever path names it (a reading, a word rule, a flag set).
Owned paths: data/props/rules.json (kind `crystals`), tools/props_bake.py (`stands_there`).

Fact and owner: where a prop kind may stand, by terrain: the kind's `terrain` in data/props/rules.json, read by tools/props_bake.py.

## Acceptance

- No crystals prop in an open room: the props layer drops 10 rooms' crystals (113543's "Flecks of mica and quartz" among them); caves keep theirs.
- The bake report counts what it left out ("kinds left out off their terrain").

## Validation

tests/test_props_bake.py `test_a_kind_with_a_terrain_stands_only_there`; props layer rebaked (tools/props_bake.sh); quick_gate.

## Decisions and evidence

Cause: the AI reading (rr-7) read "Flecks of mica and quartz reflect even the faintest of lights" as a `crystals` row; the word rule
crystals-desc already kept crystals to caves, but the reading path had no such limit, so the cave cluster stood on open hills.
The flat olive blocks west are the Kenney nature kit's tall rocks (`tors` pool, rock_tallH/I/E/J) in TerrainDressing.dress_high_country:
held by FEAT.399 item 4 (retire the kits' dressing rocks), not fixed here.

## Handoff / resume

Updated: 2026-12-12
Implemented: kind `terrain` limit for crystals; one guard in the props bake for readings, word rules and flag sets.
Validation: test_props_bake 105 OK; props layer 10 rooms changed (crystals only).
Next action: quick_gate, hand over.
Blockers / unverified: the stone blocks: FEAT.399.

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| f2dded3b89f871b9ab10bfd2308448f4 | 113543 Rocky Hills | "crystals?? and the stone west also look not so good" | `<keep>/finds/request-pictures/f2dded3b89f871b9ab10bfd2308448f4.webp` |

Arrived 2026-12-12T10:34:31Z, install 10947ad3, client 0.2.0. Picture: on open rocky ground a pale blue crystal cluster on a grey disc (a cave formation model) right of the body; to the west three flat-topped olive blocks with no texture, like untextured standing stones.
