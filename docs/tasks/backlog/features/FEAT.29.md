---
id: "FEAT.29"
kind: "feature"
status: "parked"
priority: "P2"
area: "feature"
legacy_id: "FEAT.29"
owner: "unassigned"
---

# FEAT.29 — Special places: find them, then give them more than a standard room (vast caverns, smob lairs, landmark buildings, described walls)
## Goal and scope

The user, 2026-10-14: handle special locations far better. Example: in Moria one room called something like a
gigantic cavern is drawn as one ordinary room, the same as every other. Some rooms need to be much bigger, not
the walkable room itself but its surroundings and ceiling: for a vast cavern a big space whose edges are dark and
out of sight. Other special places: super-mob (smob) rooms with rich descriptions, special buildings, a special
tower; walls drawn with extras according to the description. "But first of all, we need a job to find all such
places: rooms with special nature hints, special extraordinary things etc., and smob rooms."

### Phase 1: the census (first, no rendering)

Find every candidate in the map's room names and descriptions, the readings (`data/world/readings/`,
`tools/room_reading.py`) and the mob data (`data/mobs/mobs.json`, `data/mobs/notables.json` for smobs). Score
and class each room, with the quoted words as evidence:
- **vast space**: size and height words (vast, gigantic, enormous, immense, cavern stretching beyond the light,
  ceiling lost in darkness, echoes, chasm, great hall). Note that a name like "Vast Cavern" covers ten rooms on
  adra.xml: a vast place can be one room or a group of rooms, and the census must say which.
- **tall or low space**: ceilings far above or too low to stand (links FEAT.18's low and crawl ceilings).
- **landmark structure**: unique towers, statues, thrones, bridges, gates, fountains, ruins named once on the
  map.
- **smob lair**: rooms where a super mob lives or is loaded, with its description (hoard, bones, nest, altar).
- **described walls and features**: carvings, murals, runes, banners, windows, alcoves, water running down
  (links FEAT.17 murals and FIX.120 wall sets).
- **atmosphere**: light, glow, mist, sound, smell, heat, so that later passes can use it.
A rule pass (word lists, uniqueness of the name, description length, smob presence) makes the long list; a
model reading of the top few hundred texts confirms the class and writes a one-line "what should be seen". The
output is a ranked table per class with room ids, zone, words and current presentation, for the user to pick
from. Moria rooms need the full map (the bundled adra.xml lacks parts of Moria, G.1).

#### Phase 1 result (2026-10-14, branch `opencode/feat-29`)

`tools/special_places.py` (test `tests/test_special_places.py`) writes the census: `docs/special-places.md` (counts,
ranked tables per class with evidence, the one-line vision and what the shipped layers already do) and
`data/special_places.json` (the whole long list, a room a line). Map: `adra.xml` (identical to `nazgum-latest.xml`; it
has 1,227 Moria rooms, `pandora_map.xml`/`pandora_mume.xml` have fewer Moria and "vast" rooms and another format).
The rule pass reads names and descriptions (name hits weigh double; size words outdoors weigh 0.3, so "Vast Plains"
is no vast space), the stored readings (`place scale`, `built ceiling`, decoration, light and ambience rows), name
rarity, description length and the bosses in the saved room contents (the 35 wiki smobs plus Crusher, Muranog and
Durin's Bane; a corpse counts lower, a player fighting the boss lower still, wiki zone pages half). Same-named rooms
joined by exits are one group (Moria's Great Hall: 11 rooms; "Vast Cavern" is four separate groups on the map).
The top 300 places (the best 50 of each class in turn) were read by three Opus agents in one pass:
`data/world/special_places_read.jsonl` keeps per room the classes confirmed and rejected and the vision, with the
text hash it read (a changed room drops its reading).

| class | rooms on the long list | places | read and confirmed |
| --- | --- | --- | --- |
| vast | 714 | 365 (groups once) | 75 |
| tall or low | 959 | 959 | 80 |
| landmark | 914 | 914 | 94 |
| smob lair | 45 | 45 | 24 |
| described walls | 1,320 | 1,320 | 88 |
| atmosphere | 1,765 | 1,765 | 100 |

4,799 rooms on the long list in all. The reading rejected 106 rule classes (most: 35 smob hits, Fangorn's named
trees, which wander). Twelve smobs have no confirmed lair (ebon wraith, ghostly captain, Malardil, the gnarled tree,
the NOC mountain troll, scaly beast, tall orc, wight captain, wight-lord, Willow's Soul, Wyrdda, Durin's Bane).
Next: the user picks the first places to treat from the doc; then phase 2.

#### The user's answers to the census (2026-10-14)

- **Legend homes are skipped**: "rooms written by players for players renting ... usually in the cities" (named:
  Risneth's Chamber, Small but Elegant Home, The Rests of Argonbar, Fantasy's Xanadu). The census leaves out the
  named ones and every room without a server id whose name is a personal possessive (181 rooms, listed at the end of
  `docs/special-places.md` for checking; `NOT_PERSONAL`/`LORE_NAMES` in the tool take a real place back).
- **Smob lairs, the user's words** (kept in `USER_LAIRS`): ghostly captain west of the Dark Tower after a maze and
  windswept rooms; Malardil in a castle north-west of Tharbad (the keep off At the Outer Castlegate, his room not
  yet found); the gnarled trees are many; the NOC mountain troll in the vellum place west of the NOC; the scaly beast
  in the randoms area under the east priest (the three rooms its line shows); the wight captain in the brush west of
  the Last Bridge, the upper room of a place with several ups; the wight-lord near the Pillar Rooms (The
  Wightlord's Chamber); Willow's Soul in a special soul room; Durin's Bane is the Balrog in The Graven Throne. The
  tall orc and Wyrdda (a Dunland village) are not special. Some of Fangorn's named trees are very special: they stay
  on the smob list against the reading's reject.
- **Vast places first**, indoor ones the easiest: 65 enclosed vast places read and confirmed (154 rooms; 41 single
  rooms, 24 groups; 21 in Moria; 27 already have a FEAT.18 ceiling rise). One reading pass is enough.

After the answers: 4,690 rooms on the long list; vast 713 / 364 places, height 948, landmark 897, smob 76 (54 read),
walls 1,247, atmosphere 1,740.

#### The reread of the indoor vast places (2026-10-14)

The user approved the envelope direction ("I like the idea, looking forward to implementation") and asked to
"reread the room descs for the actual selected rooms and may be a few rooms around them as well, just to make sure
we get the spirit and details properly before building". `tools/special_places.py --bundles` gave the 65 enclosed
vast places with their own rooms and up to 14 rooms two exits round them (592 rooms); four Opus readers wrote one
brief a place (spirit, size, ceiling, edges, floor, light, air, dressing, layout, approaches, must-nots, doubts),
637 quotes, every one checked verbatim against the texts. `data/world/special_places_briefs.jsonl`, rendered as
`docs/special-places-briefs.md` (`--briefs-md`).

Scale: 49 vast (25 cavern, 14 hall, 6 chasm, 4 custom), 10 large but bounded (Eregion's Great Hall, Moria's Dining
Hall and Ceremonial Chamber, A Huge Cavern, A Vast Chamber...), 4 beside a vast space (Before Durin's Chimney, A Great
Hall in Moria at Durin's bridge, At the Edge of a Pit, Broad Cavern Entrance), 2 tall but not wide (Cracked Cave,
Under the Mountain). Findings the build must keep: many vast places are lit and must not be the default dark void
(the Durghash hall's embrasures and firepit, the Red Eye's lava, fire from fissures in A Gigantic Cavern, daylight
shafts in the First Hall, torches in the Lofty Cavern); several ceilings are seen and bounded (Bronze Hall's copper
vault, A Vast Chamber's starry quartz dome, the Ettenmoors Entrance Hall's fifty feet, the Vast Underground
Cavern's roots); lamps in Bronze Hall, the Ceremonial Chamber, Inside Durin's Gate and the Central Gathering Hall are
dead; Moria's Great Hall (11 rooms) is a lava lake with Laen platforms and rail-less arches (custom, with the Pools of
Lava rooms woven in); Durin's Way is a 17-room road, not one space; Celepharn's Great Hall is a 3x3 hall whose name
covers only its west rooms.

#### Design decision (2026-10-14, after the Fable adviser's review)

The envelope as the adviser recommended: a shipped layer `data/overlays/places_envelopes.json` written by a tool
from the briefs and hand entries (provenance in each `note`), loaded after `readings_ceilings` and before `readings`;
one room field `envelope` {place, preset, reach, edge, dressing, glow, pitch, origin, evidence} in
`OverlaySchema.FIELDS`, the same `place` on every room of a group. A new world node `PlaceEnvelope`
(`src/runtime/world/place_envelope.gd`) beside the instance surround, built per place on the job queue: a floor apron past
the rectangles whose vertex colour fades to `RoomCeiling.UNSEEN_DARK` at `reach` (no fog volumes, works on
Compatibility), holes for every rectangle, dressing as one capped MultiMesh darkening with distance, no new lights
beyond at most one glow lamp; the surround's rock face stands at the envelope's reach. The group merge is draw-time
only: `MapRoomView.open_wide()` opens a side when both rooms share `envelope.place` and both are drawn, so grid,
exits, editor and discovery are untouched. Presets: cavern (dark edge, reach about 2.5 rooms, wandering apron,
stalagmites and boulders, ceiling unseen), hall (reach about 2 rooms, straight apron, pillar rows, vault or unseen),
chasm (apron dropping away, glow from below, height fog). The prototype is **Mithnaur's Vast Cavern** (Misty
Mountains, 4 rooms in a 2x2 ring): a plain cavern preset with a group, mist and one red glow, and a smob lair;
Moria's Great Hall, proposed first, turned out custom in the reread and follows once the presets work.

#### Phase 2 prototype (2026-10-14, branch `opencode/feat-29`)

Built as the design decision says, on Mithnaur's Vast Cavern only. Data: `tools/place_envelopes.py` (test
`tests/test_place_envelopes.py`) writes `data/overlays/places_envelopes.json` from the briefs plus hand entries (a `note`
per room, every quote checked against the room's words); room field `envelope` in `OverlaySchema.FIELDS`
(`valid_envelope()`), the layer in `MapOverlay.DEFAULTS` after `readings_ceilings`. The four rooms (adra 8147-8150;
`mume:13206174`, `16402488`, `12554521`, `6341363`; frame `cave:mume:11747211`, storey -2): cavern, reach 40 (2.5
rooms), dark edge, `ceiling_unseen`, rubble at the far wall for the two north rooms ("many passages open up along the
walls. All are blocked now", "all are collapsed, rubble-filled"), the red glow (`b8381c`) in the dragon's room 8149
only; no stalagmites or boulders, none named. `--places=all` would write 103 rooms of the other briefs (some refused:
rooms without a server id, place quotes not in the words); not shipped.
Drawing: `MapRoomView.open_wide()` opens the sides between drawn rooms of one place (`envelope_joined()`);
`PlaceEnvelope` (`src/runtime/world/place_envelope.gd`, MapWindow's child beside the surround) lays the apron (vertex colour to
`RoomCeiling.UNSEEN_DARK` at the reach, wandering outline, holes for every drawn room), the dressing (at most 64 pieces a
place, a batch per mesh, darkened by distance, visibility range), at most one glow light (LAMP_GROUP); the surround's
hole carries `reach`, so its rock lies sunk under the apron and its face stands at the reach, dimmed near the place.
Rebuilt on `map_revision`. Smoke `tests/place_envelope_smoke.gd` (made-up 2x2 cavern and tunnel).
Changed from the design: a MultiMesh per mesh (one MultiMesh draws one mesh), the cavern uses one; no mist (the mist
layer's place mist is drawn only under the open sky and fades at night); `water` dressing is vocabulary only.
After the coordinator's review (same day): the group is one floor and opens onto its apron
(`MapRoomView.open_to_envelope()`, from both side builders): a side toward a drawn room of the place and a side with
nobody across and no way out are open floor, nothing built; a door, a way out to a room not of the place, a room across
not drawn keep today's side (a way between two rooms under rock is already open floor). `RoomCeiling.outline_of()`
makes such an open side OPEN, not a cave mouth, for a place's room. The apron, its dressing and the surround's sunk rock
stay round the place's own rooms (BLEND short of any other room, `PlaceEnvelope.own_ground()`), so the corridor rooms
8144, 8151 and 8152 keep their rock. `place_envelope_smoke` is in `tests/tiers.txt` as `fast serial`.
After the user's look (2026-10-15: "already nice"; from 8148 it was hard to tell why the dark floor could not be
walked, and the sky overhead showed straight diagonal bands): the bands were, by the code, the rooms' own unseen
ceilings: each place room's flat UNSEEN_SHEET at the walls' top with its two or three straight rock ribs, and its
twelve see-through veil sheets (`RoomCeiling.dark_veil()`), all ending in straight lines at each rectangle, the open
outer sides now letting the eye under them out to the instance's sky (the surround's skirt rings and the apron's own
fade lie under the depth fog or fade smoothly; not looked at on screen). Now: a place room whose ceiling is out of
sight draws no sheet and no veil (`RoomCeiling.build()`); `PlaceEnvelope` lays one black canopy over the whole place
(unshaded, out of the fog, coming down into the rock past the reach, shown with the ceilings). Per side, a general
vocabulary in the envelope (`sides`: wall, rim, drop, open; `recesses`; `door: boulder`), the rule from the room's words
("the western wall") and the preset, the hand over it, quote and origin per side: near walls on 8147 west and north,
8148 west and south, 8150 north and east: the surround's rock stands at the room's edge (`PlaceEnvelope.WALL_REACH`),
wandering, and curves back out along the outline where it meets a far side (`say_of()`); 2 and 3 blocked passage mouths
pressed into 8147's and 8150's walls with rubble before a dark back; 8150's east door is a boulder in the rock's mouth
(`MapPresentation.boulder_door()`, `door_leaves` "boulder", NatureKit's bank rock; the exit stays an exit); 8149's south
and east a ragged walkable rim, broken ground past it with uneven clumps of CaveKit rubble and stalagmites
(`TerrainDressing.stalagmites()`), mist veils along it (maze_mist.gd's ridge and shader), and a trodden track across the
floors between their ways out. No drop here; `drop` stays for chasms.

The user's second look (2026-10-16): "works otherwise", but (1) the cavern still shows some straight line artefacts
in the dark, and (2) the way from the cavern to the stash (8150's east door, `door: boulder`) does not look like a
boulder closing it. Both open before landing. The user also asks that this work be coordinated with the parallel
hand tickets for special places: Durin's Chimney and the Endless Stair (MAPEDIT.22, MAPEDIT.17, owner chimney-stair,
landed on main 2026-10-15) and the Unqalome chasm (map edits of 2026-10-15, accepted).
The second look's changes (2026-10-16, Claude session): a headless probe listed every mesh round the made-up cavern
(open edges, wall tops, the canopy against the rock). (1) What still drew straight lines in the dark: the walls a place
room keeps (8150's east, its door) were raised to the unseen ceiling's top (8.45) by `RoomSides.raise_walls()` and,
with the veils gone, stood lit to a straight top under the black canopy: no raise to a vast place's dark now, from
either room (`under_place_dark()`), and `PlaceEnvelope.brows_of()` hangs a ragged rock brow over each kept wall
(`kept_side()`: its foot wandering over the wall's top, dark upward into the canopy, coming down past the side's ends;
shown with the ceilings); the canopy's fall was reckoned from the rectangles alone and met the rock's flat top in lines
parallel to the rooms: it wanders and heaves now (`canopy_height()`); the apron's quads all split on one diagonal (now
either, by a hash); the blocked mouths' dark backs were rectangles (now ragged arches, `back_of()`). The surround's
skirt rings and the canopy's own edges lie buried under rock (the probe: every open edge of them under the rock's
top); the mist ridges are soft sheets and were left. (2) The boulder: the door in the rock's mouth was
`hang_clump_leaf()`'s rock squeezed to the hole (1.9 by 3.3, door-shaped); now `RoomDoors.hang_plug_boulder()` hangs
one big round MegaKit rock (Quaternius Rock_Medium, `boulder_round_a/b/c`, already in the project: no generation
needed) in a vast place's boulder mouth, wider than the hole by its lips, up to its top, its middle in the hole, both
copies of the side the same stone, rolling aside when opened. On the real map (8148): only 8150 east keeps a wall (4.15
high; its made-up twin stood 8.45 before), the brow over it, the plug `boulder_round_c`. `place_envelope_smoke` 131 checks (was 111).

### Coordination with the hand tickets (2026-10-16)

FEAT.29 owns the list of special places (`tools/special_places.py`, `docs/special-places.md`,
`data/special_places.json`). Hand tickets keep their places: `ELSEWHERE` in the tool lists them, the census marks
their rooms "treated elsewhere: TICKET" (`elsewhere` in the JSON, the tables' *now* column, a section with the
counts), and `tools/place_envelopes.py` leaves a brief's place out when any room of it is treated elsewhere, so FEAT.29
never treats them twice. Today: MAPEDIT.22 Durin's Chimney (the shaft and its one tower; 15 rooms on the long list),
MAPEDIT.17 the Endless Stair (its rooms read from `EndlessStair.ROOMS`, the Foot and the landing; 1), FEAT.16 the chasm
of Unqalome (Dunland's chasm rooms; 19), MAPEDIT.33 Rivendell (open; its layout first; 82). A new hand ticket for a
special place adds its line to `ELSEWHERE` and reruns the census.

Proposed next (waiting for the user's pick; nothing built): a hall, **Bronze Hall** (Moria 34431/34435, a seen copper
vault over dead lamps: the hall preset with a bounded ceiling); a smob lair, **The Great Throne** (Moria 37989,
Muranog's: blackened walls, tapestry ceiling, columns, a jewelled throne, brazier smoke as set pieces); a landmark
tower, **At the Base of a White Tower** (the Road to Grey Havens 1191, "several hundred feet" on the highest hill: a
model seen from afar, outdoors).

### Phase 2: a design for "bigger than the room"

The walkable rectangle stays (MMapper's graph and our layout keep it); what grows is the room's **envelope**:
the visible surroundings. A proposed overlay field per room or group (hand entries with provenance, like every
authored change): the envelope's size beyond the walkable rectangle, its ceiling height (or none visible), its
edge treatment (darkness fading out, far rock walls, a drop, open sky), its light and fog, and dressing scattered
in it (pillars, stalagmites, rubble, water) fading with distance. Questions for the design: how an envelope meets
neighbouring rooms (most vast places are underground or instances, where it can be drawn only from inside, as
instance surrounds are: `src/runtime/world/instance_surround.gd`, 1.16), the camera and culling inside a huge dark space,
and the cost on integrated GPUs. Get the Fable adviser's view before deciding, and prototype on three places: one
vast cavern, one smob lair, one landmark tower (MAPEDIT.22's Durin's Chimney design is a related hand case).

### Phase 3: treatments per class

Vast spaces get envelopes; smob lairs get set pieces from their text (and their smob's own model, A.5); landmark
buildings get their own models (A.9, FEAT.7, 5.9); described walls get wall extras (FEAT.17, FIX.120). Each place
is a hand entry or a small rule with its evidence, done in batches with the user's look.

## Acceptance

- Phase 1: the census table exists with classes, evidence and counts, reproducible by a script, and the user has
  picked the first places to treat.
- Phase 2: a recorded design decision (envelope or alternative) after the adviser's review, and a prototype the
  user has looked at in the game for the three trial places.
- Phase 3: each treated place reads as described from the play camera, its walkable room unchanged.

## Validation

Census: Python tests of the scorer on a few known rooms. Rendering: a focused smoke per trial place, then the
user's look in the game (off-screen pictures only on request).

## Decisions and evidence

Requested by the user 2026-10-14. Related records: 1.9 (special locations in a room's frame: figures and wall
slots, not this), 1.16 (instance surroundings), 1.18 (big places as instances), FEAT.17 (murals), FEAT.18 (room
heights from the text), FIX.120 (wall sets), MAPEDIT.22 (Durin's Chimney), A.5 (smob models), Y.14 (views as
landmarks).

## Handoff / resume

Parked 2026-10-16 by the user, after their look at the second look's fixes: "29 looks good to me. We can polish later";
landed on main with the preparations for the next places, then on hold for a few days while the map's geometry work goes
first. Resume with: the user's pick among the three proposed places (Coordination section); polish of the cavern when
they say.

Updated: 2026-10-16 Europe/Berlin
Branch/worktree: `opencode/feat-29` at `/home/db/mume/indemma-feat29`, merged with origin/main 6e8454a28 (2026-10-16).
Done: phase 1 census; phase 2 prototype on Mithnaur's Vast Cavern with the first look's changes and the second look's
two defects fixed (see "Phase 2 prototype"); the census marks the places the hand tickets treat and proposes the next
three (see "Coordination with the hand tickets").
Gate: `tools/quick_gate.sh place_envelope_smoke instance_surround_smoke ceilings_smoke wall_kits_smoke
cave_wall_foot_smoke doors_smoke outdoor_doors_smoke` PASSED after the merge (10 of 10, 7 Python modules); map tier by
hand: chimney_shaft_smoke ok (71 checks). sloping_runs_smoke (map) fails 12 of 624 edges at Durin's Chimney's 37216
("the rock's ground 64.40, the floor 66.70"), the same on a clean origin/main 6e8454a28: main's, not this branch's.
Unverified: the look in the game (the user's third: from 8148 and 8150 in first person: no straight line in the dark,
the brow over 8150's east wall, the boulder plugging the mouth and rolling aside when opened); Forward+ and
Compatibility; the brow's height against the canopy in first person.
Next action: the user's look; their pick among the three proposed places; then those places' envelopes or set pieces.
Still to place: the smobs the user described but the map text does not name.
Blockers / unverified: the reading is one model pass, not checked by the user; smob lairs come only from the
mapper's saved contents (one visit's snapshot), so wanderers and unvisited lairs are uncertain.
