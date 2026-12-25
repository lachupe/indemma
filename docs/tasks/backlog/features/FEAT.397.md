---
id: "FEAT.397"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.397 — Chest models from the item pictures, matched to the room lines by their words
## Goal and scope

Chests in rooms draw the chest the room's words describe. Today the base "chest" prop is Quaternius `Chest_Closed`; generated
chests exist for dwarven (`m1119_dwarven_chest`), elven (`m3_elven_chest`) and a dark iron-bound one (`single_chest_dark_iron_bound`,
in the default pick list); `single_chest_runes_bronze` is installed and placed nowhere. The `chest` rule in `data/props/rules.json`
picks by culture, not by material.

Sources: the inventory item pictures made from the game's own item descriptions (`assets/items/generated/<id>/v001.png`, index
`assets/items/generated/index.json`, each record's `description_evidence` quotes the description). Container pictures: wooden chest,
cedar chest, heavy stone chest, rickety wooden chest, simple chest, wooden crate, wooden box, large wooden box, small box,
inscribed wooden box, small jewel-box, mail box.

Room lines that name a chest: `data/items/room_objects.json` (28 of 495 lines map to kind `chest`; e.g. "A large stone chest
with ebony bands stands here.", "A dark oaken chest, embellished with silver, stands by the wall.", "A granite chest is here,
its sides inlaid with wood."). The 2026-11-03 review (indemma-knowledge `proposals/reviews/chest-models-2026-11-03.md`): about
300 chest room entries over 37 lines: plain wooden about 140, crates about 62, stone about 33, sarcophagi about 25, cedar 12,
ironbound about 12, marble or granite 8, ornate elven 4.

Steps (skills: request-model, create-models, place-assets):
1. Request rows (one per chest): wooden chest, stone chest (also granite/marble by material variant if the picture fits),
   cedar chest, crate, rickety wooden chest; each row names this ticket.
2. Meshy image-to-3D from the item pictures (prop class: goal 3,000, cap 4,000 triangles). PRICE FIRST: the user's yes on the
   count and credits before any call.
3. Review off screen against the picture and the room lines; install with `target` = the chest kind.
4. One rule: the `chest` kind picks by the room line's material and noun words (stone, granite, marble, cedar, oaken, ironbound,
   crate, rickety, elven, dwarven), culture as today where no material is named; the bronze rune chest for lines that name runes
   or bronze. Words over culture; a line with no match keeps today's pick.

## Acceptance

- Every chest room line resolves to one piece by its words; a listing tool prints line -> piece for the ~37 lines.
- No room line naming a material draws a chest of another material.
- Quaternius `Chest_Closed` is no longer the default where a generated chest fits.

## Validation

Unit test of the word -> piece rule on fixture lines; `tools/quick_gate.sh`; one package bake; off-screen pictures of one room
per chest kind through tools/verify_tickets.py.

## Decisions and evidence

- The user, 2026-11-28: "we have lots of chests images generated, exactly as the game describes them, for the inventory, i
  think. You can use them to generate a few real models and wire them in the game with precise targeting."
- Model look rule (decisions, 2026-11-19): stylised, richly detailed, hand-painted; never low-poly.

## Handoff / resume

Updated: 2026-11-28
Commit: this record (branch models/chests-from-items)
Implemented: five chest models installed (catalogue data/props/meshy_kits/chests-1128.json: chest_wooden, chest_stone, chest_cedar, chest_crate, chest_rickety; model.glb of each job, first paint kept, the two repaints not used). Credits spent 95 (five image3d at 15, two retextures at 10, unused). The `chest` kind in data/props/rules.json picks by `facets` (PropLooks.faceted, the reader the statue and mural kinds use): the first row whose words the sentence naming the chest holds (stone/granite/marble, cedar, crate, rune/runic/bronze, rickety/old/broken/rotten/battered, ironbound, elven, dwarven, wooden/oak/box/trunk), then `cultures` (dwarven, elven, orcish as before), else the base chest_wooden (any: chest_wooden, single_chest_dark_iron_bound). Quaternius Chest_Closed left the kind; container_view untouched. tools/meshy_kit/install.py: an `assign` value may be a list (several looks of one kind).
Validation: tests/chest_looks_smoke.gd (fast); listing `./run.sh --headless --script tools/chest_lines_list.gd` (prints each line with the model per culture). Quick gate and handover_check: see the hand-over.
Next action: the coordinator's package bake, then pictures of one room per chest kind (verify_tickets); check the front faces the room (models assumed +Z front, as Meshy makes them; the wall slot turns local +Z to the room).
Blockers / unverified: facing seen in a picture; sizes (heights 0.55 / 0.55 / 0.38 / 0.70 / 0.56).

### Line to model (no culture; the 28 chest lines of room_objects.json)

| Line | Model |
|---|---|
| A big open crate takes up a quarter of the room. | chest_crate |
| A dark chest covered in mildew and cobwebs lies here. | chest_wooden |
| A dark oaken chest, embellished with silver, stands by the wall. | chest_wooden |
| A dark stone chest sits on the ground. | chest_stone |
| A foul chest stands in the corner, stinking of rotten meat. | chest_wooden |
| A funeral chest carved in bas-relief finally draws one's attention. | chest_wooden |
| A funeral chest, carved in bas-relief, finally draws one's attention. | chest_wooden |
| A granite chest is here, its sides inlaid with wood. | chest_stone |
| A heavy chest of oak, banded with iron, stands here. | single_chest_dark_iron_bound |
| A heavy, reinforced chest sits in the corner of the room. | chest_wooden |
| A large chest bearing the faded emblem of a white tree sits here. | chest_wooden |
| A large chest of stone sits solidly here. | chest_stone |
| A large encrusted cedar chest is standing here. | chest_cedar |
| A large stone chest is here. | chest_stone |
| A large stone chest with ebony bands stands here. | chest_stone |
| A long trunk lies on the ground, rotting away. | chest_wooden |
| A musty old chest is here. | chest_rickety |
| A rosewood chest with runic markings stands in a corner. | single_chest_runes_bronze |
| A simple wooden chest is here. | chest_wooden |
| A small box is attached to the post of a vegetable stand. | chest_wooden |
| A solid ironbound chest is here. | single_chest_dark_iron_bound |
| A sturdy crate made of nailed wooden planks sits on the floor. | chest_crate |
| A sturdy, wooden chest sits here amidst the dust. | chest_wooden |
| A wooden chest stands in the corner. | chest_wooden |
| An elegant marble chest sits against the wall. | chest_stone |
| An old and rickety wooden chest stands in a forgotten corner. | chest_rickety |
| There are five wooden crates here. | chest_crate |
| There are two wooden crates here. | chest_crate |

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: f626ecfe2 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-28: f626ecfe2 (old history, came over with the import aed458f614 of 2026-12-01). The bakes have run since; "next: the package bake" is over. Open: an independent review and the named check (tests/containers_smoke.gd and tests/chest_looks_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
