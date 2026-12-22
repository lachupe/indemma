---
id: "MAPEDIT.79"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.79"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.79 — The Angmar Burial Mound north of 7589: a smaller, better hill model squeezed into 7589's cell, an ordinary instance entry

Request: the user, 2026-10-20: "the burial hill needs replacement with a better model. And smaller one. I mean 1n of 7589. Squeeze
it in the same room, make a usual instance entry for now."

Rooms / stable keys (MMapper x,y,z from adra.xml; area the Ettenmoors):
- 7589 Strange-looking Hill mume:12206087 (398,-54,0), FIELD; north -> 116217 a hidden DOOR, south -> 7590 Foggy Plain;
- 116217 Entrance to an Angmar Burial Mound mume:14167223 (398,-53,0), INDOORS; down -> 7587;
- the barrow behind it (9 rooms with 116217): 7587 Inside an Angmar Burial Mound mume:6174688, 7586 Dark Tunnel mume:6615565,
  7580 Before a Portal mume:8624503, 119700 Grave mume:11309120, 7581 In the Grave mume:13497957, 7582 Deep beneath the Grave Vault,
  7584 In a Cramped Crawlspace mume:3830400, 7585 Under the Sarcophagus mume:5898530 (all 395..398,-52..-50).

Found (2026-10-20, adra.xml and origin/main 94facae12; nothing changed yet):
- found.json draws the barrow as `cave:mume:12206087`, display "portal" with a door icon, a 2x2 entrance block on (397..398,-53..-52)
  north of 7589 ("drawn as a barrow"); pandora.json also places the barrow's rooms (frame `cave:mume:12206087`) and its doors B1/B2.
- The words: 7589 "Now you have found the place where all this fog comes from. The hill is about twice as high as an average human
  and its surface is smooth and black. Strange red glowing runes are written on the hill. The hill doesn't look natural at all ...
  This hill is surely a magical construction."

Expected result: the 2x2 barrow block gone; inside 7589's own cell, on its north side, a small mound (about twice a man's height)
with the hidden door north into it, entered as the usual instance entry for now (116217 and the rooms below inside the instance).
The model is new: a smooth black, unnatural mound with red glowing runes, in a foggy plain, Angmar, muted. No current model fits,
so it goes on the generation list (Tripo for a non-humanoid prop, with the user's yes on list and price) with this description;
until then the smallest fitting barrow/mound model stands in, scaled to the size above.

Provenance / undo: hand overlay entries citing this ticket (the space's display and entrance, the stand-in model), each removable.

Acceptance: 7589 north leads through a door in a small mound inside 7589's cell; no 2x2 block in the land; the model request filed.

**2026-10-24 audit:** 7589 moved to (397,-54) in the BRUINEN-SHIFT (layout_hand.json); re-read the cells before building; the mound model is a notable-place model.

**2026-10-24 map-edit pack (after the Pandora retirement):** done, the instance entry. Cells re-read: 7589 Strange-looking
Hill stands at (397,-54) since the Bruinen shift; its north way leads into the barrow, now a hand space (the retired
Pandora values in data/overlays/layout_hand.json). Written there by hand on space:entrance-to-an-angmar-burial-mound:
`display` instance, `origin` hand, an `evidence`, and its front Portal `mume:12206087 north` at (397, -53.75), size 0.4 x 0.4:
inside 7589's own cell against its north side (was the 2x2 block at 397.5,-52.5 north of it). Undo: drop those four keys.
Proofs: space_dump --all 2 differences (this space's Portal and record), --walker 0. Not by place_by_hand: its `--force`
apply dropped the space's retired Pandora fields (rooms, note, floor, name), so the keys were set directly (the spec text
kept in storage/tmp/mapedit-pack/mapedit79_burial_mound.spec.json). Model follow-up, not built: a small smooth black
unnatural mound with red glowing runes in the foggy plain (Tripo, with the user's yes on list and price); until then the
instance's ordinary Portal model stands in.

Model request: `prop:burial-mound-angmar-runes` (new, P3) in docs/model-requests.md (2026-11-15)
