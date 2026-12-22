---
id: "MAPEDIT.34"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.34"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.34 — Fornost's Old Castle: a decayed castle with a tower where the instance begins (3986), not a huge roofed building; straight walls on the Sloping Path (3976); The Dungeons (4008) under the land

## Request

Request: the user, 2026-10-15, in the game with three screenshots: (1) from Stony Hill near Fornost (116642), a huge
square building with a dark hipped roof beside a walled village model: "Also this huuuge building like out of nowhere
makes no sense here ... If anything, it should be the ruins part of the fornost. Like there should be an icon of a
ruined tower, not too big, but very prominent. 3986 is the beginning of the instance which should be literally where
this silly building stands. decayed castle with a tower." (2) Sloping Path to the Old Castle (3976): "The straight
walls on the second screenshot do not help either" (hedge lines and raised plates on cell lines, a long straight dark
edge). (3) The Dungeons (4008): "some terrain covered the rooms completely".
Rooms / stable keys: On the Castle's Drawbridge 3986 (mume:12476201), the instance's way in; Sloping Path to the Old
Castle 3976 (mume:8687846); The Dungeons 4008 (mume:11736986); Stony Hill near Fornost 116642 (mume:14805664).
Also the user: "4015 and 4016, 4016 should be still in the same instance as 4015 and they should be next to each
other. This is krakens lair after all!" and "this whole zone, up to krakens room, should not be part of fornost
instance (i mean starting with 3986)": the Old Castle from 3986 to the Kraken's room is its own instance, separate
from Fornost's; 4015 and 4016 in it, side by side.
Expected result: the Old Castle drawn from outside as a decayed castle with a ruined tower (an icon/model not too big
but very prominent) standing where the instance begins (3986), no huge roofed building; no straight walls or plates on
cell lines along the path; the dungeon's rooms not covered by the land.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: none (its own scope); branch `old-castle`, worktree `.claude/worktrees/agent-ac9c6ad1d9704806e`.
Map identity: adra.xml (`/home/aza/mume/adra.xml`) for the probes and the pictures.
Authoring frame / displayed frame: the world (the portal's footprint, anchored on 116642); the Old Castle's own frame
`space:mume:12476201` (its rooms, laid out by its local layout as they were inside Fornost's).

The zone (adra.xml, from 3986, not west past 3985, not past the stream): On the Castle's Drawbridge 3986 (ROAD; east
3989, west 3985, down 3988), Inside the Gates 3989, Below the Drawbridge 3988 (FIELD, the dry dike, its door north into
the Guards' Quarters 3987), The Room of the Gate Guards 102599, Road inside the Walls 3992/3991/3996/3997, In the Small
Tower 102600, On the Battlements 102606, Ruined Battlements 102615, The Old Barracks 3999, The Square at the Castle 3998,
Behind the Gate 4000 (hidden door), The Great Hall 4001/4002/4004/116156, The Dark Passage 4006, The Winding Staircase
4023/4024/4025, The End of the Winding Staircase 4022, In the Damp Cellar 4010/4011/4012/4013, The Dungeons 4008, In a
Prison Cell 4007/4021, The Prison Keeper's Chamber 4009, By the Stinking Pool 4014/4015 (4014 behind a hidden door down
from 4012), In the Stinking Pool 4016 (WATER: "large is its inhabitant too", the kraken's room), The Large Hall in the
Tower 4027/4028/4029/4030, On the Balcony 4026, The Secret Staircase 4031, The Tower Room 116158, The Hidden Room 4034,
The Top of the Tower 4033; past the kraken In the Quick Stream of Water 4017 (no server id), one way down to In a Small
Pool 4018 and the Low, Damp Tunnel 4019/4020 into Fornost's park (3852).

Before: 43 of them (all but 4016, 4017) were rooms of Fornost Erain's hand instance `patch:mume:1685212` (portal, town
icon, anchored at Before the Gates 3373); 4016 and 4017 stood alone in the world at their MMapper cells (201,-20),
(202,-20). The path rooms 3976, 4035, 3984, 3985 are the ruins' miniature `space:mume:13322210` (A077/MAPEDIT.29).
The huge building: a VacatedMass (`MapWindow.build_mass()`, a hole of `SpaceNesting.holes()`) in the cell (217,-28)
that the Decaying Waystation (116656) left when the rule's house `house:mume:519189` (116655 Farmhouse, 116656) was
drawn inside its anchor 116657: a closed walled block with a hipped roof, two of its sides footprints (Fornost's at
218,-28, the ruins' at 216,-28). Not the castle, not a room.

Edit / owned layer entries (data/overlays/spaces.json):
- `space:mume:12476201` "the Old Castle" (new, origin hand, written by `tools/place_by_hand/mapedit34_old_castle.json`):
  the 45 rooms above, display portal, anchor 116642 Stony Hill near Fornost (mume:14805664) side north, footprint
  `{"at": [0, 16], "size": [12, 12], "facing": 270}` (the middle of (217,-28), its door west towards the ruins and 3985),
  model the overgrown watchtower (`res://assets/town/meshy-mannish/Overgrown_Watchtower.glb`, the `ruined_tower` look's
  model, as MAPEDIT.28; a hand model fills its footprint with no height limit, so 12 rather than 16 keeps it about a
  cell high). Not anchored on 3985: a space's parent is the space holding its anchor, so on 3985 it nested in the
  ruins' miniature and stood at its scale (0.09), and the hole stayed (the adviser, Opus). 3985 east to 3986 is a way
  into it as it was into Fornost's (RectIndex.crossing()).
- `patch:mume:1685212` Fornost Erain: its hand `rooms` list 224 -> 181 keys (members 171 -> 128), the evidence a
  MAPEDIT.34 sentence longer.
- The rejected rule spaces `compact:mume:15346018`, `keep:mume:11567056`, `tower:mume:13836806`, `tower:mume:6903423`
  ("folded into the Fornost instance"): evidence says they are the Old Castle's now; kept rejected.

Code (4008): `MapWindow.floor_storey()` asks `RoomSky.look_sky_of()` instead of `sky_of()`. The Dungeons (and their
cells and cellar) are under rock by their `look_sky` only (readings_skies.json: a stated sky would take them out of the
hand frame), a storey over the castle's gate storey (key storey 0, storey 1): the window took storey 0 as the lowest
drawn and built that storey's surround, whose rock and land stood over the dungeon's rooms (`--hide=surround` showed
them). The split alone did not fix it (`try1/`). Now the window draws the dungeon's storey alone with its own surround,
as it did for rooms under rock by their `sky`: which storeys are drawn is the look's, not the layout's (B.6 P3b).

Undo: `space:mume:12476201`: remove the entry from `tools/place_by_hand/mapedit34_old_castle.json` and apply it again
(`MUME3D_MAP=... tools/place_by_hand.py apply ...`), or drop the entry from spaces.json. Fornost: put these 43 keys back
into `patch:mume:1685212`'s `rooms` and drop the MAPEDIT.34 sentence of its evidence: ["mume:12476201", "mume:1675344", "mume:8273143", "mume:6903423", "mume:16463677", "mume:2994542", "mume:16465328", "mume:2435603", "mume:11567056", "mume:4754208", "mume:7838906", "mume:13650721", "mume:10322072", "mume:14617128", "mume:430011", "mume:624863", "mume:11736986", "mume:15865506", "mume:3206381", "mume:3005783", "mume:1957452", "mume:8480777", "mume:14085757", "mume:16425849", "mume:1191740", "mume:13836806", "mume:10990430", "mume:6713315", "mume:1036178", "mume:13922832", "mume:16700637", "mume:5712493", "mume:6752915", "mume:15708473", "mume:11819395", "mume:7991517", "mume:14894410", "mume:4606366", "mume:8861506", "mume:3109657", "mume:13525525", "mume:16191827", "mume:10140250"]. The four
rejections: drop their "Since MAPEDIT.34" sentence. Code: revert the floor_storey line and its test rows
(tests/upper_storey_town_smoke.gd "Under rock", tests/big_places_smoke.gd old_castle() and Fornost's count).
Undo restores: Fornost as an instance of 171 rooms with the castle in it, 4016/4017 alone in the world, the block at
(217,-28), the Dungeons drawn over the gate storey's surround.
Dependencies / unresolved choices: MAPEDIT.30 (branch `miniature-land`, unlanded): a merge-tree of this branch with it
conflicts only in CHANGELOG.md, as origin/main with it does. The castle's portal claim at (217,-28) is a claim that is
no standing miniature's, which its `edge_caps()` leaves alone: look at the ruins' east edge in miniature_ground_smoke
after both land.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met for (1) the castle's exterior, (2) its own instance with 4015, 4016 and 4017 side by side, (4)
the Dungeons in view; (3) 3976's straight walls not done (below). `tools/place_by_hand.py check` lists 12 exits that do
not meet, all inside the castle's own layout as they were in Fornost's frame (its storey fallbacks: the cellar beside the
hall, not under it; the Guards' Quarters; In the Small Tower), 4017's way down into Fornost, and 116656's (the house).
Focused checks / batch quick gate: big_places_smoke (Fornost 128; old_castle(): 45 rooms in the world, its rooms in its
frame, 4016 east of 4015, the halls in one frame, (217,-28) its footprint's and no hole); upper_storey_town_smoke ("Under
rock" is now the Old Castle's Dungeons: their storey alone with its surround; with the old `sky_of` line it fails,
`{1: 13, 0: 9}`). Gate: quick_gate at landing.
Found refresh: pending (spaces.json changed: a new hand space and Fornost's members; found.json's writer refreshes).
Visual acceptance: off-screen pictures (xvfb, Forward+, shipped layers, noon) in
`/home/aza/mume/captures-2026-10-15/old-castle/`: `before/` and `after/` `MAPEDIT34-116642-castle`, `-116642-eyes`,
`-3976-far`, `-3976-close`, `-4008-play`, `-4015-play`; after only `-116642-near`, `-3986-play`; before only
`-3976-play`, `-3976-eyes`; diagnosis in `diag*/` and `try*/`. Read: the block is gone, the ruined tower stands between
the ruins and Fornost's town, about a cell high on a footprint of three quarters of one; 4015, 4016 and 4017 are one
pool beside the quay; the Dungeons' floors and walls show, rock round them and the courtyard's ground east. The user's
eye: not yet (docs/visual-checks.md, J-MAPEDIT.34).
Branch / SHA / dirty paths: `old-castle`; SHA in the handoff.
Status / next action / blockers: needs-verification for (1), (2), (4). (3) open, not in this branch (the adviser: a
separate step after MAPEDIT.30 lands): on 3976's path the "straight walls" are the miniature's rooms' soil skirts
(SoilSkirt) hanging from their floors' straight cell edges to land lower than them -- along the footprint's south edge
2.3-2.5 deep to the land of Reedy Plains and Stony Hill (116659, 116642 keep their own texels), and 0.9 inside it --
which at the miniature's 1/11 scale stand a room high; the hedge lines are the closed sides' bands (RoomBands) on the
miniature rooms' cell lines. A scaled footprint level (the open ground's gap shrunk with the scale) was tried and did not
remove them (the skirts reach the land outside and lower neighbours, not the gaps); not kept. Next: the land and skirt
code with MAPEDIT.30's owner (skirts and bands of a small miniature's outer sides; the land round a footprint rising to
it along a wandering line where the world room beside it is lower).

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
