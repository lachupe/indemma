---
id: "FIX.48"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.48"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2411-2437"
closed: "2026-11-02"
---

# FIX.48 Wooden furniture scattered where nothing calls for it

## Current triage

Named false furniture/hut cases fixed and seen; user accepted 52 description-only buildings, so classification question closed. Remaining massive wood table versus text stone and requested list/mgoto availability need current check.

Evidence: ["TODO.md:2411", "user Keep them as buildings 2026-10-04"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2411–2437

- **FIX.48 Wooden furniture scattered where nothing calls for it** (F H · U H · I M · C S) *the user, screenshot
  2026-10-03, same room*. Dark plank tables or workbenches stand in a plain city hall, one of them where the player
  walks. The user: remove such randomly placed wooden props; keep them only in shops and guilds, and only a very
  little in city rooms that are otherwise empty. First find what put them there (the region's accents,
  `room_seeding.gd` / `TerrainDressing.accent_draws`, a words rule, a load flag left on, or the town pieces, 3.12)
  and count the rooms affected headless; then restrict the furniture kinds to shop and guild rooms (keeper or
  room flag), allow at most one sparse piece in an empty CITY room, keep them off the walking line and the
  exits, and leave props read from a room's words alone (they keep their reason). CHANGELOG with the reason.
Found 2026-10-04 (readings session): the planks were street frontage buildings, fixed by Y.3 (branch readings-Y3); history in docs/history/todo-done-2026-10.md
  09-29; the region accents are crates only). Left open: 59 CITY rooms map-wide get two buildings from a description
  word alone ("homes", "houses", "shops") with no street word in their name; after Y.3 the surface ones remain.
  Open questions: should a description word alone still raise street buildings, or only a street name? Also Fenuln's
  Hall (119446) draws its "massive stone table" (words) with the wooden dungeon table piece.
  **The Grey Havens' huts** *the user, screenshot 2026-10-04 at Path along the City Wall (#1612)*: "Please, remove all of
  this randomly placed huts in the elven city. We'd better replace them with something elvish later." Wooden huts and
  sheds stand about the Grey Havens' streets with nothing in the words calling for them (the region's own accent list
  is only "crate"; likely the same word rule as the plank tables, hovels raised by "homes"/"houses" in a street's
  words). Remove every such hut in the Grey Havens now (both ways: the rule, and a check that none is left there);
  elvish pieces to replace them later (A.6, 5.9).
  The Grey Havens' huts are street frontage, not props (MapRoomView.build_town -> TownKit.frontage_for(region): no
  elvish pack, so the hamlet hovels); Map Analysis removes frontage for the elven regions (the Grey Havens, Rivendell,
  Lorien) in a small branch.
  **The user, 2026-10-04:** "Keep them as buildings, give me a list of room names and IDs, and make sure we have a mgoto
  command": the 52 rooms keep their buildings; the list is /home/db/mume/fix48-one-word-buildings.txt (outside git);
  `mgoto <roomID>` is being built (branch mgoto-command).
  **Seen 2026-10-08 (branch walls, off screen):** Felak-Azan (119445) has no furniture, the Path along the City Wall
  (1612) no huts.

## Handoff / resume

### 2026-10-15 night-props (branch night/props): current check

- **Already settled:** the 52 one-word-building rooms stay as buildings (the user, 2026-10-04); the list is
  /home/db/mume/fix48-one-word-buildings.txt (present); `mgoto <roomID>` exists (src/runtime/app/navigator.gd,
  input_controller.gd, session_controller.gd). The Grey Havens' huts and Felak-Azan's furniture were seen gone
  2026-10-08. (A hamlet hovel still stands at Armazac's Entrance, 1761, in Forlond: a room with no region whose
  readings say elven; that is FIX.110, cause and one-line fix written there.)
- **Left: a stone table drawn as a wooden one.** Fenuln's Hall (119446): "a massive stone table" is read by `table-desc`
  (data/props/rules.json) as the kind `table`, whose looks are only `dwarven`, `trollish`, `orcish`; in a dwarven place
  it is the trestle table at a dwarf's size, of wood. Neither rule (`table-desc`, `table-seen`) has an `appearance`
  pattern for the material. Map-wide the words give a table of stone, granite or marble in 9 rooms: 14201 Gathering
  Hall inside the Mountain, 17809 Arched Assembly Hall (a ring-shaped table of carved stone), 38248 Commander's Hovel
  (marble), 96192 Underground Laboratory, 112051 Giant's Home (massive), 114536 Hall of the Palantir (marble), 116649
  Grassy Field near a Farm (white marble), 119446 Fenuln's Hall (massive), and 9721 An Empty Kitchen (a stove in the
  shape of one: not a table).
- **Why not fixed tonight:** there is no stone table model. The stone pieces in the catalogue are altars and tomb
  slabs (`altar_stone`, `temple_stone_altar`, `stone_altar`) and the trolls' granite slab on boulders with bones and a
  jug on it (`night_troll_table`); drawing a feast hall's table as an altar or a troll's slab would be a new wrong.
- **Proposed fix once a model exists:** a `stone` look on the `table` kind (the new model; `marble` the same model
  tinted pale, or its own), and on `table-desc` and `table-seen` an `appearance` pattern such as
  `\b(stone|marble)\b(?: [a-z'-]+){0,2} tables?\b` (granite and rock to `stone`). The props golden changes for the
  8 rooms above (their table becomes `table:stone`/`table:marble`); list them on accept.
- Question for the user: generate a stone table (Meshy: a massive hewn stone feast table, plain, dwarf-made), or draw
  the troll slab without its bones for now?

### 2026-10-15 night-props2 (branch fix/props2): the stone table, made and wired

**The user's decision (2026-10-15):** "Add a stone table model to props. Use Meshy and possibly check if we generated an
image for something like that. I see wooden tables and some pools."

**Picture:** nothing in data/images/library.json (nor storage/openai-dwarven, openai-elven) fits: its stone pieces are
altars (orc/props/altar), tomb slabs, door leaves, wall sections and the trolls' slab table (troll/props/slab-table:
red-brown granite on two boulders with bones and a jug). A new one: `dwarven/props/stone-feast-table` (Meshy
nano-banana-2, style prop:dwarven, 6 credits): a massive plain hewn grey stone feast table, a thick chamfered slab on
two stepped pedestal blocks, nothing on it.

**Model:** image-to-3D, job storage/meshy/props-stone-feast-table, 30 credits (meshy.py's default model `latest`, 7.1;
meshy-t2 at 15 was meant, the flag was left off; the model is kept). Finished and registered by
tools/meshy_kit/install.py from data/props/meshy_kits/stone-table.json (meshy_finish.py --smooth, 2000 triangles,
texture 1024): assets/props/meshy-stone/Stone_Feast_Table.glb, piece `stone_feast_table`, provenance pack
meshy-stone-table-2026-10-15. **36 credits; balance 273 -> 237.**

**Wiring:** the `table` kind's looks `stone`, `marble`, `granite`, `rock` (data/props/rules.json; all the same model,
0.8 high, at most 2.6 across: about 2.3 x 1.1; marble is not paler, a piece's tint only darkens) and on `table-desc`
and `table-seen` an `appearance` pattern: the material before the table ("a massive stone table", "stone benches and
tables", 0-2 words between), after it ("a table made of carved stone", "a long table of polished white marble", "a
table cut of a single block of stone"), or a stone or rock that "acts/serves as a table". A said look wins over the
room's culture's (MapProps.culture_appearance()), except where the culture's look already is one (`stands_for`): the
trolls' granite slab stands for stone/granite/rock, so Faltering Troll Lair (109837) keeps the troll slab; an orc's
stone table is stone (the orcs' look is planks). The readings' tables: tools/readings_props.py writes a table of
stone/marble/granite/rock (its reading's `what`) with that look; the shipped readings_props.json's five such tables
were given it as the tool now writes them (not regenerated whole: a full run here differs elsewhere, drift since the
last run that is not this change's; the next full run writes the same for these five).

**The 8 rooms, as built headless over the shipped layers (scratch probe):** Fenuln's Hall 119446 table:stone (dwarven
room: the stone table, not the dwarf-sized trestle), Gathering Hall inside the Mountain 14201 stone, Arched Assembly Hall
17809 stone, Commander's Hovel 38248 marble (orcish room), Underground Laboratory 96192 stone, Giant's Home 112051 stone
(two: the description and the map's contents both name it, as before), Hall of the Palantir 114536 marble (elven room),
Grassy Field near a Farm 116649 marble (the reading's, in the gazebo). The count was 8 of a census of the words alone;
the props golden shows **47 rooms** whose table gains its look: Entranceway 74 (stone), Stone Auditorium 774 (rock), Old Ruins 1020 (stone), Old Quarry 2632 (rock), The Great Hall 4004 (stone), The Gambling Den 9246 (stone), An Empty Kitchen 9721 (stone), Old Guardpost 11451 (stone), The Castle Kitchens 11454 (stone), The Great Hall 11457 (marble), Forsaken Council Chamber 13324 (granite), Councillors Chamber 13356 (stone), Hall of Celebration 13399 (stone), Hall of Celebration 13402 (stone), Friendship Hall 13412 (marble), Diseased Sleeping Quarters 14183 (stone), Gathering Hall inside the Mountain 14201 (stone), Arched Assembly Hall 17809 (stone), Wellinghall 20478 (stone), An Abandoned Ent-home 21365 (stone), Chamber of Mazarbul 37201 (stone), Bulag the Priest's Cave 37359 (stone), Vandalised Salon 37825 (stone), Hidden Guard Station 38115 (stone), Lurg Leaders' Cave 38136 (stone), The Trolls' Door 38186 (stone), Troll Barracks 38196 (stone), Commander's Hovel 38248 (marble), Shaghosh's Chambers 42184 (stone), Small Laboratory 93834 (marble), Underground Laboratory 96192 (stone), Burial Mound 98904 (stone), A Circular Cave 100530 (stone), Guard Chambers 103019 (stone), Deep inside the Ground 104838 (stone), Hewn Halls 109774 (stone), Faltering Troll Lair 109837 (stone), Giant's Home 112051 (stone), Hall of the Palantir 114536 (marble), Table for Two 115026 (stone), Ruined Troll-hole 116571 (stone), Grassy Field near a Farm 116649 (marble), Sleeping Area in the Cavern 118509 (stone), Cave under the Mountain 118688 (stone), Ornate Hall 119143 (stone), Fenuln's Hall 119446 (stone), Ancient Mortuary 120750 (stone).

**"Wooden tables and pools":** in Fenuln's Hall and the 8 rooms nothing else wooden or watery stands: no pool, no well,
no fountain in any; the only wooden table was the table itself (the trestle, now stone). The rest is the words': the
columns, clock and wall lamps of Fenuln's Hall; dwarven chairs in 17809 ("deftly crafted chairs"); chairs of pine in
116649; torches; the orcs' bed in 38248; a barrel in 112051. Found, not fixed (not this change's): Giant's Home draws
two stone tables for its one (contents "A great stone table has been set here" and the description's "massive stone
table" both fire, table-seen and table-desc). Left wooden on purpose: tables the words make of wood beside stone
("oaken tables" by "stone walls", 17888; "wooden tables" in a hall cut into the stone, 115430). Missed (no look):
Khazad Kheled-Baruk 34 ("oval tables, growing out of the stone"), The Forge Door 38173 ("stoneblock table"), 17287
("large flat stones, that does duty as a table").

**Tests:** props_smoke check_stone_tables() (words -> look, the pieces have meshes, the culture precedence), test
test_readings_props.py test_a_table_of_stone, props_golden_smoke accepted for the 47 rooms (commit of its own).

**Look at (off screen or in the game):** Fenuln's Hall 119446 (the table's size under the dwarven columns), Arched
Assembly Hall 17809, Hall of the Palantir 114536 and Grassy Field near a Farm 116649 (marble drawn as grey stone: is
that acceptable, or a pale marble variant wanted?), Giant's Home 112051 (two tables), Faltering Troll Lair 109837 (the
troll slab kept).


## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
