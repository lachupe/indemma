---
id: "FIX.308"
kind: "fix"
status: "done"
priority: "P1"
area: "presentation/icons"
legacy_id: "FIX.308"
owner: "unassigned"
stage: "fixing"
branch: "feat/icons-rivendell-minhiriath-1130"
stage_note: "steps 1-3 in data, waits for the package bake and pictures"
---

# FIX.308 — City icons stand on a bulky plinth strip and carry their own hill (Bree; Fornost likely)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: the Bree city with its hill is the P7 prototype the user ordered. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The user, 2026-10-28, on the Bree prototype captures (`~/mume/storage/captures/bree-proto-2026-10-28/`, branch
proto/bree-hill): "the bree icon is quite cartooney, but thats fixable. Problem is, it has the Bree Hill right in it";
"The city icon sits on this bulky thermopaste like glue strip. This looks bad. I think fornost has the same issue."

Seen in `after/f-hill-low-orbit.png`: the Bree icon is a green dome over the town on a stacked slab, which reads as a
model floating on a plinth, not a town sitting in the land; the dome is the icon's own hill.

Fix at the source (the icon/front look of a displaced town space, wherever its plinth and dome are built): an icon
sits into the land (its base follows the land at its cells, no strip or slab showing), and carries no terrain of its
own: the hill is the land's (FEAT.137: the overworld land carries a hill's mass). One rule for every town icon; check
Fornost and the other town icons.

## The underlying layer: what it was and the fix (2026-10-28, branch fix/bree-hill-icon)

The "thermopaste" strip was `ModelFooting.seat()`'s foot of rock (`add_foot()`, the kit's `night_crag_foot`, grey): every
free-standing portal model stood LEVEL on the highest ground under its footprint (16 units for a town) with a crag down
to the lowest ground. Measured with `tools/town_footing_probe.gd` on main: Bree 1.57, Fornost 5.21, Hobbiton 4.81, the
village at In a Small Village 24.1, Tharbad 1.32, the Grey Havens 0.92, Homestead Road 0.68, the Dwarven Halls 4.80.

Fix: a whole settlement (`ModelFooting.SETTLED`: town, village) standing free on the land is SINK at the land under its
middle and draped (`Placement.drape()`): every vertex follows the land under it, its walls keep their height over it,
no foot. Rule tests: `settled_drape_smoke` (fast, a walled town on a made-up slope) and `placement_contract_smoke`'s
`judge_settled()` (every town/village icon met on the map: SINK, no foot, draped). Captures:
`~/mume/storage/captures/bree-icon-2026-10-28/{before,after}/` (bree-above, bree-low-sw, bree-road-west, fornost-low,
fornost-above).

Left: (1) the Bree icon is the Meshy `Bree_Village.glb` (hand `model` of space:bree), which carries its own green dome
and a thin base of its own: the model's terrain, gone with the new model (step c below); (2) towers and houses keep
their LEVEL foot (Fornost's Old Castle tower on its dark crag, seen in fornost-low); (3) icons on a room's floor
(Ost-in-Edhil, `stands`/inside) keep theirs.

## Plan: the Bree city with its hill (the user, 2026-10-28)

The user, on the view from above with 118170 selected: "About bree hill. This room could be squeezed north a tiny bit.
And the hill could be placed so that it blends with the city OR the city icon could take 1.5 rooms with a big chunk if
it being a hill. So, first do the instance of the city with the hill and I mean with the outside of the city part of the
hill, then take a screenshot and create a proper model with the hill which will then be placed in 1.5 rooms. We got to
fix the ugly underlying layer though"; then "The bree hill could in fact take a whole room and the 118088 may accomodate
the "north of bree hill" squeezed in". Earlier: hill option A (walkable, about +9); the icon sits where the city is.

Done tonight (step 0): 118170 "Field North of Bree-hill" from (213,-77) to 1 x 0.75 cells at y -76.75..-76.0 (middle
213,-76.375), 118088 "Light, Sloped Forest" to the north half of its cell, 1 x 0.5 at y -76.0..-75.5; spec
`tools/place_by_hand/bree_hill_field.json` (tag bree-hill-field). Per cell:

| Cell / rectangle | Before | After | Exits checked |
|---|---|---|---|
| 213,-78 | Bree icon (space:bree, front 117063 west) | unchanged | 117063 west -> instance (as before) |
| 213,-77 | 118170 Field North of Bree-hill | free but y -76.75..-76.5 (118170's south quarter); for the icon (step d) | - |
| 213,-76 south half + 213,-77 north quarter | 118088 / 118170 | 118170, 1 x 0.75 | 118170 north -> 118088 meets at y -76.0; east -> 118169 Village Trail (pipe-weed miniature in 214,-77) meets along y -76.75..-76.5 |
| 213,-76 north half | 118088 | 118088, 1 x 0.5 | 118088 east -> 214,-76 (4961705) meets; south -> 118170 meets |
| 212,-77 / 214,-77 / 212,-76 / 214,-76 | Dusty Plains / pipe-weed miniature / Light Forest / Woodland Trail | unchanged | `place_by_hand.py check`: only the pre-existing 117063 -> Bree portal line |

The rooms move at load (hand layer); the land's paint and heights under them follow only after the next bake (no
release run for this).

Steps, in the user's order:

- **(a) The Bree instance with its hill, the outside part included** (FEAT.137 P7, relief inside instances; T1).
  Code: the instance's floors (`src/shared/map/space_floor.gd`, `LocalSpaceRoot`/`InstanceSurround` for the land round the
  town inside the instance, `src/runtime/world/instance_surround.gd`), the per-space relief solve of P7, buildings on the
  floors (`tools/found_gd/rooms/map_buildings.gd`; lesson 3 of the prototype: houses must stand on the floors), the hill facts in
  `indemma-knowledge/proposals/landmarks-2026-10-28/bree-prototype/`. Size: the hill's crest about +9 over the road
  (option A), Bree-hill 117065 "approximately four hundred feet tall", the crest through Westhill, the north slope
  (Sapo's Smial 119462, Oak Hill Road, Shady Grove 119752) up, Placid Pond and Slow Creek lowest. Reference: branch
  proto/bree-hill @ 2bf5a3ee5 (use `at` floors, not `above`). L; first.
- **(b) A screenshot of it**: `tools/world_capture.gd` off screen (xvfb), orbit views over space:bree from outside the
  wall and from the hill's north slope, into `~/mume/storage/captures/`. S; after (a), for the user's look.
- **(c) A proper icon model of the city with its hill**, made from (b)'s look: now generated or kit-built
  (`src/runtime/rooms/town_model.gd` grows a hill: the walled town on the hill's south flank, the crest north-west, the same
  seed; the hill is the model's own mass but meets the land at its edge, no base, draped by `Placement.drape()`);
  Meshy after the credits reset (~11-06): a brief from (b)'s capture, then `EntranceModels`/the hand `model` of
  space:bree replaces `Bree_Village.glb`. The model carries the hill only within its footprint; the hill round it is
  the land's (FEAT.137, FEAT.55). M.
- **(d) Placed over about 1.5 rooms** so the overworld hill and the icon blend: the icon's footprint (`space:bree`
  portal `size`/`at` in `data/overlays/layout_hand.json`, `LayoutPlacement.fit_units()`) from 1 x 1 at 213,-78 to
  1 x 1.75 over 213,-78 and 213,-77 up to y -76.75 (the cell 118170 left, "a whole room"); the bake's height field
  (FEAT.55, `bake/`) raises the land round the icon to the hill (the crest at the icon, not cells away: lesson 4
  of the prototype), so the model's edge meets the land's slope; a trial bake with `verify` and captures, then the
  user's look; one release with the next batch of land fixes. Check first: the pipe-weed miniature (214,-77) and the
  Combe fields round the icon (lesson 2), FIX.307's warp anchor at the icon. M; last.

Order: (a) -> (b) -> (c) -> (d); (c)'s generated model may start beside (a) since it reads only (b)'s look.

## Rivendell's icon (2026-10-29/30)

Rivendell's outside (space:rivendell-2) is a hand model, `Rivendell_House.glb`, on a "gate" icon, so the settled drape
passed it by: it stands LEVEL on the moor rim with the crag foot down into the Bruinen gorge, which runs through its two
cells (386,-76)..(387,-76); (387,-76) is the deathtrap 7136 Roaring Waterfall. Tried on branch fix/rivendell-settled @
378844625 (pushed, NOT to land): a hand `footing` "settled" draping it like a town. The foot went, but the house draped
over the gorge came out torn and stretched (captures `~/mume/storage/captures/rivendell-icon-2026-10-29/{before,after}/`,
riv-low-s, riv-low-e). A single house is the wrong model for a valley.

The user, 2026-10-30, chose a model of Rivendell as a place: the house on its north-bank terrace, the one railless
arched bridge, the falls at the east end, the south wall's zigzag path, set into the gorge the land already has. Thing
`building:rivendell-valley` (data/things, briefed); its four views (south, north, west, east) are the ChatGPT bulk batch
`rivendell-1` (keep/images/bulk/rivendell-1, the user runs it); then Hi3D multi-view on its free credits (or Meshy
multi-image), Meshy remesh, the hand `model` of space:rivendell-2, placed at the gorge's rim level, captures. Facts:
`~/mume/storage/research/rivendell-2026-10-29/DOSSIER.md`.

### The valley in the game (2026-10-30, the user: "I'd try to use the candidate model first, including solving the base issue")

Hi3D (three views on v2.1 kept the layout; four views and v3.0 drifted), Meshy remesh to 41574 triangles. Branch
feat/rivendell-valley-icon: a space's hand `footing` "cut" (GroundEdges.cuts_land()) cuts a hard hole in the land under
its footprint (land_owns_foot() and blends_with_land() false: the mask's 255, discarded), lays no plate, and
ModelFooting.seat() sinks the model till its banks' top (`model_rim`, a share of its height) meets the mean land along
the footprint's edge (rim_ground()); no foot. Rivendell: model_rim 0.68, model_scale 1.25. Captures
`~/mume/storage/captures/rivendell-icon-2026-10-29/valley-{1,2,3}/` (1: seated at the lowest land, the land's river
covered it; 2: by its banks, a fringe of the land's water round it; 3: scaled 1.25, close-ups riv-close-s/-e).

Then (the user: "Square the model"): the model squared in Blender (its outer banks stretched to its rectangle,
keep/hi3d/rivendell-valley/v21-views3-remesh40k-squared), and a portal's model honours `model_scale` (it reached only a
miniature's shell): at 1.1 it fills the hole, no open corner or fringe (captures valley-4, valley-5). Fornost next as a
rectangular tile from the start: thing building:fornost-tile, batch fornost-1 (2 cells (217,-28)+(218,-28), the Old
Castle, the ruins and the town; storage/research/fornost-2026-10-30/DOSSIER.md).

Was left before the squaring: the oval model leaves the rectangular hole's corners open (dark, straight-edged, mostly west): a model filling
its rectangle (trimmed square, or the hole following the model's outline) or a larger scale with the falls kept in the
hole; the model is only in the arch worktree (assets/town/hi3d, from keep/hi3d/rivendell-valley/v21-views3-remesh40k):
a store pack before landing; textures 4096 px (1024-2048 for the game?). Then Fornost the same way (the user).

## The land to the lore, then the icons (2026-10-30/31, branch feat/rivendell-valley-icon)

The user, 2026-10-30: "get the terrain right ... there is a hill next to fornost. Bree Hill next to bree. There must be a
valley right at rivendell ... adjust the terrain, get it right to the lore. Then we will have to consider how to place city
icons"; "I guess you can throw away the generated model" (Fornost's Hi3D tile: things building:fornost-tile not-needed). A
model made from pictures brings its own ground at its own scale and cannot fit our land; the land comes first. Six trial
bakes on arch (`storage/bake-runs/lore-land-2026-10-30/`, captures `storage/captures/lore-land-2026-10-30/`):

- **Fornost.** The rooms west of the palisade put the Old Castle "on a high hill to the south-west" (3935), "on the cliff
  that towers above you to the west and the south" (3934); the park's cliff "about a hundred yards straight up" (3851); from
  outside its door is north of 116642 Stony Hill near Fornost, whose neighbours call it "a small hill": the hill's outer foot
  (the user chose "Spur of the castle"). Land: LH.6 the castle's granite hill on (217,-28), 20 high, steep east toward the
  town; HS.59 Stony Hill at 15.5; LH.7 holds the hollow between the hill and the ruins' miniature at their level (15); the
  hand side line `fix308-fornost-castle-hill-granite` (rock_slope on 116642 north, 3950 east, 116754 south) makes its faces
  rock, which the bake takes from the rooms either side of a face's edge (the cell has none); RH.2 its granite grey. Icons:
  space:the-old-castle on the whole cell, the overgrown watchtower as its keep (model_scale 0.7) in the ruins of its walls
  and roofless houses (`model_ruins`, TownModel.ruins()), laid on the hill (`footing` draped: no land cut, no plate);
  space:fornost-erain its walled town again in (218,-28) with a great gatehouse (`town_gate` great,
  TownModel.great_gatehouse(): tall towers, the room over the gate, the portcullis). The horizon's city and keep stand on
  those cells (data/landmarks.json, `inside` their old boxes; FEAT.137 T8).
- **Bree.** The user: "place a hill 1n of current bree city room" (118170 squeezed north on 2026-10-28). LH.5 on (213.15,-77),
  11 high (about 6 over the town; "a bit too high" at 17), HS.92 117759 Dusty Plains its west foot at 7.5 (the steep drop drew
  a bare white face), HS.77..91 the pipe-weed miniature beside it level at 9.25.
- **Rivendell.** The South Fork from the Ford in the Bruinen (7066) falls into the valley at the Roaring Waterfall (7136)
  and leaves west by the Rapids (6969): HS.60..76 the High Moors round the tile raised to a rim 19..22.5, about 10 over the
  river, the moor rising to it from the Path to the Misty Mountains; the river never rising downstream (7064, 7135 at
  10.8; 6969, 6945 at 10.5). 6969's east side, the valley's mouth, an open water side (land_hand.json): the bake had banked
  it a storey high and the room stood as a walled pool beside the tile.
- **Every river** (the user: "rooms are often looking like they are disconnected lakes"; asked: every river, everywhere):
  water_shape.water_core_mask(river=True), a river reach's room stands 0.42..0.67 of its core box's half sides (a lake's
  0.7..1.15), joined by the channels.

Left: the Bree icon is still the Meshy Bree_Village.glb with its own green dome (FIX.308 step c); Rivendell's model seated
on the new rim (`model_rim` tuned to it) to be looked at in the game; the castle's ruins ring reads only at the hill's
west foot.

## Acceptance

- No town icon shows a plinth or strip above the land around it (a rule test over the icons: base within a small
  distance of the land at its cells).
- The icon's model has no terrain of its own; the user's look at Bree and Fornost.

## Validation

Captures of Bree and Fornost from the road (the prototype's views), the user's look.

## Decisions and evidence

Related: FEAT.137 (landmarks, the Bree prototype's lessons), FEAT.119/FEAT.130 (how icons and miniatures stand).
- The user, 2026-10-31: the city icons stay as they are until the Meshy subscription renews (about 2026-11-06); then
  the new models are generated (step c). Nothing to do on the icons before then.

## Handoff / resume

Branch feat/rivendell-valley-icon (handed to the Coordinator 2026-10-31): the valley icon and the land to the lore above;
the Rivendell model in the town pack (assets/town/hi3d/Rivendell_Valley.glb and its two maps, pushed with the
Coordinator's word). Trial bakes: base and round 6 in `storage/bake-runs/lore-land-2026-10-30/`, verify 0 FAIL on round 6.
Landed on main in c3323ec6c; the land shipped in release bake 2026-10-31b (67bcf164f), found.json refreshed in its first
pass.
Next action: after the Meshy renewal (about 2026-11-06), step (c): generate the Bree icon model from (b)'s look, then (d).
Meanwhile the user's look in the game at Fornost, Bree-hill and Rivendell.
Blockers / unverified: step (c) waits for the Meshy subscription (the user's decision, 2026-10-31).

## The user's decision, 2026-11-29 (Cities Icons session, on the re-study storage/cities-icons/rivendell-study-1129.md)

"About rivendell - yes, retire the model and i guess prepare the valley according to the lore." So:
`assets/town/hi3d/Rivendell_Valley.glb` (the Hi3D trial, MAPEDIT.903 "completely distorted") is retired as Rivendell's look;
the world side becomes the valley the lore gives: the Bruinen in a deep gorge stepping down in falls (data-driven with
bake/water_falls.py; the water is lowered, never the banks raised), the House on a shelf on the north bank as a composed
gem of installed parts, the railless stone bridge and the switchback path where the exits are. Rapids: no rapids look
exists yet (RAPIDS only narrows the channel and colours the minimap); a white-water look needs its own ticket.
Still to decide with the user before building: the drawn valley depth (the study suggests one number between 20 and 30),
instance vs open land (the study recommends keeping the instance), the far-view icon (optional, after the first pictures).
Queued after Bree (goal A order: Fornost, Tharbad, Bree, Rivendell); no code before Bree lands.

## Verdict on the s1129g pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1129g, main f5d0a4581)

Bree landed (gem.bree, the hedge and dike ring, LH.5 round 7, the street heights inside, buildings on their streets).
- PASS, to the user: the West-gate (117097-eyes90): two stone gate towers with a timber gallery set in the laid hedge, the
  hedge running off both ways; the town from the east road (117063-eyes270): stone and timber Bree houses behind the hedge,
  the gatehouse beyond. Tharbad's control (11602-eyes0) is unchanged.
- FAIL, back to fixing: Bree-hill. It reads as a small bare grey rock knob right north of the town (118170-play, bottom
  middle; bree-wide-from-SW: a dark grey patch north of the icon), not as the long gentle grassy rise from the town to a
  top far off with a steep back the user asked for; from the wide views the town sits on flat farmland. Both gates are
  flanked by bare grey-brown earth slopes (117097-eyes90, 117063-eyes270). Cause (measured): the cells round Bree are
  nearly all room plates the summit never raises (the roads 117097 and 117063 at about 4.9, the pipe-weed field's sixteen
  rooms at 9.25, 118170 and 118088, gem.bree's bed), so the hill only has the free strip of cell (213,-77) to stand on and
  the face kinds paint that short steep lump as rock. A hill that big needs the rooms on it to climb with it (heights for
  118170, 118088 and the pipe-weed miniature on its flank) or more free land: the user's call, given the hill was lowered
  twice on 10-30.
- Inside (117094, 117064, 117672, 117707 eyes): streets and houses stand together (no house below its street), but the
  street views do not show the climb readably; 117707-eyes180 has a slanted roof slab hanging in the air over the wall at
  the right (to check: a raised house's kit roof). The plain kit houses on sand are the instance's look from before.

## Work 2026-11-29 (Cities Icons, branch feat/icons-rivendell-minhiriath-1130; ADR 0171)

Steps 1-3 of the Rivendell plan, data only, not baked (the Coordinator bakes in a package):
- Step 1, the gorge's water: the South Fork pinned downhill westward round the Ford (HS.801-808, HS.73-74: 7181 14.3 to 7135
  13.85); the great fall at the Roaring Waterfall 7136 (LM.rivendell-falls fall fact 7135 to 6969, drop 4.0) and the rapids a
  real step (6969 to 6945, drop 1.2, a curtain); 6969 9.8 and 6945 8.6 (HS.75-76), the reach downstream let down to 8.6 over the
  Meeting of the Forks (8.2). Rim rooms keep their floors (HS.60-72). Depth reached: about 12.7 from the Massive Spur 7058 (22.5)
  to the pool under the falls, about 8.7 above them; ~40 needs the rims and moors raised or the lower Bruinen sunk (the
  user's call, ADR 0171 Consequences). The caps checked: canyon_gorge GREAT_DEPTH (a bridge's memberless gorge) and the
  fall_depths do not bind here; the trench depth (tools/land_trench.py DEPTH_MOST 19) is not the limit either: the water is.
- Step 2: gem.rivendell-house (gems_hand.json), an away instance front of space:rivendell-2 on the vale cell (386,-76), a 13 x 4
  shelf offset 5.5 north of the river's channel at level 14.0, parts town_rivendell_house (Rivendell_House.glb, a new piece row
  for the installed town model, scale 7, front south), two weathered stone flights toward the rim, the Elven arch.
  tools/gem_fit.py: LAID. space:rivendell-2 lost the trial model (spec tools/place_by_hand/rivendell_icon_1129.json, replace).
- Step 3: the railless pale footbridge (single_footbridge_stone, scale 4, north-south) over the channel west of the House, a part.
- Pictures after the bake: the gate from the ford side (7066), the gorge from the rim (7058, 119699), the House shelf (from 6977),
  the bridge (from 7487), one wide view over (386,-76).

## Work 2026-11-30, round 9 (Cities Icons session, branch fix/bree-pads-terraces-1130)

The s1129k pictures (laptop, shots-s1129k): the hill rose, but Bree's villages (Staddle 5.6, Fields of Combe 5.1, Field of
Pipe-weed 9.7) stood as flat shelves at its foot. The user (2026-11-30): "Step a village on a slope" (ADR 0180): a miniature on a
slope steps, each room at the land's height under it (bake/surface_plates.py terrace_steps(), kept by bake/miniature_levels.py).
The pipe-weed statements HS.77-91 (9.7) are dropped so it steps. With FIX.703 (no square pads under the houses). To check live:
117864, 118088, 118170 play view and a view from the Pony up the hill.

## Work 2026-12-01, round 10 (Cities Icons session, branch feat/bree-houses-climb-1201)

The user, 2026-12-01, to the Coordinator, asked "the rooms round the summit climb with it, or more free land?": "I'd say let the houses
climb a bit". The pictures on main (storage/cities-icons/breehill-1201/sheet.jpg) and the baked floors show the rooms already climb
(rounds 8 and 9: 118170 at 12.0, 7 over the road; 118088 9.7; 117864 7.35; the pipe-weed miniature 10.0 to 12.3) and the streets
inside Bree rise from 0 to +6; only the town seen from outside (gem.bree) stood all on its level pad at the road. Asked which houses
should climb (options outside, inside more, both, nothing), the user chose "Outside houses step". So a composed gem's part takes a
`rise` (0 to 2.4 over the bed; GemSchema.RISE_MOST, hand_layers.RISE_MOST) and stands on a terrace of laid stone that wide and 0.6
more round it (GemStand.terrace()); gem.bree's three north houses step toward the hill: the timbered house north-west 0.6, the Bree
row north 1.1, the Bree row north-east 1.6. The gates, the road and the south houses keep the road level. Tests: the rise cases in
tests/fixtures/gems_rows.json (both readers), the terrace in tests/gem_stand_smoke.gd. Pictures after the package's bake: gem.bree
from the south-west and from the road east of the town.

## Work 2026-12-01, round 11 (Cities Icons session, branch fix/bree-no-terrace-1201)
The user, on the round 10 pictures: "Bree east gate looks trange with that chunky square piece the house stands on. Better without
this thing then with ti." Asked whether to raise the land inside the pad (a bake change) or lower the houses, the user chose
"Lower the houses". GemStand.terrace() is gone (no block under a part); the rises are 0.2 / 0.3 / 0.4 (timbered house, Bree row
north, Bree row north-east), within the models' own base. Undo: the rises back to 0.6 / 1.1 / 1.6 brings the floating back; drop them.

## Work 2026-12-01, round 12

The user, of the east side of Bree's icon (after-s1201l pictures): "Why doesn't east gate of bree have the dike or this brush
wall?". - gem.bree's `enclosure.open` loses ["east", 2.0, 7.5]: the hedge now runs on both sides of the east road's opening. Only the
  north span stays open, for the hill.
- The dike does not show because it is a land cut finer than the land's grid: FIX.773.
- Room 117063's south side already carries a hedge (readings_sides). Room 117097's words put its hedge only toward the icon,
  so there is no outside side to add.

## Work 2026-12-01, round 13

The user, on the round 12 pictures (after-breehedge): "Better, but looks quite open still. Northern part too".
- gem.bree's `enclosure.open` is now empty: the hedge closes the north side too, the hill notwithstanding.
- "Quite open still" also points at FIX.773: a hedge that runs on past the icon, and the dike.
- Correction: round 12's note said the user wanted the hedge "running up to the gate and past it". That was the Coordinator's
  reading, not the user's words. The user said only "Why doesn't east gate of bree have the dike or this brush wall?".

## The user's verdict (2026-12-12)

> "This is obsolete"

Closed as obsolete.
