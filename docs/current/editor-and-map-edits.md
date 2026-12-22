---
status: current
checked: 2026-11-27
---
# Editor and map edits

How the map is changed by hand: the overlay (prop) editor for what stands in a room, the headless `tools/geo.gd` and
its script commands for where rooms stand and which local space holds them, and the tickets a player files
(`#createticket`). The typed and pointer geometry editor in the game (m- and s- words, Rooms and Spaces modes, `mview`,
`mhelp`) was retired (the user, 2026-11-27; FEAT.364): an m- or s- word typed in play goes to MUME like any other.
What the overlay's sections mean is in `docs/current/map-layout.md`.

## File map

| Path | Role |
|---|---|
| `src/runtime/editor/props/overlay_editor.gd` | The PROP editor, `OverlayEditor`: selection, drag, undo stack, recovery file; props and the room's places. No geometry-editor class is left (`tests/test_prop_editor_split.py` forbids the names) |
| `src/runtime/editor/props/editor_panel.gd` | `OverlayEditorPanel`: the prop editor's panel down the left side |
| `src/runtime/editor/selection_marker.gd` | The rings drawn on what is selected |
| `tools/edit/geometry_ops.gd` | `GeometryOps`: every geometry operation once, no scene; `run`, `plan`, `apply`, the verbs and help |
| `src/runtime/features/edit/ops_*.gd` | The verbs by family: rooms, occupancy, space fields, membership, groups, macros, relax, lift, clashes, where, heights |
| `src/runtime/features/edit/mapedit_request.gd` | `#createticket` (was `mrequest`): a request's context captured and queued for the Worker |
| `src/runtime/features/drawn_place.gd` | `DrawnPlace`: where a room is drawn (its space, group, storey) for the room panel and the dossier |
| `src/runtime/app/overlay_document.gd` | `OverlayDocument`: load, save, watch on disk, adopt a laid-out overlay; the Overlay menu's actions |
| `src/runtime/app/navigator.gd` | `#goto ID` (was `mgoto`) |
| `src/shared/map/map_overlay.gd` | `dead_positions()` |
| `tools/found_gd/layout/room_positions.gd` | Why a hand position is not applied (`frame_reason()`, `stale_entry()`) |
| `tools/geo.gd`, `tools/geo_tool.gd` | The headless tool: its door, and its logic (`main()`, `run()`) |
| `tools/spaces.gd`, `tools/elevation.gd` | Retired doors: each prints the geo command to use and edits nothing |
| `tools/rekey_overlay.gd` | Deprecated wrapper kept for its command line |
| `tools/finds.py`, `tools/mapedit_inbox.py` | The Worker's request queue; writing MAPEDIT task records |
| `data/lost_places_known.json` | The lost hand places the shipped layers held when FEAT.79 was built; it only shrinks |
| `tools/place_by_hand.py`, `tools/place_by_hand/*.json` | Writes a spec of hand placements into `data/overlays/layout_hand.json` |
| `tools/rooms_where.gd`, `tools/rooms_where_diff.py` | Where rooms stand, before and after a placement |
| `tools/geometry_check.py` | Compares two `tools/arrow_census.gd` census files |
| `data/world_overlay.json` | The user's overlay, the default file the editor opens and saves (never written from a worktree). Every layout run of the bake reads it last (`overlay_load.layout_layers()`), so a saved move counts in the next bake |
| `data/overlays/layout_hand.json` | The shipped hand layer (`geo --shipped`, `place_by_hand.py`) |
| `user://share/outbox/` | Requests and play updates waiting to upload to the Worker |
| `user://share/sent.txt` | The ids the Worker took from this machine, `<kind>:<id>` a line: an update with the same content id is not queued again (`FindsShare.was_sent()`) |
| `user://overlay-recovery.json`, `user://geo-journal/` | Unsaved changes after a crash; geo's apply journal |
## Opening the editor

The editor is a developer's (FEAT.77): its panel and pointer are there only in developer mode, which is
**Settings › Data and logs › Developer menu** (`MenuRegistry.developer`). A game run by `run.sh` on a machine whose
`machine.conf` says `DEV_MODE=1` starts in it whatever the settings say (`MenuRegistry.machine_developer()`, from
`INDEMMA_DEV_MODE`; docs/setup.md); an exported release never does, and a `--script` run (a test, a tool) is never given
it, so every test sets it itself. Turning it off shuts the editor. `#createticket` (any player's ticket) and `#goto` (the
view only) are client commands of every player's, not the editor's.

Tick **Settings › Data and logs › Developer menu**, then **Developer › Edit the overlay** in the game menu, or
Ctrl+Shift+E (`#dev editor`; developer commands answer only while that menu is on). The panel
stands down the left side. **Developer › Overlay** holds Load overlay…, Save overlay as…, Default overlay,
Indoor / outdoor, Keep room props and Props in this room… (`src/runtime/app/main_menu.gd`).
The panel has no mode selector: it is the prop editor alone (the Rooms and Spaces modes went with FEAT.364).

## Things: props and the room's places

A click selects a prop, one of the room's places, or the room; a drag moves it across the room's floor.

| Input | Action |
|---|---|
| Drag | Move it; Ctrl snaps to half a unit (`OverlayEditor.SNAP`) |
| Wheel while dragging | Turn it 15° (`TURN`), always; Shift does not change the wheel |
| `[` `]` | Turn the selected thing 15°; Shift with them turns 90°. Read by key position. A way down always turns in quarters |
| Delete | Take the selected prop out |
| Ctrl+Z, Ctrl+Y / Ctrl+Shift+Z | Undo, redo; while typing on the command line, Ctrl+Z undoes the typing |
| Ctrl+S | Save the overlay |
| Escape | Clear the selection |
| Right click | Add a prop here, remove or pin the prop, put it back ("Let the rules place" it), set a spot here, reset the room's entry |

A prop's origin is one of: seeded (from the region's `accents`), words (`data/props/rules.json`, baked into the props layer, so their ids read `baked:`), reading
(`data/overlays/readings.json`), hand (the room's `hand` list), or listed (the room's own `props`). Ids name the
origin and the count: `baked:chest#0`, `reading:bridge:stone@east#0`, `list:well#0`, `hand:bench#1`,
`seed:crate#0`. The room's places are `exit:up`, `exit:down`, `spot:player`, `spot:mobs`, `spot:group`,
`spot:guildmaster`, `spot:shopkeeper`, `spot:innkeeper`, `slot:quadrant:nw|ne|sw|se`, `slot:corner:...` and
`slot:center`. **Show the room's places** draws a ring at each; a prop over a place is taken first, and a second
click at the same point takes the next thing there. What spots and slots do to placement is in
`docs/current/props-and-figures.md`.

The panel's buttons, by section:
- **This room:** **Go there** (a room not built in detail), **Pin all** (every prop stays where it stands now) and
  **Reset room**, which returns the whole room's entry in the edited file to the layers below, every change made to
  the room and not only to the selected prop; it can be undone.
- **Selected:** **Pin here** records the prop's position and bearing. **Let go** (the room menu says "Let the rules
  place it") is Put back: it drops the hand position and facing so the rules place the prop again, and **keeps a
  changed scale**. **Remove** takes it out. The turn buttons turn it 15°. **Replace with ↓** swaps the selected prop for
  the kind chosen under Add a prop, keeping where it stands (a hand's prop is changed where written; any other is
  removed and a hand's prop put in its place). For a way up or down the **Way** chooser picks what the way is, in
  the order of `RoomWays.KINDS`, or returns it to what the room's words say (the first entry).
- **Add a prop:** the search matches the names as shown, so spaces and underscores are the same ("stone bench" finds
  `stone_bench`), and the placement class too; no match says so in the list.

The panel lists the room's things with their origins, then the selected thing's evidence and its east, north,
facing and scale as fields, then a filtered list of prop kinds to add (a whole name such as `flowers:red` is added
as typed). Limits: props move only in rooms built in detail (`MapWindow.radius`, the Graphics preset's row `DrawReach.window_cells()`; fewer
in first person, `EYES_REACH`); other rooms offer **Go there**. A prop cannot be dragged into another room. Fields
outside `OverlayEditor.ROOM_FIELDS` (Indoor / outdoor) rebuild the whole window; `LAYOUT_FIELDS` (`position`,
`size`, `elevation`) lay the map out again.

## How an edit is written

A hand's change is written beside what it changes, so the room still says why each thing is there:
- `place`: id → `{at, facing, scale}` for things the room's own lists did not put there (words, readings, seeded
  accents, the places); merged id by id across layers.
- `remove`: ids taken out, whatever put them there (`suppress` still removes a whole kind).
- `hand`: what a hand added, beside everything else.
- `fingerprints`: id → a short hash of what a change to a baked, reading or seeded prop was made to.

Positions are in the room's own frame: `at` is east and north of its middle in room units (−8 to 8; a cell is
16, `Grid.SIZE`), optionally a height; `facing` is a compass bearing (0 north, 90 east). Writes round to 0.01
(`PRECISION`). Keep room props writes each derived prop with its `origin` and `evidence`.

A save writes only the edited layer: what differs from the layers under it. `OverlayIO.save_file()` writes one line
per section, room, field and list item, keys sorted, so moving one prop changes one line and saving twice writes
the same bytes. Schema, merge order and the other sections: `docs/current/map-layout.md`.

### Changes that no longer match

A change to a `baked:`, `reading:` or `seed:` id carries its fingerprint (`OverlayEditor.FINGERPRINTED`). When the
rules or a new export give the id to something else, the change is not applied to it; when the id names nothing,
the change does nothing. Both are reported: opening an overlay says how many, the panel offers **Drop them** and
**Keep them on what they name now** for the room, and **Check every change in the file** runs the whole check. A
change without a fingerprint is taken on trust.

### Room keys and a new export

A room with a MUME id is keyed `mume:<id>`; one without is keyed by its MMapper lineage id `mm:<id>`
(`OverlayKeys.stable_key()`, FIX.915). Older map-id keys are read and saved as
these keys; `geo rekey` rewrites files the game does not save. These keys are the baked map's own: the live
session places the body by MUME's `serverId` alone and does not compare MMapper's map with the loaded one (ADR 0169).

## The overlay file

- **Default.** `data/world_overlay.json` (`OverlaySchema.GAME_OVERLAY`), unless another was loaded (`map-loader.json`
  in `user://` remembers it). It is read from `res://` only: no build writes the checkout (ADR 0183). A save of a
  project file goes to `user://overlays/<name>` (`OverlayDocument.save_target()`), which is then the open overlay;
  Save overlay as… writes any other path as given. Default overlay goes back to the shipped file.
- **Watched on disk** about once a second (`OverlayDocument.watch_overlay()`): told by time and size, confirmed by
  md5. With nothing unsaved a change is taken up ("Overlay reloaded from disk."); with changes unsaved the File
  section offers **Reload from disk** and **Keep mine**. The game's own saves are noted and never taken for one.
- **A save that finds the file changed** since it was read writes the game's version beside it,
  `<name>.game-<time>.json`, and keeps the edits unsaved (`save_overlay_beside()`).
- **Recovery.** Two seconds after a change (`recovery_delay`) the would-be file goes to
  `user://overlay-recovery.json` with its overlay and map. Opening that overlay after a crash offers **Restore them**,
  **Discard them** or **Later** (moved to `overlay-recovery-later.json`). Saving or discarding deletes it. Test runs
  neither write nor offer it.
- Loading another map or overlay, the default overlay, or closing the window asks first when changes are unsaved.

## Standing growth on dry land

Use `data/overlays/growth_hand.json` for a map request that changes automatic trees or shrubs.
Under `rooms`, use the portable room key and include a nonempty `reason` and `request` (the ticket ID).
The next cover bake (7c) uses the hand value before the reading for each supplied field.

- `trees` accepts `none`, `scattered`, `open`, `thick` or `impenetrable`.
- `under` accepts `none`, `few`, `patches` or `whole`. Omit either field to keep its own reading and defaults.
- Use `"bare": true` alone with the reason and request to remove automatic trees and undergrowth.
  This preserves the ground covering and separately placed props.

## The commands

The verbs of `GeometryOps` are the language of map-edit scripts, run from the shell by `tools/geo.gd plan|apply`
("From the shell" below); the game no longer takes them typed (FEAT.364), and what the sections below say of the
retired editor's pointer, panel buttons and marks is history. A room command acts on the selected rooms (`mselect`
in the script), a space command on the selected space (`sselect`). Refused in Discovery mode and with no map. The
verbs and their one-line help are `GeometryOps.HELP` and `HELP_KINDS`.

| Kind | Commands |
|---|---|
| Rooms | `mincx`/`mincy`/`mincz [N]`, `mdecx`/`mdecy`/`mdecz [N]` (N a float; a storey whole), `msetx`/`msety`/`msetz V`, `mset X Y [Z]`, `msize W H\|off`, `mraise U\|off\|auto`, `mscale S\|auto`, `mframe SPACE\|world`, `mrelax X0 Y0 X1 Y1 [scale S] [order W] [iterations N] [pin ID ...]`, `mreset`, `mkeep`, `mwhere`, `mstale [move\|keep\|drop [ID...]]` |
| Spaces | `msquash A B [C side]`, `mpack A B [C ...]` (preferred), `snew`/`ssquash`/`sinto [NAME]`, `sadd`, `sremove`, `sdraw miniature\|instance\|hidden\|group\|legendhome\|auto`, `smodel MODEL\|auto`, `sscale S\|auto`, `sname NAME`, `salias add\|remove NAME`, `sreject`, `srestore`, `sreset`, `smerge [A] B`, `ssplit [NAME]` (`sdoor` went with the anchor, FEAT.83: `sfront`) |
| Footprints | `sincx`/`sincy`/`sdecx`/`sdecy [N]`, `ssetx`/`ssety V`, `sset X Y`, `ssize W H`, `sface DEG`, `sfront [ROOM] DIR`, `sportal [[ROOM] DIR [look\|icon\|model\|size\|sink V\|auto] [reset]]` |
| Selection | `mselect [ID...]`, `madd [ID...]`, `mdrop [ID...]`, `mclear`, `mcarry on\|off`, `sselect [ID]`, `shere`, `sclear` |
| Frames | `mlift`, `mput [X Y [Z]] [in SPACE\|world]`, `mput front [SPACE]` |
| Clashes | `mclashes`, `msqueeze [N]` (FEAT.78, "Rough moves and clashes") |
| Heights | `mstorey N`, `mheight [above B [by U] \| level B \| at U \| off]`, each `[-- REASON]` (FEAT.81, "Heights of the world") |

- Bare `mselect` replaces the selection with the room looked at; `madd`/`mdrop` add or take out that room or the ids.
- `msize` keeps the rectangle's south-west corner; `mscale` is the room's own contents scale (0 to 1; `auto` the
  smaller of width, depth and 1); `mframe` is `sadd` into a space or `sremove` into the world. `sremove` takes any
  room out, the one the space is entered by too (it is then entered by its next way in); `sadd` and `sremove` store
  the space's `frame` and `parent` where its entry has neither, and pin each other room of it whose cell the change
  would move where it stood, as its `local` (FEAT.83 step 2).
- `msquash`/`mpack` write each room's size and centre in one step with `origin: macro` and the command as
  `evidence`; `ssquash`/`sinto` make a miniature instead. `mrelax` (`OpsRelax`, at most 300 rooms of one frame)
  writes `origin: relax`.
- `sdraw group` writes a miniature's rooms as rooms of the frame round it where they are drawn, keeping the space to
  select and drag them; refused for a non-miniature, one nested in a miniature, or one drawn turned (`OpsGroups`).
- `sreject` turns a rule's space down or dissolves a hand's; `srestore` writes `accepted`; `sreset` drops the
  file's entry for the space.
- `#goto ID` (`Navigator.goto_command()`, a client command, was `mgoto`) relocates the view to a room by MMapper id,
  `mume:` or `mm:` key; it never enters a deathtrap or an undiscovered room, and in a game moves the view only.
- With no session attached, `n e s w u d` on the command line walk the explorer (`SessionController.run_line()`); with
  `offline-door` they are the only bare client words left (`ClientVerbs.ALLOWED`).

Room ids in a line are `mume:<id>`, `map:<id>` or `mm:<id>` (`MapLayout.resolve_key()`). A bare number is never taken
in a geo script (`allow_bare_ids` false). A refusal reads
"Refused: why [the ids in the way]" with a code from `GeometryOps.CODES`; a written step says "Done: …".

### Scripts

A script is one command a line; `#` at a line's start or after a space starts a comment; `select` and `space` stand for
`mselect` and `sselect` (`GeometryOps.script_lines()`). `geo plan` runs the lines on a copy of the overlay
(`GeometryOps.plan()`, laid out again after each step whose outcome only the layout can say, `SETTLES`) and says each
line's outcome and the map after it (jumps, stale and dead positions, the layout's warnings), writing nothing; the first
refusal stops it. `geo apply` writes the same, with a journal entry.

### Ways in and Portals (FEAT.83 step 6)

A space is a frame with members and Portals, not an anchored room (docs/tasks/archive/space-model/DESIGN.md 2.9). `snew`,
`ssquash` and `sinto` mint the id from the name (`space:<slug>`, `SpaceSchema.mint()`), choose the main way once
(`OpsMembership.way_in()`: across a side before up or down, from a room of the frame it stands in, into the first room
for `ssquash`, then the room stood in or looked at), seed the frame's numbers once from the room that way leads into and
store the parent. Any room may then be taken out, moved or deleted from the map, that one too: every other room stays
where it stood (the membership op pins a room that would move as its `local`). `sadd` of the room the main way leaves
from chooses another way in; the Portals stay where a hand put them (membership only: the window does not grow). The
footprint verbs act on the front Portal (`OpsPortals`), written absolute in the frame round it, so it stays put when
the way changes; a Portal far from its way in is written with a warning. `salias add|remove NAME` keeps players'
nicknames ("vellum") in the hand's entry; `sselect`, `mframe`, the Spaces section and the map's search find a space by
its name or a nickname, a hand's first (`SpaceNames`). A save writes overlay schema 4 (`OverlayIO.saved()`), the
shipped hand layer too.

### Merge, split and Portals (FEAT.84)

- `smerge A B` (or `smerge B` with A selected; ids, names or nicknames, one word each): B's rooms join A standing as they
  stood in B (both frames are MMapper's cells, storey 0 at its rooms' own cells, so a room keeps its cell; one A's own
  layout would stand elsewhere is pinned as its `local`), A's rooms stay where they stood, B goes with its Portals (a
  hand's own line removed, a rule's or a layer's turned down), and the spaces standing in B stand in A. Refused into
  itself and for A inside B.
- `ssplit [NAME]`: the selected rooms, all of one space and not all of it, leave as a new space of its family and
  display, standing as they stood; the main way, frame and parent are chosen and seeded once as `snew`'s, so its seed
  room may be taken out, moved or deleted right after. The new space is selected to show its Portals.
- `sfront [ROOM] DIR`: the space is entered first by that way (the room named or the one looked at); a front Portal a
  hand placed stays where it stands, one the layout fits follows the new way.
- `sportal` lists the space's Portals (the front first); `sportal [ROOM] DIR` selects one; with `look model|none`,
  `icon NAME`, `model PATH`, `size M`, `sink M` (or `auto`), or `reset`, it restyles it: another way's Portal is the
  hand's entrance at that way, the front Portal takes `look none|auto` and `icon`.
- With another way's Portal selected (`sportal ROOM DIR`, or a click on its mark), the steps (`sincx` ...), `ssetx`,
  `ssety` and `sset` move its model and `sface` turns it: the hand's entrance at that way gets `at` (the model's middle,
  in cells of the frame it stands in) and `facing` (a bearing), its look kept (alone they make the entrance display
  `rule`: the rules' model, placed; schema 4 writes them in the way's Portal with no `look`). `ssize` is refused there
  (`sportal ... size M` sizes a model). Only a Portal drawn as a model moves: one drawn by its room (a door, a stair) or
  not at all is refused. The model moves; the cell the rules took for it stays taken (`MapLayout._side_cells`), and
  the bake's doors read the Portal's `at` once found.json is refreshed. No drag of it with the pointer yet.
- With the pointer, in Spaces: every Portal of the space the commands act on has a mark (the front pale blue, others
  green, the selected one twice as large); a click on a mark selects that Portal. The selected space's front Portal has
  a handle at each corner, which a drag stretches with the opposite corner still (`ssize` then `sset`). The Spaces
  section lists the Portals (a click selects, a double click goes to the room outside, Make front is `sfront`)
  and has Split off (`ssplit`); the room menu lists the Portals of the ways from the room.

### Lift and put (FEAT.80)

- `mlift` takes the selected rooms up (else the room looked at), the rooms over and under them where `mcarry` says, all
  of one frame, with their arrangement: centres, storeys and sizes as they stand once the steps not laid out yet are.
  It writes nothing; `GeometryOps.lifted` holds them (`OpsLift`) until the next `mlift`.
- `mput [X Y [Z]] [in SPACE|world]` puts them down in the frame named, else the frame of the room looked at (the world,
  a space or a miniature): the first lifted room's centre at X, Y and storey Z (Z where it was lifted when not given;
  with no X Y every room at the numbers it was lifted at, since every frame counts MMapper's cells), the rest beside it
  as they stood. Into another frame the rooms leave every space they were in that the target does not stand in (the
  last rooms of one dissolve it) and join the target, every other room of both standing where it stood (pinned as its
  `local`, as `sadd`/`sremove` pin); each room's place is written in the target, a `local` in a space and a `position`
  in the world, nothing where the target's own layout stands it there anyway, and a size made in the frame it left is
  made in the target. Into the frame they were lifted from it is a move as `mset`'s. In the editor a drop onto rooms
  is rough and leaves a Clash (below); refused onto a footprint or a side way's model, onto a taken cell where the ops
  are strict (a script from the shell), into a group, and for the room a space is entered from put into that space.
- `mput front [SPACE]` puts them down in front of the space's front Portal (the selected space, else the one here), in
  the frame that Portal stands in: beside it on the side its way comes from (toward the room outside, else against the
  way's direction), centred on it, the first place within 8 cells where nothing stands, shifted by whole cells, the
  first lifted room on the storey of the room outside.
- The panel: Lift and Put down in this frame (`mput`) in Rooms, Put lifted in front (`mput front`) in Spaces.
- **Put down at the pointer** (Rooms; `PointerDrop`): the next click on the floor puts the lifted rooms down there, the
  first lifted room's middle under the pointer, snapped to a quarter cell (Ctrl: whole cells), in the frame of the room
  under the pointer (else the window's), on that room's storey (else the storey lifted at). Until then their outlines
  follow the pointer: pale where free, amber where the drop stands them on rooms (a Clash: the editor is rough), red
  where a footprint or a side way's model refuses it. The click runs `mput X Y Z in FRAME`, echoed as typed, and
  disarms; pressed again, the button disarms; nothing lifted, it is refused.

### Rough moves and clashes (FEAT.78)

A Clash (CONTEXT.md) is two rooms a rough move left standing in the same place: rectangles of one frame, one storey
and one storey band sharing some area, one of them placed or sized by hand (or written by a step not laid out yet).
The retired typed editor moved roughly (`GeometryOps.rough`, off everywhere now): `mset`, the steps, `msize`, a drag,
a corner handle and `mput` could stand a room on another; a space's footprint and a side way's model still refuse
(`footprint_taken`). A drag's outline is amber where the drop would clash, red where it would be refused. The
shell's scripts (`tools/geo.gd plan|apply`, `GeometryOps.plan()` outside the editor) are strict, and so are the
macros, the groups and `mrelax` everywhere (`OpsRooms.place_rects()` is never rough), and the layout's rules: none of
them makes a clash.

- Every clash is found again after each step and layout (`OpsClashes.find()`, reading the steps not laid out yet): a
  red grid on the floor of both rooms and a floating Squeeze button between them (`ClashMarks`), and the command line
  says each new one ("Clash N: A and B at x, y, z in FRAME").
- `mclashes` lists them, numbered; `msqueeze [N]` (and Squeeze) runs `mpack` on the rooms of clash N, or of the one a
  room selected or looked at is in: the room that stood there first (the one no hand placed, else the larger) keeps
  its rectangle and the rest share it from west to east, written as `mpack` writes (`origin: macro`). Where another
  room stands in that rectangle, `mpack` refuses: move a room off by hand instead.
- An Edit pack closes with none (FEAT.76): `tools/geo.gd clashes` lists them and is refused (exit 1) while one stands;
  on main `tests/hand_edits_hold_smoke.gd` checks the shipped layers have none. Until FEAT.76's runner says when a
  pack is open, the editor is always rough and these two checks are the guard.

### Hand positions the map moved

A room's `position` names the frame it was made in and the cell the layout had it at (`was`). It is not applied, and
is reported, when:
1. `frame_rejected`: its space is turned down;
2. `frame_undefined`: no layer names that space and the rules do not find it;
3. `room_not_in_frame`: the room is in another frame now;
4. `moved_by_map`: its frame holds the room, but the layout no longer puts it at `was` (stale, `OpsWhere`).

`RoomPositions.frame_reason()` decides 1-3; `MapOverlay.dead_positions()` adds sizes and a layer's refusals. A
position made in a rules' space that a hand's space stands in for is re-pointed (`MapLayout.repointed_positions`).
`mwhere` lists them, and `mstale move` (shift `at` by now − was), `keep` (write now as was) or `drop` (take the line
out) answer all or the rooms named; a dead position can only be dropped. Every step that writes a position writes its
`was`.

**Lost hand places (FEAT.79).** A position of 1, 2 or 4 is a lost hand place (`OpsWhere.lost()`: off_lines()'s stale and
dead lines), and one of 3 whose frame is gone. One of 3 whose frame still stands is not: a room put into a space keeps
where a hand put it in the world, applied again once it is taken out (`kept`, left alone on purpose). While the editor
edits rooms or spaces:
- each lost room has an amber outline on its floor and a floating "lost" pin over it (`LostMarks`); a click on the
  pin selects the room and runs `mwhere`;
- the panel's header counts them over the whole map ("Lost hand places: N"); a click runs bare `mstale`, which lists
  them numbered with why, and, where the editor saw it go, the step after which each was lost;
- after each layout the command line says each newly lost one under the step that lost it ("Lost: ROOM: why, lost
  after: STEP"; the step is kept in `GeometryOps.lost_after` for the session). The FEAT.76 pack ledger takes this line
  when its runner is built.

An Edit pack closes with no lost place but the known ones: `tools/geo.gd lost` lists them and is refused (exit 1) while
one is lost that `data/lost_places_known.json` does not name. That list holds the 368 the shipped layers had when this
was built (352 Moria and other rooms whose base the map moved, 16 `room_not_in_frame`); it only shrinks, as they are
answered. On main `tests/hand_edits_hold_smoke.gd` fails on any lost place not on it (a hand entry is never dropped
silently) and prints how many on it are answered now, to be taken out.

### Heights of the world (FEAT.81)

The world's heights are the bake's (`docs/tasks/archive/height-field/SPEC.md` section 5), so a room of the world's frame is
raised in words: the editor writes the hand's height statements into `data/overlays/heights_hand.json` (`OpsHeights`),
which the next bake reads; the room panel's Elevation field stays read-only there and points to these. In a space a
room is raised by `mraise` as before; both commands refuse a room of a space (`not_in_frame`).

- `mheight above B [by U]`: the room is higher ground than room B, by at least U units (else the bake's 2.0);
  `mheight level B`: its floor is level with B's; `mheight at U`: its floor is at U, the world's units (kind `at`).
  One statement per room acted on, the next `HS.n`; the same kind for the room (and B) again replaces it. The room's
  storey is kept.
- `mstorey N`: the room is on storey N (MMapper's is wrong): its `position` on that storey as `msetz` writes it, drawn
  there now, and a statement `{kind: "storey", rooms: [X], storey: N}` for the bake to sort the land by; a second one
  for the room replaces the first. **The bake does not read kind `storey` yet** (it lists it held false, malformed):
  the bake's owner adds it (`bake/land/story.py` `story_hand()`, a storey reason beside SPEC section 4's).
- After ` -- ` the words are the statement's `reason`; else the line typed is (`set in the editor: ...`). Each also
  keeps `author` ("the user"), `made` (the date) and `evidence` (the line).
- `mheight off` takes out the above, level and at statements the room is the first of; bare `mheight` lists the
  statements naming the room, each with what the last bake made of it (held, not held and why) or "needs bake".
- "Needs bake": a statement whose id `data/world/heights.json` `statements` does not have (no bake has seen it). The
  Rooms section counts them ("Needs bake: N height statements (HS.40, ...)"). No in-game marker (FEAT.76: one waits
  until a real pack shows it is needed).
- Each is one step: the file is written at once (not on a save), and an undo writes back the statements as they were
  (the step's diff holds the file's statements before and after: `GeometryOps.write()`). A plan (`geo plan`)
  states them in memory only; `geo apply` writes the file, which its journal does not take back.

## From the shell: tools/geo.gd

`./run.sh --headless --no-header --script tools/geo.gd -- --map=PATH [--overlay=PATH ...] [--shipped] [--json]
COMMAND`. It loads the map and the overlay stack as the game does (`GeoTool.load_world()`), so it refuses what the
game refuses. `--overlay` is repeatable, the last one written; with none, the overlay the explorer last opened, else
`data/world_overlay.json`; `--shipped` writes `data/overlays/layout_hand.json`. The running explorer takes a write up
through its file watch.

| Command | What |
|---|---|
| `query room KEY`, `query space ID` | A room (ids, cells, frame chain, size, scale, height and why, stale, exits with jumps) or a space, as JSON |
| `query box X0 Y0 X1 Y1 [--frame=ID]`, `query area NAME` | Every room and space there, and the exits between them |
| `plan FILE\|-`, `apply FILE\|- [--area=NAME ...]` | `GeometryOps.plan()` / `apply()` of a script; apply writes atomically with a journal entry |
| `verify [--area=NAME ...]` | The map report (`tools/edit/map_measures.gd`) |
| `undo` | Takes the newest journal entry back where the file still is as it left it; a spent entry becomes `.undone` |
| `rekey [FILE ...] [--dry-run]` | Re-keys overlay files to stable keys; converts schema 2 to 3 (`MapOverlay.convert_v2()`) |
| `normalise SPACE [--dry-run]` | `sselect SPACE`, `sdraw group`, with a journal entry |
| `relax [X0 Y0 X1 Y1] --select=KEYS\|--space=ID\|--area=NAME [...]` | `mselect` and `mrelax` as a script; reports jumps before and after |
| `render --view=NAME:ROOM:CAMERA[:...] [--out=PATH]` | the capture console (`tools/capture_console.gd`) in a subprocess under `xvfb-run` only; refused without it |

Exit codes: 0 done, 1 refused or failed, 2 usage or load error. Scripts name rooms with their prefix. The journal is
`user://geo-journal/<unix time>-<n>.json` with the script, the entries before and after, the file written, its
whole text before and its md5 after. `tools/spaces.gd` and `tools/elevation.gd` print the geo command to use on
stderr, exit 2 and edit nothing; `tools/rekey_overlay.gd` calls geo's re-keying.

## Map-edit requests

`#createticket DESCRIPTION` (was `mrequest`; a bug or a request, triaged later) files a ticket without editing anything:
it needs a loaded map, not an open editor, and works in Discovery mode for rooms entered. It captures the room viewed,
else the current room
(`MapeditRequest.capture()`: keys, MMapper cell, authored frame and rectangle, drawn position, the map's sha256) and
hands it to FindsShare, which queues it for the project's Worker (FEAT.280; players in the data collection program
only, FEAT.281); nothing else is written locally. `tools/finds.py review|accept|reject` turns requests into MAPEDIT
task records once per request id and deletes each on the Worker once processed (FEAT.279). Intake and batching:
[mapedit-requests.md](../mapedit-requests.md).

## Batch hand placements and checks

- `tools/place_by_hand.py apply|check SPEC` writes a spec's room positions, sizes and spaces as hand lines with
  `evidence` into `data/overlays/layout_hand.json`, reading `was` as the editor writes it (`RoomPositions.base_cell()`,
  through `tools/place_by_hand_probe.gd`; a `was` an older spec states is ignored, FIX.501); a later apply of the same spec replaces its own
  lines, and one that leaves a room of the spec lost or in a clash puts the layer back (exit 1). `check` lists each
  room's rectangle, frame, stale, lost and clashing lines and exits whose rooms do not meet, exit 1 where any is found.
- `tools/rooms_where.gd --out=FILE [--rooms=...|--box=...|--spaces=...]` writes where rooms stand with the shipped
  layers; `tools/rooms_where_diff.py` compares two runs.
- `tools/geometry_check.py BEFORE AFTER` compares two census files of `tools/arrow_census.gd` room by room and fails
  on any change of frame, space, rect, scale or position, or on more arrows.

## Rules

1. MMapper's coordinates never change; every hand change is an overlay entry with a reason (`GeometryOps`,
   `OverlayEditor`).
2. Each geometry operation exists once, in `GeometryOps`, used by geo's scripts.
3. Why a thing is in a room and where it stands are kept apart: a move is `place`, never a new list (`OverlayEditor`).
4. A save writes only the edited layer, never the shipped regions and readings under it (`OverlayIO.save_file()`).
5. A newer file on disk is never written over by a save (`OverlayDocument.save_overlay_beside()`).
6. A geo script never takes a bare number for a room (`GeometryOps.run()` with `allow_bare_ids` false).
7. A hand position whose frame or `was` no longer holds is reported, not applied (`RoomPositions`, `OpsWhere`).
8. `render` and captures never draw on the user's screen (`GeoTool.render()`).
9. A map-edit request never edits the overlay (`MapeditRequest`).

## How to verify

| Test | What | Tier |
|---|---|---|
| `tests/geometry_ops_smoke.gd` | Every verb and refusal code, plan and apply, no scene | fast |
| `tests/mapedit_request_smoke.gd`, `tests/test_finds_pull.py`, `tests/test_mapedit_inbox.py` | Request capture; the Worker queue; ticket writing | fast; python_unittests |
| `tests/editor_move_layout_smoke.gd` | A move laid out again | fast |
| `tests/editor_smoke.gd` | Origins, `place`/`remove`/`hand`, undo, places, line-per-thing saves, fingerprints, recovery, file watch (parked) | map |
| `tests/client_verbs_smoke.gd` | No bare client word but `offline-step` and `offline-door`; former m-/s- words go to MUME | fast |
| `tests/geo_tool_smoke.gd` (`@render`: capture) | The tool in-process; with a map, query and verify | map |
| `tests/relax_smoke.gd`, `tests/overlay_keys_smoke.gd` | `mrelax`; stable keys and rekey | map |

Run them with `tests/run_all.sh NAME ...` or through the quick gate (`docs/current/testing-and-tools.md`).

## History

`git show docs-archive-d6:docs/editor.md`, `git show docs-archive-d6:docs/geometry-editor.md`,
`git show docs-archive-d6:docs/geometry-ops.md`, `git show docs-archive-d6:docs/geometry-review.md`,
`git show docs-archive-d6:docs/guide/authoring.md`.
