# Special objects: sockets and gems, the design before building (2026-11-20)

Design note, read-only study of main `0b32d5c8d`. No code changed, no bake, no Godot run.
It follows FEAT.287 step 1 (landed: `bake/socket_bed.py`, `bake/socket_fit.py`, `src/shared/map/gem_schema.gd`,
`src/runtime/world/gem_stand.gd`, `data/overlays/gems_hand.json`) and its note `STEP1-DESIGN.md` beside this file.
Each section keeps **Exists today** apart from **To build**. Points the user has to decide are marked **OPEN**.

**Revised 2026-11-20 (evening)** after the user's answers to Q1-Q9 and a review by a Fable adviser against main
`0e4172ef9` (read-only). The answers are in "Decided" at the end. The review found two blockers for 1089 in today's bed
code (2.0), no scale anywhere, and no camera rule for gems (new section 7). Parts the answers made unneeded are struck
from the plan: outline-shaped beds, plinth bases, R8/R9, the terraced bed, free-angle turns, the `water: through`
socket and the "plain place" fallback.

The user's words this note rests on (2026-11-20): "Every miniature, every city icon, village icon, may be special
places ... known, prepared and hooked in the baking. Each place ... has terrain ready for it, flattened or scaled and
prepared to be able to seat a model that fits the room. The room also has defined ways of placing playable area where
the model may support it." And: "we need to define exits properly. Both for prompts, and for in game orientation and
for doorleaf handling."

Decided by the user: placement is by hand, done by Claude from a map edit; size and playable area come from the model
and the room it has, worked out by Claude and adjustable by the user; where a model comes from does not matter.

The first case is **MAPEDIT.1089**: the Blackened Outpost orc camp in cell (590,-70), entered from three rooms. Burned
Valley 111659 lies east of it (its west exit leads in), By a Gate 111503 lies west (its east exit), and Ledge above an
Outpost 112378 lies south (its north exit). Sides are read from the portal cells in `data/overlays/found.json:2348`.
The user's verdict: "icon is totally broken".

---

## 0. Why today's drawings break (read from the code; no picture checked)

| Case | What the code does | Why it looks broken |
|---|---|---|
| 1089 outpost | `found.json:2348`: one front portal, icon `town`, facing 270 toward 111503; the other two ways are `waymark` portals with size [0,0]. `TownModel` (`src/runtime/rooms/town_model.gd`) builds a walled square with **one** gate. `ModelFooting` (`src/runtime/world/model_footing.gd:15` `SETTLED`) **drapes** a town over the land (`Placement.drape()`, `src/runtime/ground/placement.gd:153`, which bends the meshes onto the ground) | one gate for three ways; two ways arrive at a wall or at a signpost; the camp is bent over the burned slope |
| 903 Rivendell | the valley model's footing changed from `cut` (FIX.308: a sheer square pit) to `draped` (`model_footing.gd:599-611`) | "completely distorted": draping bends the model. The water east and west is one level, but Rivendell sits between rapids and falls |
| any model icon | `PortalIcon.place_model()` (`src/runtime/rooms/portal_icon.gd:306`) scales the file to the **largest that fits** the footprint and a tallest height, its front (+Z) toward the front room, its lowest point on the ground | the size comes from the box it is put in, not from the model. The door is one fixed side. The ground is read in the game |
| 562 castle gate, 993 towers | the 2-white-towers kit gate (`TownModel.great_gatehouse()`) or a scaled model | "THIS IS NOT A TOWER. ITS JUST A GATE": the icon's kind decides the look, not the place |

These are the same failures the cave entrances had (section 2.4). Step 1 fixed them for two places only. Every
other icon still goes through `PortalIcon` + `ModelFooting`.

---

## 1. Socket and gem

### Definitions (proposed)

- **Socket**: a place the bake has made ready for one model. It covers the cells it takes, a **bed** (flat ground at
  one level, shaped like the model's footprint), a **rim** (the strip where the land eases from the bed back to its
  own height), an **exit table** (every game exit the place serves, and where it meets the model) and the **playable
  areas** (where each room's people stand). The bake makes it and writes it down; the game only draws what was written.
- **Gem**: the model seated in the socket. It may be one file, a composition of kit pieces (the Dunlending village), or
  a miniature's own land. It carries a **gem sheet**: measured facts about the model (section 4).
- A gem never lies on whatever land is there. The land is made for the gem. The gem is never bent or stretched.

### Kinds

The brief's five kinds mix two questions: *where the bed is* and *where a room stands relative to the model*. The
schema keeps them apart already (`gem_schema.gd:10-14`). This note keeps that split:

| Socket (where the bed is) | Exists | Example |
|---|---|---|
| `land`: a bed in the open world | yes (step 1) | Weathertop crown 4951, the 1089 camp, Rivendell |
| `floor`: a spot on a room's own floor (an instance's, a cave's, at any depth); see 2.6 | yes | the black altar (MAPEDIT.964), Gabil Felak towers (MAPEDIT.993) |
| `span`: a model held over rooms (deck over ground) | drawn by the bridge code, not as a gem | Great Causeway (`bake/bridges_under.py`, `DeckShape`) |
| `surface`: a wall or vault (murals) | schema only | later |

| Room's place (one value per room in the record) | Exists | Example |
|---|---|---|
| `on`: stands on the bed beside or inside the model | yes | the camp's courtyard, a hut by its pond |
| `atop`: stands on a marked walk surface of the model | yes (crown `spots.top`) | crown, rockspire top, tower top, a deck |
| `under`: below a deck or overhang | refused "later" | causeway's 95760-95762, 99350 |
| `away`: the gem stands in another cell, the room looks at it or enters it | yes (Dunlending camp) | the 1089 camp from its three rooms; Tharbad "in a 2x2 place south of these two rooms" |
| `inside`: an instance whose room takes the model's inside look | refused "later" | a trunk, a tower's hall (FEAT.271) |

### The record: one row per place in `data/overlays/gems_hand.json`

The hand part, which Claude writes from the map edit, and the part the bake fills are kept apart. The bake never
writes the hand file. It writes `surface.json` `sockets[]` (exists).

```json
{"id": "gem.blackened-outpost", "socket": "land", "gem": "instance_front", "space": "space:blackened-outpost",
 "model": "<inventory id>", "piece": "<imported piece>", "cells": [[590, -70]], "share": "auto",
 "rooms": {"mume:<111659>": "away", "mume:<111503>": "away", "mume:<112378>": "away"},
 "exits": [
   {"key": "111659 west",  "side": "E", "way": "gate", "size": "large", "leaf": "double"},
   {"key": "111503 east",  "side": "W", "way": "gate", "size": "large", "leaf": "double", "main": true},
   {"key": "112378 north", "side": "S", "way": "gate", "size": "small", "leaf": "single"}],
 "turn": "auto", "scale": "auto", "base": "pad", "replaces": ["sides"],
 "request": "MAPEDIT.1089", "reason": "...", "author": "the user", "made": "2026-11-.."}
```

- New fields: `exits` (section 3), and `scale` / `turn` / `at` as `"auto"` or a number. A number is the user's
  adjustment and wins over the computed value. `area` per room is added for atop/on rooms (section 6).
- Exits are named by the map's own key (`<room> <dir>`, the form `found.json` portals already use). The table never
  copies a room's position. The bake reads the positions from the layout.

### One system: what it replaces

| Old path | Fate |
|---|---|
| `PortalIcon.place_model()` for a space with a gem row | not called; GemStand draws it (`gem_stand.gd` already reads no ground) |
| `ModelFooting.seat()` LEVEL / SETTLED / `draped` / `cut` for a gem's space | not used. Draping and cutting a model are retired for gems |
| `layout_hand.json` `model` on a space (the rockspire, Rivendell's valley) and `footing` | moved into the gem row, then deleted from the space |
| whole-model hand prop lines (`MapProps.seat()`, FIX.82) | the crown's was deleted in step 1. No new ones |
| `waymark` portals of a space that has a gem | become rows of its exit table |
| kit icons (`TownModel`, towers, gates) | stay the **default gem** for places without a row. A row replaces them place by place |
| cave mouths (`cave_mouth.gd`, FEAT.224, `bake/mouth_*`) | carving **not touched**. Decided (Q5): they share the exit table row and the game side (leaf, door state, the bake's placement); `hole` is a valid `way` now. Merging the carving is not planned: a socket flattens land, a mouth needs a rock face |

The guard: `tests/architecture_smoke.gd` already counts `gem_seat` (allowlist 0: GemStand calls no Placement, seat or
footing). **To build**: a runtime smoke in `tests/gem_stand_smoke.gd`: a space with a drawn gem builds no icon model and
no footing (data, so not an architecture count).

---

## 2. The bake

### 2.0 What today's bed code cannot do (found in the review, checked in the code)

- **A gem whose rooms are all `away` has no plate of its own.** Its bed is a rectangle added to the plate of the first
  away room, the "carrier" (`bake/socket_bed.py:238-250`). It is refused when the away rooms stand at different floors
  (`socket_bed.py:215-217`). 1089 has three away rooms, one of them a ledge above: today it fails.
- **No way can end at a door of such a gem.** `corridor()` runs between two room plates, middle to middle
  (`bake/surface_corridors.py:72-77`). An away gem is no plate, so nothing leads to it.
- **There is no scale.** The size comes from the piece's hand `gem` block (`socket_bed.py:132`). `GemStand.spot()` sets
  a place and a turn, no scale (`src/runtime/world/gem_stand.gd:102-106`).

**To build first (new S1)**: an away socket gets **its own plate**, a bed with no room on it, and one approach from each
entering room, ending at that room's door. Rooms at different floors are allowed; the climbed approach gets the stair
rule that exists (`socket_fit.stairs()`).

### 2.1 Step order

The stages are in `docs/current/bake-pipeline.md` "The stages" and the snapshot table "Bake map" (`:158`). Inside the
surface stage the order is (`bake/surface_bake.py`): beds laid (`socket_bed.lay()`, `:257`, after the terraces) ->
corridors (`:270-276`) -> stairs of climbed ways (`socket_fit.stairs()`) -> beds of failed gems taken out again
(`socket_bed.unlay()`, `:278`) -> the tiles solved (`solve_all()`). The surface is solved **after** the corridors, not
before them as the first version of this note said.

Gem work inside it (step 1's pieces in **bold**, the rest to build):

1. **read**: `bake/hand_layers.py` reads gems_hand.json once. **To build**: resolve the exit table against the map.
   Every exit key must exist, and every exit crossing into the socket must be in the table. The gem sheet is read from
   `imported_pieces.json` `gem`.
2. **pre fit** (`socket_fit.pre()`, R1-R5, R7): **To build**: the scale (4.2), the turn (4.4) and the door-to-exit
   match (R5 by position, not only bearing).
3. **bed level** (`socket_bed.bed_level()`): today the median floor of the ways in (`socket_bed.py:61-67`), which
   cuts on one side and fills on the other. **To build** (the user: "take out earth to prepare a fully flat terrain"):
   the bed is **cut, not filled**. Its level is the lowest walked compass way in; higher ways come down by the stair
   rule. The rule test asserts "never above the lowest way in" (a hollow cell may still be filled up to it). An atop room under a model with `floor` and `sink` keeps its own solved floor (exists).
   **Readings win (the user, 2026-11-22: "this is on top of the hill, higher than the surrounding rooms" must never drop the
   place to the exits at the foot of the hill; widened the same day: "the gem should stand where the reading says it
   is", the general height reading, no list of hill words)**: a gem with rooms ON or ATOP it stands at its members' own
   solved floors (the readings, statements, relief and storeys are in them), less their lift (the median for several);
   the ways climb to it by the stair rule, never the bed down to them. An AWAY gem's bed is a **node of the height
   solve** like a room (built 2026-11-22, `bake/gem_nodes.py`); the FALLBACK, the lowest walked way in, only when the
   solve gives the bed nothing. A hand `level` (number, "highest", "lowest") wins. The row says which (`level_source`:
   rooms, solve, fallback, hand; `gem_fit.py` prints it).
   **The node (built, state 2026-11-22)**: `world_bake.solve_stage()` adds one pseudo room per away gem
   (`gem_nodes.nodes()`, from the hand rows and `socket_bed.resolve()`; a refused row or one with a room on/atop adds
   none): id `socket_bed.bed_id()`, at the gem's cells, z 0, its exits the reverse of the ways into the space (found.json
   portals and the exit table: an `up` way makes the node's exit `down`, so the story's way up stands it a storey over
   that room; a compass walk is a walked edge with its limit; CLIMB stays). Every room of the space stands in for the
   node (`stand_in`): the readings' facts (`rekey_facts()`), the HS statements (`story_begin(stand_in=)`,
   `rekey_statement()`; a storey statement is the space's own) and the entering rooms' slope words
   (`room_heights(stand_in=)`); the relief prior is `prior_of()` at its cell. After `story_enforce()`,
   `gem_nodes.strip()` takes the nodes out of rooms, heights, neighbours, limits and the story (statements on a node are
   judged there), and returns heights.json `rooms[bed id]` = {floor, bed}; the surface stage gives it to the socket
   (`give_levels()`, `solved_level`), `lay()` takes it (source `solve`). `gem_fit.py` reads it from the last bake's
   heights.json, else prints "needs the bake". Consumers of heights.json `rooms` were checked: every iterator filters on
   `core`/`sides`/`origin` or looks map rooms up guarded. Tests: `tests/test_gem_nodes.py`. Not yet seen in a bake.
4. **bed plate** (`socket_bed.lay()`, `socket_sd()`): a rounded rectangle of the model's half size plus 0.5
   (`socket_bed.py:301-312`). With 90-degree turns the rectangle is enough; **no outline-shaped bed**.
5. **water first, never moved**: the bed reads water as already decided. R3 fails a bed over water and stays strict
   (section 2.3).
6. **corridors**: each way in is aimed at **its door's point** on the bed's edge, not at the plate's middle. With a
   flat bed and doors at bed level (sill 0) the way ends at the sill's height by construction. **To build**: the door
   point from the exit table becomes the corridor's end (`surface_corridors.corridor()`), for the away plate of 2.0 too.
7. **surface solve**: the bed is one plate among the others. The rim is the plate's skirt, so no new easing code is
   needed.
8. **planes**: the bed is pinned flat at one level (exists). Side pieces stand down along sides the gem owns (exists:
   `replaces: sides`, `bake/side_small.py`).
9. **post fit** (`socket_fit.post()`, R6 ways walkable): **To build**: R10 below, on the final land.
10. **write**: `surface.json` `sockets[]` gains the solved `scale`, `turn`, each exit's door point, and each leaf's
    exit key.

### 2.2 Shaping the land

- **Flat land**: the bed takes up to 100% of its cells (`share` auto). The rim eases into the neighbours' floors.
- **Slope** (the 1089 burned valley, mountains): the bed is **cut into the hill** down to one flat level, never built
  up on the downhill side. Up to 80% of the cells in mountains (`share_of()`). Where the hill leaves only a smaller
  flat seat, the model is **scaled down** to fit it, within the band (4.2). No plinth, no terraced bed, never the grey
  generic foot (`model_footing.gd` `FOOT_PIECE`), never draped.
- **Neighbours' sides at the rim**: where the gem owns its sides, the neighbour lays only land toward it (exists).
  Where it does not (an object model in a normal room), the room's sides stay. The bed must keep **2.5 units clear**
  inside the room's edge on every walked side (R4 extended), so a way does not run into the model.
- **Up and down exits**: a stair spot in the gem sheet (a flight in the model), or a stair the bake lays on the bed
  (exists for a climbed way).

### 2.3 Water (Rivendell, MAPEDIT.903)

Today R3 fails any bed over water, and the river is one level through the valley. Decided (Q3, the user, following
the special-objects worker's earlier proposal): Rivendell is built **in pieces**, not as one model across the river.
1. The river keeps its waterfall and rapids east and west of the place: a river step at named rooms, a hand water
   edit in the water stage, before any socket. This is the only custom part.
2. Three ordinary pieces: the **bridge** as a span (as the causeway's deck), and two `land` gems, the **northern** and
   the **southern** part, each on its own bank with its own bed.

R3 stays strict: no bed over water. The `water: "through"` field, the gem sheet's `channel` and the split bed are
dropped.

### 2.4 Lessons from the cave entrances, applied

| Lesson (where it came from) | Rule for gems |
|---|---|
| The stone ring ignored the exit's direction (memory cave-mouth-not-stone-ring; FEAT.224) | **Direction first.** Doors come from the exit table, and the table comes from the game exits. An icon's facing never decides it |
| Mouths and doors floated or sank because the game read the ground and seated them (FIX.511, FIX.531: "pieces in the middle of the parent room or outside it") | **The bake decides the place and the height.** GemStand reads no ground (exists, architecture test) |
| Three seats did one job (Placement, `MapProps.seat()`, `ModelFooting`) and fixes in one did not reach the others | **One seat**. The old paths are retired per place by a count that goes to 0 (section 1) |
| The land was pushed around the model: a cut pit (FIX.308), a draped town, a hole in flat ground (T13) | **The land is made for the model**, before the model is drawn. A model is never cut, draped or stretched |
| A reading made a walked side impassable (memory exits-decide-passage-readings-the-view) | Exits decide passage. The gem changes the look only. R6 refuses a gem that blocks a way |
| The mouths turned orange (FIX.517) | The gem keeps its own material, blended with the region's colours (`PortalIcon.MODEL_OWN_COLOUR` 0.5). Checked in the pictures |
| Ten unlanded commits were superseded on parallel branches (FEAT.224, 2026-11-15) | Small steps, each landable alone, one owner (section 9) |
| Counts that go to zero worked (FIX.512's doors census) | Each rule has a count in the bake log (`socket_fails`), and a test keeps it at 0 |

### 2.6 The floor socket (decided 2026-11-22, the smallest version)

A `socket: floor` row stands a model on **one room's own floor**: no bed, no plate, no land changed, so it works in a room of a local
space at any depth. The options were (a) a bed inside the instance's layout, or (b) a place in the room's frame. Chosen: (b), since an
instance room's floor is the game's frame and the bake needs no height for it.

```json
{"id": "gem.black-altar", "socket": "floor", "gem": "object_model", "piece": "<piece>", "rooms": {"mume:<server>": "on"},
 "cells": [1, 1], "at": [3.0, 0.0], "turn": 0, "scale": 1.0, "reason": "...", "author": "...", "made": "..."}
```

`at` is [east, north] units from the room's middle (default the middle); `turn` a number or `auto` (a door toward the room's ways);
`scale` a number, else `told` over the model's largest side, else 1. Its rules (`socket_bed.floor_row()`, also in `gem_fit.py`): R7 exactly
one room, `on`; R2 the model inside the room's cell; R5 each compass way out of the room meets a door of the model or its line from the
side to the middle stays clear of the model (a HIDDEN way needs neither). The bake writes the row to surface.json `sockets.floor`;
`GemStand.stand_floor()` stands it. Not in this version: rooms atop a floor model, and a bed or level of its own (a tower's upper rooms
stay the instance's own rooms).

A row whose `on` or `atop` room has no plate of the land (a room of a local space, the Carrock's cave) is refused by R7 naming that room:
such a room goes by the row's `space` with its land rooms `away`, or gets a floor row of its own.

### 2.5 The fit check and the fallback

Exists: R1 drawn in place, R2 big enough, R3 no water, R4 on the grid, R5 doors meet ways by bearing (30 degrees),
R6 ways walkable, R7 places known. To build:

- **R5'**: each table exit has a measured door on its side, at its offset within 1.0, and of its size class (4.3).
- **R10 scale in range**: the solved scale is within the band (4.2).
- **R11 sight**: the camera rule of section 7 holds for the gem's height.

R8 (threshold height) is true by construction with a flat bed and doors at sill 0; R9 (buried or floating) cannot
happen on a cut flat bed. Both are dropped.

What "does not fit" means once beds are cut flat and models scale down (Q1): water under the bed (R3), a stranger room
in the cells (R4), a door that misses its way (R5'), or a model too large even at 0.7 of its size (R10). These are
authoring errors, caught by the dry fit (`gem_fit.py --dry`) before a bake. On a fail the old drawing stays
(`FAILED_KEEPS_OLD = True`, `socket_fit.py:45`) and the bake log names the room and the rule. The "plain place"
fallback is dropped.

---

## 3. Exits, defined once

### 3.1 The table

One row per game exit that crosses the socket's edge or ends in a room on or atop the gem.

| Field | Who writes it | Meaning |
|---|---|---|
| `key` | Claude, from the map (`<room> <dir>`) | the game exit. Its two rooms and direction are the map's |
| `side` | Claude, proposed by a tool | N/E/S/W of the model's footprint **in the world**, for the exit's direction as it arrives (111659's west exit arrives at the **E** side). Up/down: `top` or a stair spot |
| `way` | Claude, from both rooms' words and the exit's door name | `gate`, `door`, `opening` (a gap, an arch, no leaf), `stair`, `ramp`, `hole` (also a cave mouth's, Q5), `climb` |
| `size` | Claude, by the size classes below | `small` (person door, 0.8-1.1 wide, 2.0-2.4 high), `large` (double door or gate, 1.8-2.6 x 2.4-3.2), `cart` (3-4 x 3-3.5; stables, city gates), `great` (city gate, over 4) |
| `leaf` | from `way` and the door flags | `none`, `single`, `double`, `planks`, `stone` (secret), `portcullis` |
| `main` | Claude | the way the model faces at `turn: auto` when bearings tie |
| `at`, `sill` | **the bake fills** them from the gem sheet (4.1). A number in the hand row overrides | offset along the side from its middle, threshold height over the model's bottom |
| `facing` | the bake | the outward bearing after `turn` |
| `leaf_node` | the bake | the model's leaf node (`leaf_<name>`, FEAT.324) this exit opens |

Door state (shut, open, locked, hidden) comes from the game exit's flags every time. It is never stored in the table:
DoorLook (`DoorLook.seen_leaf()`, FIX.512) already reads it.

For 1089 the tool proposes E (111659), W (111503) and S (112378). The south way comes from a *ledge above*, so it may
arrive higher than the camp's ground: then it is a ramp or stair to a gate, or a way onto the wall walk. **OPEN Q7**:
the user decides from pictures. First try: the existing stair rule brings the way down to the bed, then a picture.

### 3.2 (a) The generation prompt

**To build**: `tools/meshy/prompt.py` gains a gem block written **from the table**:
- the footprint shape and size in metres ("a square camp 14 m a side");
- each door by side, size and leaf, **all shut**, in plain words ("a large double timber gate centred in the east
  wall, a large double gate in the west wall, a narrow single door in the south wall near its east end"). FEAT.324's
  evidence: shut doors come back whole, empty doorways came back as gaps or walls;
- "stands on a flat level base; no ground, no grass, no terrain skirt, no base plate". `tools/blender/drop_plate.py`
  stays the rescue;
- nothing beyond the footprint (no overhangs past the wall line), a flat walk surface wherever an atop room stands;
- scale cues: "the door is as tall as a man and a half";
- the picture's view: a three-quarter view from the corner between the two sides with the most doors, so Meshy sees
  them. A door on a hidden side is listed, and is expected to be cut later (3.4).

Words to avoid: the project's word "gem" must not reach the prompt. `family.json` `gems.words` bans gems in the
negative unless asked. The block says "the place" or "the building".

### 3.3 (b) Orientation in the game

The model's own frame (front +Z at turn 0, `GemStand.FRONT_YAW`) and its measured doors give the door bearings.
`turn: auto` = the one of the **four 90-degree turns** that puts every table exit's side on a measured door. If more
than one fits, the `main` exit's door faces its way. The bake writes the turn, and each corridor ends at its door's
point (2.1 step 6). Decided (Q8): 90-degree steps; the user sets no limit, so a hand number at any angle is still
allowed, but the bed then stays the rectangle around the turned model. **To build**: the schema accepts
`turn: "auto"` (today it wants a number, `gem_schema.gd:54`).

### 3.4 (c) Door leaves

FEAT.324 part 1 exists as a trial (`tools/blender/door_leaves.py`: spec `wall, at, width, height, spring, leaf,
swing...`, outputs `_closed.glb`, `_open.glb`, `_openings.json`). **To build**:
- the spec is **made from the table plus the gem sheet**. Wall = the exit's side in the model's own frame (before the
  turn), `at`/`width`/`height` = the measured door, `leaf` from the table. The leaf node is named after the exit
  (`leaf_<dir>_<room>`), so the bake can tie a leaf to an exit by name;
- install.py keeps the openings file next to the piece (FEAT.324 part 2);
- the bake writes, per leaf, the exit key. The game turns it with that exit's state: outward swing (the user's rule),
  stone pushed out and slid aside, hidden = shut and drawn as wall.

### 3.5 Checking the table against the model, and mismatches

After generation, **before install**, the gem sheet's measured doors are compared with the table (a tool, rule R5'):

| Mismatch | What happens |
|---|---|
| door on the right side, offset differs | the table follows the model: `at` is the measured one. The corridor ends there |
| doors all on the wrong sides but in the right pattern | `turn` changes. Accepted when R5' passes |
| a door wider or narrower than its class | inside half a class: accepted, and the scale may move a little (4.2). Otherwise regenerate or cut |
| an exit with no door in the model | first try (the user's idea, Q6): a **painted black opening** on the wall face with a door leaf set on it, no cut. Only where that looks wrong, cut one with `door_leaves.py` (`planks` or `from_wall`). Where the side is not a wall (rock, a corner tower), regenerate |
| a model door with no exit | stays a painted, shut door: no cut, no leaf, never a dark open hole, which would say "a way here". A gaping doorway is closed with `from_wall` faces (Q6: acceptable) |
| fewer than half the exits found | the model is rejected for this place (model-process step 5 "rejected", reason given) |

---

## 4. Fitting models to the bake

### 4.1 The gem sheet (measured at install)

Exists: `install.py` measures width, depth and height (`tools/meshy_kit/install.py:463`) and copies a hand-written
`gem` block (`:486-490`: `size`, `floor`, `sink`, `doors` as bearings, `spots`). It also measures stairs
(`flight()`, `spiral()`). Two problems: `width = max(w, d)`, `depth = min(w, d)` **loses which axis is which**, and
the gem block is typed by hand.

**To build**: `tools/blender/gem_sheet.py` (Blender in the background, like door_leaves.py). It writes the `gem` block:

| Fact | How |
|---|---|
| up-axis, front, origin | the model as exported (+Y up, front +Z). The origin is set to the footprint's middle at the lowest point |
| `size` [x, z] | kept per axis, not max/min |
| `height` | the model's top over its base (for the camera rule, section 7) |
| `base` | lowest point; whether a base plate is there (flat faces over 80% of the footprint at the bottom) |
| `walk` | flat, open-to-sky surfaces from the top-down height grid: courtyard, top, deck. Each as a polygon and height (for atop/on rooms and `spots`) |
| `doors` | candidates from side-on rays (a recess in the wall face) plus four orthographic elevations with a metre grid. Claude reads the elevations and confirms each door's side, centre, width, height and sill. Proposed as a tool, confirmed by eye: the door study measured this way |
| `told` | the model's meant size in metres (from its brief) |
| `triangles` | exists |

### 4.2 Scale

Uniform on all axes, always.

```
room_for   = cells_span * 16 * share - 2 * apron                       (apron 0.5; share 1.0 flat, 0.8 mountains)
           - 2 * 2.5 on each walked side the gem does not own          (the way past it)
s_space    = min(room_for_x / size_x, room_for_z / size_z)              (after the turn)
s_doors    = size floor: smallest door's height * s >= 2.0 for a `small` door, 2.6 (troll height) for `large` and bigger
s          = min(s_space, told / size_largest * 1.3), and s >= told / size_largest * 0.7, and s >= s_doors
```

If `s_space` is under `s_doors` or under 0.7 of the told size, the gem fails R10. The fix is more cells
(`cells` [2,2], the city that "keeps 2x2 icon space", MAPEDIT.501) or a smaller model. It is never a squeezed model.
Figures for the door rule: dwarf 1.25, troll 2.6 (decisions page). Decided (Q4): the 0.7-1.3 band and the troll-high
rule for `large` and bigger.

**To build**: the scale itself. Today there is none (2.0): `GemStand.spot()` and the bed's size need the solved `s`.

Note on the standing rule "a model rescaled to fit counts as new" (memory no-rescaled-models): the user's Q1 answer
("the model has to be scaled down a bit") makes a uniform scale inside the band the user's exception for gems. Outside
the band the old rule holds.

### 4.3 Height

- Bed level (2.1 step 3, the user 2026-11-22): on/atop gems their rooms' solved floors; away gems the height solve's place
  for their bed node (`bake/gem_nodes.py`; the lowest walked way in only when the solve gives nothing); a hand `level` wins.
- Model bottom = bed level - `sink` * s (`pad`: sink 0).
- Door threshold = bottom + `sill` * s, and the walk meets it: a row whose open doors have a `sill` (the piece's
  `gem.doors`) has its bed at the way's floor (the `main` way in, else the lowest walked) less `sill` * s; a room ON the
  gem keeps its floor at the threshold, the bed that much under it. A sill of 0 changes nothing. Doors with different
  sills, or a room atop a model with a sill, refuse the row (R14, `socket_bed.sill_of()`). The one walk check is
  `socket_fit.threshold_faults()`, read by the stage and the release verify. The room planes hold that way's floor
  (`socket_fit.threshold_rooms()`), so the floor the bed was laid from is the final one. No terraced bed.
- Base `set_in` (`"base": "set_in"` on a row): the land comes up against the model's closed walls and over their top edge,
  so its block outline disappears into the hillside; the sides with a door or a walked way stay as they are.
  `socket_fit.set_in_plan()` decides the open sides and the cells the land may rise in (the gem's own and the empty cells
  round it; never a cell with a room, a gem or a river, nor the half cell where a neighbour's way comes in);
  `set_in_land()` raises it inside `hold_beds()`, only ever up, rock falling away at 1.1, with a wander so there is no
  even collar; the bed under the model is held after it. It needs the piece's measured `height` and one closed side (R14).
- An atop room's floor = bottom + walk height * s (exists for `spots.top`, `GroundHeight.baked_floor()`).

### 4.4 Turn

See 3.3. The turn is solved before the bed is laid, because the bed's rectangle turns with the model.

### 4.5 Prompt extras, so models fit by design (summary of 3.2)

Footprint shape and metres; flat level base, no ground skirt, no base plate; nothing past the footprint; doors shut, by
side and size, from the table; walk surfaces flat where rooms stand on top; a scale cue from a person's height; the
house look (`family.json` `shared.looks.architecture`: stylised, hand-painted, chunky, not low-poly). The catalogue row
carries the exit table's ids, so the check (3.5) knows what was asked.

---

## 5. Doors

FEAT.324's trial cut the castle's three doors (a double gate, a plank door on a hollow tower, a hidden stone block) and
the stable's two double doors. It shows that a generated model's painted shut doors can become working leaves. With
the table:

- Every table exit with `leaf` other than `none` gets a leaf node tied to it. Open, shut and hidden come from the
  exit's flags (DoorLook). All leaves open outward (the user, 2026-11-19).
- A model door with no exit: painted, shut, uncut (3.5).
- An exit with no model door: a painted black opening with a leaf, else cut (3.5). For a composed gem (kit palisade,
  `PalisadeRing.of_row()`), the gate pieces come from `socket_bed.gates_of()`, which already gives **one gate per
  entering room** (`socket_bed.py:282-296`; the first version of this note wrongly listed that as to build). To build:
  the gate's side and offset taken from the table row.
- A secret exit (hidden): a `stone` leaf, plain wall while hidden (the castle's east block). A HIDDEN way needs no door in the model at all
  (the user, 2026-11-22: hidden doors stay hidden): R5 and `tools/gem_spec.py` read one rule, `socket_fit.stays_wall()`, on the map's
  `mapxml.hidden_ways()` (either face flagged). An AWAY gem's way counts as hidden when the row's exit table names it.
- A door behind which there is no inside (an instance front): a short dark reveal (`back: true`), as the trial did.
  Decided (Q6): a painted shut door with no exit is acceptable.

---

## 6. Playable area

Today every room stands on its 16-unit cell. The step 1 atop room stands at the crown's `spots.top` height on its own
cell's frame.

Proposed: each `on`/`atop` room in the record gets an **area**, a polygon in the gem's frame. The bake turns it into
the room's ground (`RoomGround.holds()` and the rim the ways end on, `ground_height.gd:981` `edge_point()`), so
people and mobs stand only there:

| Place | Area from | Example |
|---|---|---|
| `atop` | a `walk` surface of the gem sheet (top, deck, wall walk), shrunk 0.4 from its edge | crown flagstones, rockspire top, tower top |
| `on`, outside the model | the bed minus the model's footprint, joined to the room's cell | a hut by its pond |
| `on`, inside walls | the gem's courtyard `walk` surface | a camp entered as a miniature |
| `away` | the room's own cell. No area on the gem. The threshold lies on the room's side | the 1089 rooms: the camp is an instance, nobody stands on it |
| `under` | the ground under a deck, between its supports (the causeway's trail between the column pairs exists) | later |

- **Rockspire** (MAPEDIT.999; `layout_hand.json:12969`, a 30 m needle with a flat top). Decided (Q9, the user's
  picture): the model stands; the room and its playable area are simply placed in the air on top of it, and the rest
  is independent. The area is the measured top, however small; no FEAT.268 zone scale. Two guards: a top under about
  4 x 4 units fails the fit (pick another model or scale), and when more people stand there than fit, they stand
  closer together (a crowding rule, to build with S7).
- `RoomGround.holds()` exists (`src/shared/ground/room_ground.gd:42`) but works on a plate; a room area that is a
  polygon on a model is new work.
- **Great Causeway**: works today as a span (deck rooms atop, 4 rooms under, `bridges_under.py`). It is a reference for
  the area rule, and it is **not moved** into gem rows now (the user, 2026-11-15).
- Ways between areas at different heights (on to atop) climb on the model (a stair spot in the gem sheet) or by the
  storey step (exists for climbed ways).

---

## 7. Camera (new; missing from the first version)

### Exists today (read in the code; no picture checked)

- `SightClear` (`src/runtime/world/sight_clear.gd:18`) leaves out what stands in a 1.6-unit cone round the figure.
  It is fully on below tilt 0.55 and off above 0.8 (`:27-28`). The room view's default tilt is 0.8
  (`src/runtime/app/camera_controller.gd:193`), so in the room view it is off. Only leaves get the 8-unit room cone.
- The camera keeps out of the land and of marked rock only (`src/runtime/ground/sight_land.gd`). Built things are not
  marked; they fade. `GemStand` neither marks nor fades its model (`gem_stand.gd:36-51`). Inferred, not checked in a
  picture: the building fade does not reach gem models.
- Third person may tilt to -0.9, below the figure, looking up (`src/runtime/world/third_person_camera.gd:30`
  `PITCH_LEAST`).
- `under_cover()` (`camera_controller.gd:386`) is true under a roof or in an instance only. Decks are not kept out
  (`camera_controller.gd:62`), as for bridges.

### What goes wrong with gems

| Case | What happens |
|---|---|
| beside a tall gem | at tilt 0.8 a model hides a figure closer than about its own height. A 4 m palisade 9 m away is fine; a 30 m spire hides the rooms behind it, and the eye can sit inside it |
| atop the rockspire | the high view is fine (open air). Third person tilted low puts the eye inside the shaft |
| `on`, inside a walled camp | `under_cover()` is false, so people near the camera-side wall are hidden (not 1089, which is an instance) |
| `under` a deck | the deck is not kept out; a gem deck needs the bridges' look-through |

This breaks the user's rules that nothing may darken or cover the view and that nobody in the player's room stands
behind the camera.

### To build

- **Natural gems** (spire, crag, rock): marked as `SightLand`, so the camera moves round them as round rock.
- **Built gems**: join the building fade. When the gem stands between the eye and the figure's room, the room-wide
  cone (as the leaves have) clears it.
- The gem sheet gains `height` (4.1); the fit check gains **R11 sight**: a gem taller than its distance to a
  neighbouring room's middle on the camera's usual side is flagged for the fade or the mark.
- Gem decks get the bridges' look-through.


### S4 made concrete (design note only; 2026-11-22, read against main `ef78fe98e`; no code)

Decided by Fable, 2026-11-22 (the user may overturn). Two kinds of gem, one rule each, chosen by the row, never by a
model's look guessed in the game:

- **The row says which**: a new field `sight` in the gem row, `"rock"` or `"built"`, written by `gem_draft.py` from the
  piece's `what` words (rock, crag, spire, needle, boulder, hill, mound: `rock`; else `built`) and kept by hand. The bake
  copies it into `surface.json` `sockets[]` (no geometry change, so no bake is needed to change it later beyond a data
  refresh). Today's rows: the crown `built` (a ruin), the camps and the castle and the tower `built`; the rockspire
  (999) `rock`.
- **`rock`: the camera goes round it as round land.** `GemStand.stand()` marks the model `SightLand.mark()` (the group
  `sight_land.gd` reads); the eye then keeps out of it as it keeps out of hills, and third person tilted low never puts
  the eye inside the needle. No fade: rock does not turn see-through (readability rule: nothing darkens, but land is
  never cut either).
- **`built`: it fades like a wall.** The gem holder joins the fade of its carrier room (WallFade's `faded_rooms`): when
  the gem stands between the eye and the focus room (the segment eye -> focus crosses the model's box, as
  `update_walls()` tests a wall), `WallFade.fade_all()` makes it see-through, with the room-wide cone the leaves have
  (8 units) so a figure close behind the camp's palisade is never hidden. The palisade ring is part of the holder, so it
  fades with the tents. In first person nothing fades (as for walls).
- **Gem decks** (`span`, later): the bridges' look-through (`update_bridge()`) applies unchanged once a deck is a gem.
- **R11 sight** in `socket_fit.post()` and `gem_fit.py`: a gem whose height (the gem sheet's `height`, S5; until then the
  piece's `height` from imported_pieces.json, times the solved scale) exceeds the distance from its bed's middle to a
  neighbouring room's middle on the camera's usual side (south of it, the default orbit) is LISTED, not refused: it must
  carry `sight` (an R11 fault only when `sight` is missing on such a gem). The rockspire (30 m, one cell from 115363)
  is the case that needs it; the camps (3-4 m) never do.
- **Atop rooms** (the crown, the rockspire top later): the eye stands over the gem's top; `under_cover()` stays false
  (open sky), so no roof logic. A `rock` gem's own top is land for the eye: the camera's near plane may not cross it.
- **Tests** (rules, fixtures, no map state): a `rock` row's model is in the `SightLand` group and a `built` row's holder
  is not; a `built` holder between a fixture eye and focus is faded by `fade_all()` and restored when the eye moves; the
  gem_fit fixture with a tall gem and no `sight` lists R11.
- **Size**: one session (GemStand marks, the WallFade hook, the row field through hand_layers/socket_bed, R11, the smoke).
  It needs no bake to land beyond the data refresh of `sockets[]` (`sight` rides the next landing bake), and it should
  land before 999's row (the rockspire), which waits for it in the census.

---

## 8. The workflow per map edit (Claude's labour)

| Step | What Claude does | Tool today | To build |
|---|---|---|---|
| 1 read | the user's sentence; the rooms, exits and door names on both sides; the room words | `tools/task_index.py show`, `tools/room_record.py`, found.json portals | - |
| 2 seat | which cells the gem takes ("1n of this room", "a 2x2 place south of these two rooms"); the sockets' kinds and places | by hand | `tools/gem_draft.py`: from the rooms and cells, writes a draft row with the **exit table filled from the map** (keys, proposed sides, way kinds from words and door names) |
| 3 model | an existing model (imported_pieces, `docs/model-requests.md`, FEAT.178's list), a kit composition, or a new request with the table's prompt block | model-process steps 1-6, install.py | the prompt block (3.2), gem_sheet.py (4.1) |
| 4 dry fit | the scale, the turn, R1-R5', R10 from the baked data, without a bake (as STEP1-DESIGN's estimates did by hand) | - | `tools/gem_fit.py --dry`: prints the scale, turn, bed size, each threshold, the predicted fails |
| 5 record | the row in gems_hand.json with provenance; drop the space's old `model`/`footing`/icon | `bake/hand_layers.py` checks provenance | - |
| 6 preview | a preview bake of the place's region | `tools/preview_bake.sh`, only when no package is queued or running | - |
| 7 pictures | from each way in, from above, and standing atop, **only when the user asks** (memory "Pictures on request") | the off-screen capture | a fixed shot list per gem in the row (`shots`), from its exits |
| 8 adjust | the user's words ("bigger", "turn the gate north", "move it 2 west") become numbers in the row (`scale`, `turn`, `at`, `cells`) | by hand | - |

### Hints (S3, `bake/gem_layout.py`): tuning a hard case by hand

The row stays automatic by default (`turn`, `scale` or `size` `"auto"`; a composed gem lists WHICH pieces and how many, `count`,
and the bake places them once, after the ring's gates: the game stands what the row says). Step 8 turns the user's words into a few
hints instead of coordinates. Every hint is held to the same rules as the automatic layout (inside the ring, off the lanes from each
gate to the middle, no overlap, out of `keep_clear`); a hint that breaks one fails the row as **R12** with the hint's name, and
`tools/gem_fit.py` prints it.

| Hint | Where | Meaning |
|---|---|---|
| `scale`, `size`, `turn` | row | a number wins over `"auto"` (no band check on a hand number) |
| `offset` [east, north] | row | the bed moved inside its cells (units); the room for an auto size shrinks by it, R4 holds the cells |
| `level` | row | the bed's level: a number, or `"highest"` / `"lowest"` of the walked ways in (over the readings' choice) |
| `told` | row | the composition's meant size (units across); `size: auto` scales the whole camp by the room over it |
| `kit` | row | a preset of `gem_layout.KITS` (`orc-camp`, `dunlending-village`): its parts when the row lists none |
| `keep_clear` [[x0, y0, x1, y1]] | row | boxes (the gem's own frame, unscaled) no part stands in |
| `lane_width` | row | the lanes' width (default 2.0) |
| `drop` [piece] | row | one listed part of that piece left out per mention (a name with no part is R12) |
| `add` [part] | row | extra parts, with their own hints |
| `at` [east, north] | part | the part stands there (wins); checked by the rules |
| `corner` ne/nw/se/sw, `near` north/east/south/west/middle | part | the part placed nearest that corner, that side's gate (else its middle) or the middle |
| `turn` | part | its turn in degrees (else it faces the middle in quarter steps plus a small turn of its own from the gem id's hash) |
| `role: "centre"` | part | the central feature (a fire), nearest the middle off the lanes |

A row whose parts all carry `at` and that names no hint is a hand layout and is kept as written (the Dunlending village, the crown's
fallen blocks). A part with no hint that finds no place is left out and listed (`dropped` in the sockets row), not a fault.

---

## 9. Rule tests and build steps

### Rule tests (rules, not today's map state)

Each runs on small fixtures, not on the full map:
- every exit that crosses a socket's edge appears exactly once in its table, and every table key is a real exit;
- `side` follows the exit's arriving direction after the turn;
- an away socket has its own plate, and each entering room's way ends at its door's point, also when the rooms stand at
  different floors;
- the bed is flat and never above its lowest walked way in;
- a solved scale is uniform and inside its band (gates `large` and bigger at least 2.6 high), or the gem fails R10;
- each table exit meets a measured door (R5'), and a model door with no exit gets no leaf;
- no space with a drawn gem builds an icon model or a footing: a runtime smoke in `tests/gem_stand_smoke.gd` (the
  architecture test counts regexes per file and cannot see data);
- a natural gem is marked for the camera and a built gem fades (R11);
- the gem prompt block names every table door, says "shut", and never contains a `gems.words` word.

### Build steps (each landable alone)

| # | Step | Proves on | Rough cost |
|---|---|---|---|
| S1 | **Away sockets**: their own plate (a bed with no room), one approach per entering room ending at its door point, rooms at different floors allowed (stair rule); exit table in GemSchema and the bake reader, `turn: "auto"` accepted; `gem_draft.py` fills the table from the map; the architecture count for gem spaces | fixtures; the crown's 4 ways | 1-2 sessions, needs a land bake to land |
| S2 | **MAPEDIT.1089 from kit**: palisade and orc pieces, gates from `gates_of()` at the table's sides; preview; the ledge way by the stair rule; pictures for Q7 | the camp, three gates | 1 session, no model |
| S3 | **Scale and seat**: uniform scale in the band, the four 90-degree turns, the cut-only bed level; R5', R10; `gem_fit.py --dry`. **State (feat/sockets-s3, 2026-11-21)**: built `socket_bed.solve()` (scale, `size: auto`, `turn: auto`, R10), the kit layout and its hints (`bake/gem_layout.py`, R12), `gem_draft.py --kit`, the scale in `GemStand.spot()`; the 1089 row regenerated by the tools. Not built: R5' (needs S5's measured doors); the door-height floor of the scale is skipped while gem blocks carry bearings only. Bed level per the user's 2026-11-22 rule (2.1 step 3): on/atop gems keep their rooms' solved floors (the crown unchanged), away gems at their bed node's place in the height solve (built 2026-11-22, `bake/gem_nodes.py`; the fallback lowest walked way in only without one), hand `level` | fixtures plus a dry run on 1089 | 1 session |
| S4 | **Camera**: natural gems marked, built gems in the fade with the room cone, gem decks looked through; R11. **Design made concrete 2026-11-22** (section 7, "S4 made concrete": a row field `sight` rock/built) | the crown, the rockspire, fixtures | 1 session |
| S5 | install.py keeps axes; `gem_sheet.py` (size per axis, height, walk surfaces, door candidates, elevations); the crown's hand block replaced by measured values | the crown, the castle of the Broken Road | 1 session, Blender only |
| S6 | Gem prompt block in `tools/meshy/prompt.py` plus `test_prompt.py` cases | the next batch file | small |
| S7 | Door leaves from the table: first the painted black opening with a leaf; `door_leaves.py` cutting only where that fails; the bake ties leaves to exits | the castle of the Broken Road (MAPEDIT.562), the stable 113720, then 1089 | 1-2 sessions |
| S8 | Atop areas from walk surfaces (room placed on the top, minimum 4 x 4, crowding); the rockspire | MAPEDIT.999 | 1 session |
| S9 | **Rivendell in pieces**: the falls and rapids as a hand water edit; the bridge as a span; the northern and southern parts as two land gems | Rivendell 6969 (MAPEDIT.903) | 1-2 sessions, custom water |
| S10 | One map-edit pack per old icon: MAPEDIT.501 (city 2x2), 1019 (landmark), 476 (chief's house), 562 (castle), 993 (towers); FEAT.271 houses and FEAT.297's buildings join here; 1089's generated camp replaces the kit one | each place | 1 small session per pack |

S1 is the base; S2 can start once it lands. S3 and S4 need no new model. S5-S7 can run beside S2-S4.

---

## Decided (the user's answers, 2026-11-20)

1. **Q1 fallback**: "does not fit" is rare: the land is cut flat, and a smaller seat means a smaller model within the
   band. The rest are authoring errors for the dry fit. The old drawing stays on a fail; no "plain place".
2. **Q2 1089**: built quickly from kit now; a generated model later.
3. **Q3 Rivendell**: in pieces: falls and rapids, the river flows, then the bridge, the southern and the northern part.
   Custom only in the water.
4. **Q4**: the 0.7-1.3 band; troll-high gates (2.6) for `large` and bigger.
5. **Q5 cave mouths**: share the exit table and the game side; the carving stays separate. "If you see options, why
   not": nothing more is merged now.
6. **Q6**: a painted shut door with no exit is fine. A painted black opening with a leaf may serve exits the model has
   no door for.
7. **Q7**: decided from pictures (S2).
8. **Q8**: no limit; 90-degree steps as the rule.
9. **Q9**: the room and its playable area are placed in the air on top of the model; the area is the top, however
   small (minimum about 4 x 4).

## S1 made concrete (Fable, 2026-11-21, read against main 9d6cb4ccf)

Corrections to the plan above that S1 must carry:
- **Who draws an away gem**: `GemStand.carrier()` (`gem_stand.gd:89-93`) falls back to the row's `carrier`, written only
  by today's carrier branch (`socket_bed.py:249`). With its own plate the row keeps `carrier` = the `main` exit's room.
- **Portal sides**: a side entered through a portal is in `C.portal_sides` (`surface_bake.py:147-156`), which narrows the
  plate (`surface_plates.py:177-179`), cuts a door face (`surface_cuts.py:212-218`) and adds a door box in the planes
  (`planes_faces.py:751-758`). Sides named in a gem's table leave `C.portal_sides`, so `pre()` runs before the plates.
- **Away gems get no R6 today**: their ways carry direction `walk` (`socket_bed.py:214`), so `ways_in` is empty and
  `socket_fit.stairs()` never sees them. S1b writes `ways_in` as `[room, bed id]` with the real direction.
- **`turn: "auto"`** breaks `gem_schema.gd:54`, `bake/hand_layers.py:176` and `socket_bed.py:147`; read as 0 until S3.
- **Frames**: `gates_of()` gives sides in the gem's own frame as words; the table's `side` is N/E/S/W in the world. S2
  converts.

**The bed plate (S1b), after the bridges' precedent**: a pseudo-room dict `C.beds` beside `C.bridges`, its plate from a
`bed_plate()` shaped like `bridge_plate()` (`surface_plates.py:227-239`).
- Id: a numeric string (ids sort with `key=int`; `corridor()` hashes `int(a)*31+int(b)`), negative and stable:
  `-(crc32(gem id) % 2**31) - 1`.
- Room record: `rect` the gem's whole cells, `cx/cy` the bed centre, `f` the level, `cls` of the main entering room,
  a non-water `terrain`, `sides "FFFF"`, `kind "bed"`, `exits` one compass exit back to each entering room (from the
  table).
- Plate: the bridge plate's keys plus `kind "socket"`, `half`, `turn`, `off (0,0)`, `socket`, `cap`, `reach`.
- Merge points (where bridges merge): `surface_bake.py:327`, the `walked_pairs` call (`:272`), `planes_region.py:196`,
  `tools/room_planes.py:230`, `tools/land_features.py:38`, `bake/surface_paint.py:124`. To check: lookups of
  `C.rooms[...]` by plate id (`planes_region.py:583+`, `surface_outputs.py:111`, `paint_stage.py:45`,
  `water_bake.py:998,1585`) and `side_land.py:536` for a stair pair holding a bed id.
- Free from existing code: `classify()` gives "built" for a socket plate (`planes_faces.py:803`), `room_planes.py:279`
  holds a plate with `socket` flat, the whole-cell rect gives `shared_side` faces to each entering room.
- The carrier branch (`socket_bed.py:238-249`) is deleted: entering rooms keep their plates. `unlay()` removes the bed
  plate, its record and its pairs.

**The approach**: `walked_pairs()` stays; after it, `pairs[key]["ends"] = {bed id: (i, j)}`. In `corridor()` the end
given replaces the plate centre, `lat = 0`, the control point on the door's outward normal, the end about 1 unit inside
the rim so `rim_split()` crosses at the door. Until S3 measures doors, the door point is the middle of the table side
(or `gates_of()`'s offset). A ledge about 2 or more above the bed will likely list under `climbs`: that is the Q7 picture.

**Split**: S1a = FEAT.348 (schema, exit table, `turn: "auto"`, `gem_draft.py`, the runtime smoke; the surface output
identical for the shipped rows; no bake). S1b = FEAT.349 rides with S2 = MAPEDIT.1089 in **one** landing bake.

## OPEN for the user

- **Q7 the ledge way (112378)**: a ramp or stair down to the camp floor, or arriving higher (wall walk, upper gate).
  Pictures after S2.
