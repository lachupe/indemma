---
id: "FIX.551"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.551 — Rooms named for a hill, mountain or cliff stand on flat land: 46 cave entrances there have nothing to be set into
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

Phase 1 (read-only diagnosis, 2026-11-17) sorted the 46 ways by why the mouth finds nothing behind it:

- **Cause 1, the cave's own cell (30 ways).** The map cell behind the mouth is the cave room's own MMapper cell, emptied
  when the cave moved below; `vacated_levels()` lays it flat at the door's floor. The reading has the relief (hillside,
  cliff foot, mountain); the bake drops it.
- **Cause 2a, the face is asked but too low (4 ways: 13815, 120333, 21575, 113935).** room_land asks for a face between
  the outside room and the room behind, but the solved floors stand only about 1-2 units apart instead of 4.6 (120333's
  hill even stands lower).
- **Falls away (111644).** The room behind is a gully 6.1 lower; there is nothing above the mouth to set it into.
- **Cause 2b, the reading calls the side smooth (10 ways: 105601, 112982, 11338, 118538, 118841, 120981, 13045, 21373,
  780, 98212).** The reading of the side is smooth (or an exit crosses it); only the cave way's own words say hillside or
  rock wall.
- **Cause 3, a map oddity (6087).** The cell behind is the land's own flat ground; the "cave" is an open room far away.

The user's decisions, 2026-11-17:

- **Cause 1 approved** ("raise them"): the vacated cave cell rises away from the mouth when the outside room's form is
  hillside, cliff_foot or mountain: about +3.5 for hill forms, about +4.6 for cliff, ledge or mountain. It slopes and
  blends into the land round it, takes the higher of this and today's level, and cliff_top and trench_rim rooms stay out.
  Approved but parked with the ticket: no bake change until the user is back.
- **Causes 2a and 2b: the user checks rooms by hand first**: "I need room numbers, check this manually and collect my
  thoughts. Park the ticket, I will come back to it. Add a section of like 15 diverse cases with short description to
  the acceptance tool. I will check it and report back." The cases are below; `python3 tools/accept.py FIX.551` shows
  them (a ticket with cases opens at any stage), and `apply` writes the user's comments under "Acceptance DATE: cases".

## Cases to check

Heights are units (a storey is about 4.6). "Behind the mouth" is the land within 16 units past the mouth's side, as
median / 75th percentile / highest above the outside floor; the mouth seats itself on a 75th percentile of 3.0 or a face
of 4.5.

| room | name | way | behind | case |
|---|---|---|---|---|
| 13815 | Vast Grasslands | 13815:north into 13902 Inside a Cave | 13820 Windswept Hill | Cause 2a, field. The cave's words say hill and the hill room is right behind; the reading asks for a face, but the hill's floor stands only 1.8 above the grass. Behind the mouth now: 0.5 / 2.7 highest, so the cave is a small closed rock on open grass. |
| 120333 | Short Brush | 120333:west into 120334 Abandoned Bear Den | 120328 Winding Cliff | Cause 2a, brush. The den's words say hill and the room behind is named a cliff; the reading asks for a face, yet the cliff room stands 1.3 LOWER than the brush. Behind the mouth: -1.1 / 2.0 highest. |
| 21575 | Under the Cliff | 21575:west into 21942 A Natural Cavern | 21576 Clearing at a Cliff | Cause 2a, forest. Name and words say cliff and cliffside; the reading wants a face up to the clifftop clearing, but it stands only 0.9 higher. Behind the mouth: 1.2 / 7.4 highest (one spike, no wall). |
| 113935 | Dark Misty Glade | 113935:west into 114189 Ruined Hall (house door) | 113908 Ancient Ruins in a Dark Forest | Cause 2a, forest, house door. A ruined hall's door that the reading sets into a cliff: the glade is read as a gully below the ruins, but the ruins stand only 1.0 higher. Behind the door: 1.4 / 3.5 highest. |
| 112982 | Low Ridge | 112982:north into 112986 Dry Cave | 112988 Bending Ridgeline | Cause 2b, hills. The cave's words say rock wall; the reading calls the side between the two ridge rooms smooth and they stand 0.2 apart. Behind the mouth: 2.1 / 5.4 highest, just short of a slope. Should a ridge carry a rock wall here? |
| 13045 | Hills of Eregion | 13045:south into 17827 A Small Cave | 13051 Hills of Eregion | Cause 2b, hills. Words say hillside(s); the room behind (also Hills of Eregion, field terrain) is read as a hollow, side smooth, 0.5 higher. Behind the mouth: 2.5 / 6.2 highest, close to the 3.0 slope it needs. |
| 118538 | Narrow Pass | 118538:south into 118539 Miserable Cave | 118576 By a Ruined Tower | Cause 2b, mountains. Words say mountain; the room behind is a plateau by a tower, read smooth and 0.3 lower. The pass's other sides rise 2-12. Behind the mouth: -0.4 / 2.6 highest. Is the cave in the pass wall or toward the tower? |
| 118841 | Short Incline | 118841:east into 119035 Dilapidated Cottage (house door) | 118839 Hills by a River | Cause 2b, field, house door. A cottage door whose words say hill; the hills room behind is read smooth and 0.6 higher. Behind the door: -0.4 / 1.6 highest. A cottage on flat ground, or a door dug into the hill? |
| 780 | Rocky Hillside | 780:west into 781 Bear's Den | 487 Windy Escarpment | Cause 2b, hills. Words say hillside; the escarpment behind is read as a clifftop, smooth and 1.9 LOWER. Behind the mouth: -0.2 / 4.2 highest. The den would face downhill. |
| 98212 | Rocky Depression | 98212:south into 98195 Smelly Chamber | 98193 Highland Boulders | Cause 2b, field. Words say cliff and slope; an exit crosses to Highland Boulders (read as a clifftop), 1.7 higher. Behind the mouth: 1.5 / 1.9 highest. A depression with a low rim, or a real cliff? |
| 111644 | Musky Forest | 111644:north into 111645 Hideous Den | 116013 Wooded Gully | Falls away, forest. The den's words say cliff and mound, but the room behind is a gully 6.1 lower; past it 111572 Densely Wooded Mountains stands 2.6 above. Behind the mouth: 0.3 / 8.3 highest. Where should the den's rock be? |
| 6087 | Rocky Slope | 6087:east into 6090 Rocky End | none | Cause 3, field. The way's words say cliff, but 6090 Rocky End is an open field room placed far away on the map, and the cell behind is this land's own flat ground. Behind the mouth: -0.4 / 0.0 highest. A map oddity. |
| 2212 | Garden | 2212:south into 2207 In a Hobbit Hole (house door) | the hobbit hole's own cell | Cause 1, field, house door. The hobbit hole is read as set into a hillside, but its own map cell behind the door lies flat at the garden's floor (3.6). Behind the door: 0.7 / 2.6 highest. The garden itself is read flat, so the approved rule (outside room hillside, cliff foot or mountain) would not raise it as worded: should it? |
| 16415 | A Mountainside | 16415:north into 16416 Inside the Mountain | the tunnel's own cell | Cause 1, mountains. Words say mountain; the room stands 11 above its neighbours east and south, and the tunnel's own cell behind the mouth lies flat at its floor. Behind the mouth: -2.7 / 2.4 highest. The approved rule raises it about 4.6 (ledge). |
| 6179 | A Vertical Escarpment | 6179:south into 17766 An Abandoned Sheepfold (house door) | the sheepfold's own cell | Cause 1, forest, house door. Name and words say a vertical rock face; the sheepfold's own cell behind the door lies flat. Behind the door: 1.4 / 4.4 highest. The approved rule raises it about 4.6 (cliff foot). |

## Handoff / resume

Updated: 2026-11-17
Commit: fix/flat-hills
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## The finding (entrances session, 2026-11-17)

After FIX.548 (no mound raised alone on flat land) 66 cave entrances were left unseated as "raised alone on flat land" and are drawn as the
small closed rock. A read-only check of all 66 (arch `~/mume/storage/entrances-all/flat-66.md`, the land `lay_all()` measured within 20 units
past each mouth's side) sorted them: 16 truly flat, 4 with relief the measure missed (fixed, fix/mouth-flat-check, landed m1117s), and the
46 below: the way's own words or the place's reading say hill, mountain, cliff or rock face, but the land round the mouth is flat.

The user, 2026-11-17, asked whether to raise this as a land ticket: "Yes, file it". Earlier, on MAPEDIT.574: "The cave 1s states this is a
Hillside cave. There got to be a hill, at least small one in the northern room." The user's ladder for entrances: a hill, mountain or cliff
in the neighbouring room means the entrance is set into it, "no excuse".

This is a LAND question, not entrance code: no entrance rule can set a cave into a hill that is not in the terrain. The entrance side's own
attempt, a small hill raised for the mouth alone (FEAT.305), came out 5 x 24 x 20 units, as massive as the mound the user rejected, and is
switched off (`HILLS_ON_FLAT = False`, bake/mouth_relief.py). Wanted here: the relief these rooms' names and words promise (the relief
reading / land forms for the outside room and the room beyond), so that the mouth finds a slope, bank or face behind its side and seats
itself by the rules that already exist (`relief_behind()`: a 4-unit slice with 75th percentile >= 3.0 within 16 units, or a face >= 4.5 high
within 6 units of the side). Check per room whether the reading has the relief and the land lost it, or the reading never had it.

## The ways (way; outside room and terrain; the cave; the room beyond; land round the mouth as median / 75th percentile / max over the floor)

| way | outside room (terrain) | into | beyond | round | reading / words |
|---|---|---|---|---|---|
| 105601:east | Sunken Patch of Ground (FIELD) | Underground Camp Site | 105627 Uneven Plains (FIELD) | 0.5/0.7/2.3 | hillside/cave_mouth slope |
| 108008:west | Black Forest (FOREST) | Inside the Rock | - | 0.1/0.6/14.3 | cliff/cave_mouth cliff |
| 111412:west | Burned, Blackened Glade (MOUNTAINS) | Orkish Camp | - | -0.5/0.3/2.1 | hillside/cave_mouth |
| 111644:north | Musky Forest (FOREST) | Hideous Den | 116013 Wooded Gully (FOREST) | -1.2/0.3/8.3 | cliff/lair_mouth cliff,mound |
| 111814:east | Crags above Mirkwood (MOUNTAINS) | Forgotten Mineshaft | - | -0.7/-0.0/2.9 | hillside/house_door mountainside |
| 112509:south | Rope Bridge (MOUNTAINS) | Steep Tunnel | - | -0.8/0.0/8.6 | cliff/cave_mouth cliff |
| 112663:north | Scrub-covered Hills (HILLS) | Dry Sandy Cavern | - | -0.4/0.0/1.8 | cliff/cave_mouth cliff |
| 112982:north | Low Ridge (HILLS) | Dry Cave | 112988 Bending Ridgeline (HILLS) | 1.3/2.1/5.4 | cliff/cave_mouth rock wall |
| 11338:south | Sloping Hills (HILLS) | Smugglers' Hiding Place | 101063 High Hills (HILLS) | 0.7/1.7/3.4 | hillside/cave_mouth hillside |
| 113935:west | Dark Misty Glade (FOREST) | Ruined Hall | 113908 Ancient Ruins in a Dark Forest (FOREST) | 0.7/1.4/3.5 | cliff/house_door |
| 114097:west | Sloping Field (FIELD) | Underground Lake | - | -0.4/0.0/0.7 | hillside/cave_mouth hills |
| 116702:east | Barren Hills (HILLS) | Dim Cave in the Hills | - | -0.5/1.0/4.7 | cliff/cave_mouth cliff |
| 116750:north | Edge of a Pebbly Cliff (HILLS) | Dank Den | - | -0.3/-0.1/0.4 | cliff/lair_mouth |
| 118463:west | Dry Hills (HILLS) | Mossy Cavern | - | -0.4/0.0/3.6 | hillside/cave_mouth hills |
| 118465:west | Uneven Hills (HILLS) | Watery Brown Cave | - | 0.0/0.5/2.6 | hillside/cave_mouth hills,hillside |
| 118538:south | Narrow Pass (MOUNTAINS) | Miserable Cave | 118576 By a Ruined Tower (FIELD) | -1.4/-0.4/2.6 | cliff/cave_mouth mountain |
| 118841:east | Short Incline (FIELD) | Dilapidated Cottage | 118839 Hills by a River (HILLS) | -1.4/-0.4/1.6 | building/house_door hill |
| 118877:east | Cleft in the Hills (HILLS) | Dusty Cavern | - | 0.5/0.8/1.9 | hillside/cave_mouth hill |
| 119109:north | Mouth of a Cavernous Passage (MOUNTAINS) | Cavernous Maw | - | -2.8/-0.1/13.3 | cliff/cave_mouth rockface |
| 120333:west | Short Brush (BRUSH) | Abandoned Bear Den | 120328 Winding Cliff (HILLS) | -2.4/-1.1/2.0 | hillside/cave_mouth hill |
| 120981:east | Small Clearing next to a Canyon (FIELD) | Very Narrow Tunnel | 120991 Grassy Ledge (FIELD) | 0.0/1.1/6.0 | hillside/cave_mouth |
| 13045:south | Hills of Eregion (HILLS) | A Small Cave | 13051 Hills of Eregion (FIELD) | 1.1/2.5/6.2 | hillside/cave_mouth hillside,hillsides |
| 13815:north | Vast Grasslands (FIELD) | Inside a Cave | 13820 Windswept Hill (HILLS) | -0.1/0.5/2.7 | hillside/lair_mouth hill |
| 14207:south | Steep Hillside Rising to Join the Mountains (HILLS) | Dank Cave | - | -1.1/-0.0/7.2 | hillside/cave_mouth hillside |
| 14960:east | Icy Ledge (MOUNTAINS) | Rimy Cave | - | -5.4/-1.6/0.0 | cliff/cave_mouth cliffs,mountain |
| 16415:north | A Mountainside (MOUNTAINS) | Inside the Mountain | - | -5.1/-2.7/2.4 | cliff/cave_mouth mountain |
| 18577:south | End of the Decrepit Trail (FIELD) | Murky Cave beneath the Mountain | - | -1.5/-0.9/0.1 | cliff/cave_mouth cliff |
| 21373:south | Narrow Pass (MOUNTAINS) | Mountain | 21263 Mountain (MOUNTAINS) | 0.6/1.3/3.1 | cliff/cave_mouth rock wall |
| 21575:west | Under the Cliff (FOREST) | A Natural Cavern | 21576 Clearing at a Cliff (FOREST) | 1.0/1.2/7.4 | cliff/cave_mouth cliff,cliffside |
| 21624:north | At the Bottom of the Hill (FOREST) | Dry Chamber | - | -1.7/0.0/1.3 | hillside/house_door hillside |
| 2212:south | Garden (FIELD) | In a Hobbit Hole | - | 0.2/0.7/2.6 | hillside/house_door |
| 559:east | Blue Mountains (MOUNTAINS) | Inhabited Cave | - | -2.7/-0.9/1.4 | hillside/house_door |
| 5800:south | Bleak Hills (HILLS) | Secret Tunnel | - | -5.0/-0.6/1.2 | hillside/tunnel hills |
| 585:west | Path in the Hills (HILLS) | Hollow | - | -2.1/-0.1/2.3 | hillside/cave_mouth slope |
| 595:west | Mystical Ring (FIELD) | End of a Corridor | - | 1.3/2.0/10.0 | cliff/house_door cliff |
| 6087:east | Rocky Slope (FIELD) | Rocky End | - | -0.7/-0.4/0.0 | cliff/cave_mouth cliff |
| 6179:south | A Vertical Escarpment (FOREST) | An Abandoned Sheepfold | - | 0.3/1.4/4.4 | cliff/house_door rock face |
| 637:west | Sparse Forest (FOREST) | Muddy Pool within the Cavern | - | -2.1/-1.4/0.0 | knoll/cave_mouth mound |
| 7079:south | Hills (HILLS) | Cave inside a Hill | - | 0.0/1.2/2.4 | hillside/cave_mouth hillside |
| 7436:south | Cliff (MOUNTAINS) | Cave | - | -0.0/2.3/6.1 | cliff/cave_mouth cliff |
| 7645:north | Grey Mountains (MOUNTAINS) | Cavern in the Grey Mountains | - | -4.1/1.6/10.3 | cliff/house_door mountain |
| 780:west | Rocky Hillside (HILLS) | Bear's Den | 487 Windy Escarpment (FIELD) | -1.6/-0.2/4.2 | hillside/lair_mouth hillside |
| 8604:east | High Ledge (MOUNTAINS) | Collapsed Inner Cave | - | -5.2/-0.8/3.1 | cliff/gate cliff |
| 8762:east | On a Mountainside (MOUNTAINS) | A Shallow Cave | - | -2.8/0.4/9.1 | cliff/cave_mouth mountainside |
| 880:south | In the Forest (FOREST) | Dark Cave | - | 0.1/0.5/1.5 | hillside/lair_mouth |
| 98212:south | Rocky Depression (FIELD) | Highland Boulders | 98193 Highland Boulders (FIELD) | 1.2/1.5/1.9 | cliff/cave_mouth slope |

Related: FIX.548 (landed), FEAT.305 (small hill, off), MAPEDIT.574 (12836 south), the relief reading (the height prior everywhere).
