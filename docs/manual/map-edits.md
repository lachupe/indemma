---
status: current
checked: 2026-10-30
---
# Map edits: commands and examples

Policy and the batch routine: [agent-workflow.md](../agent-workflow.md#small-map-edits-in-batches). Background:
[editor and map edits](../current/editor-and-map-edits.md). The hand layer is `data/overlays/layout_hand.json` (that
page still says `spaces.json`; the scripts' `LAYER` is `layout_hand.json`).

## Raising a hillside in an instance

Use `instance_grade` in the room's hand fields for the rise of the surrounding ground, in metres up to
one storey either way. The instance solver adds the local `elevation` to that ground before fitting ways.
An omitted offset is zero. An explicit `elevation: null` keeps the room at its original level.
The outdoor world ignores this field. So does a building entered as its own frame inside a town: the whole frame, every
storey of it, stands on the floor of the street at its front. State its rooms' `elevation` over that street, not over the
town's gates. A miniature drawn in the town reads both fields over the town, as its streets do. Give the same rise to a street and its doorways to preserve the step.
Check all horizontal ways using the combined heights and check vertical neighbours for clearance after baking.

Bree's road and plot offsets are in `tools/place_by_hand/bree_hill_1129.json`. Its broader rise is in
`tools/place_by_hand/bree_hill_grade.json`. Apply both to reproduce the hillside.

Where the floors themselves have to slope, state the ground once on the space instead: `hillside` in the space's line of a spec
([rule 5.16](../contracts/bake-rules.md)). `lines` are the ground's heights, each at one x and from south to north
(`[y, height]`, metres over the floor of `storey`, a cell's middle at its number); `area` is where the slope is the town's land, and
past it the ground falls away; `rooms` stand on it, `ramps` hold a floor of their own over it (one profile, or two or more lines where the floor also turns across), and the ground runs on under the rooms in `over`.
Keep a lane to 17 percent, one metre in six. `tools/place_by_hand/rivendell_hillside.json` is the first one.

## Stone stairs between street levels

For a city street that leads directly to the next storey in the same instance, put
`"fields": {"ways": {"north": "stairs"}}` on the lower room, using the direction of the existing exit.
The rooms must touch along that side. The steps follow the shared part of the edge, so a narrow
upper street can meet one half of a wider lower room. Leave the foot clear of props and vertical exits.
Check both approaches and confirm the way receipt reports the stair. A rise of 2.5 metres or less
does not draw a stone flight.

## place_by_hand.py

**For**: write the user's hand placements (room positions, sizes, spaces) from a JSON spec into the shipped hand layer,
each line tagged with the spec's name and an `evidence`. Specs live in `tools/place_by_hand/` (copy a close one:
`farm_house.json` has fields, `grey_havens.json` is a whole one).

```
tools/place_by_hand.py check --drift tools/place_by_hand/farm_house.json   # read-only: spec against layer
tools/place_by_hand.py move 8469 --to=456,-53 --evidence="MAPEDIT.1119 ..." --dry-run   # the ties, each with an id
tools/place_by_hand.py move 8469 --to=456,-53 --evidence="..." --carry=portal:under-the-waterfall \
    --keep=reading:8469.waterfall,reading:8467.waterfall                                # every tie decided, or refused
tools/place_by_hand.py apply tools/place_by_hand/farm_house.json --dry-run # prints the layer it would write
tools/place_by_hand.py apply tools/place_by_hand/farm_house.json           # WRITES layout_hand.json
tools/place_by_hand.py check tools/place_by_hand/farm_house.json           # rooms, stale lines, exits that do not meet
```

**See**: `farm_house.json: no drift` and `drift: 0 entries` (exit 0). `apply --dry-run` prints the JSON of the lines
and lists "refused" / "(dropped)" entries. `check` exits 1 where an exit's rooms do not meet or a line is stale.
`tests/test_specs_apply.py` applies every spec with `--force` over a scratch copy of the layer (Godot probes stubbed), so a
stale spec (a line without `room`, a footprint without a front way) fails the gate, not a package; it does not see the map.

**Spec skeleton** (the header of `tools/place_by_hand.py` has every field): `name`, `who`, `rooms` (`room` as
`map:<adra id>`, `frame`, `at` [x, y, storey] = the middle of the rectangle, `size` [w, d], `evidence`; no `was`: the
tool reads each room's base from the layout and ignores a `was` or `queries` older specs state, FIX.501), `spaces` (id -> `rooms`, `display`, `front`, `evidence`).
A space line edits only the keys it names (FIX.681): `remove`/`add` change the room list, `evidence` is appended to the
space's held evidence, every other key stays. A line that must replace the whole record says `"replace": true`; an apply
that would drop a space's display or front or shorten its evidence without it exits 1 naming the space.

**Traps**
- Needs a ready worktree (`tools/worktree_setup.sh`), else "geo failed (2)" or a missing native library.
- Re-apply is safe: it replaces its own lines and keeps newer hand work (the "refused" list); `--force` takes those too,
  but only older work: a line of another spec or a hand note dated the spec's `who` day or later stays, listed
  "(newer: DATE)" (FIX.560). To take such a line, the spec's `who` must carry the newer request's date.
- A `position` is dropped as stale when its frame no longer matches: apply again after anything moves the frame.
- An apply that leaves any room of the map newly lost or newly on another puts the layer back and exits 1 ("One room, one
  place", below). A room standing over another (a pier over its water) needs a storey, a bridge's `over`, half cells side
  by side or, inside a space only, an `elevation` a band apart.
- Put "Undo: drop this line" in every `evidence`; it is how a line is taken back (below).
- `PLACE_BY_HAND_LAYER=PATH` points the tool at a copy to try on. Never write `data/world_overlay.json`: the bake
  does not read it, so a move put there never reaches the world.

## One room, one place

**For**: whoever places a room learns at once that it stands on another, or that a hand's place is lost (FIX.2523).

```
tools/hand_conflicts.py check [--layer=FILE]      # the whole map, half a minute, no Godot: exit 1 names every conflict
tools/hand_conflicts.py changed --base=REV        # only what the branch makes, asked where a file that places rooms changed
tools/hand_conflicts.py hits                      # what slipped past the tools, and how many
```

**See**: both rooms, their cells, and the spec or line that placed each. Exit 0 none, 1 conflicts, 3 the check itself crashed (no clash is claimed), 2 not answered: a layer
states a sky, an environment, a building or a region that found.json does not know yet (`tools/found.gd run` first).

**Who asks**
- `place_by_hand.py apply` and `move`, before they finish: the whole map, so a base the change moved under another spec's room counts too.
- `house_waves.py` and `house_spaces.py` before they write lines of their own (`place_by_hand.write_asked()`, the one way for a tool).
- `geo.gd apply`, `normalise`, `relax` and `undo`: what the script ends in; a step between may stand on another room. `plan` says it.
- `hand_merge.py` on the joined layer, naming which side changed each line; `land_package.sh` once more when all branches are in (`places.log`).
- `text_check.py` and the landing gate (`tests/test_hand_layers.py`) on a branch that changed an overlay layer (the text check: the map too), a line written
  straight into the JSON among them: the answer is to use the tool.
- The same two and the package's preflight check of places, on a changed spec that is not applied: it is applied to a
  scratch copy of the layer and that is asked. A spec that moves a base and the one that places the rooms on it again
  go in one spec.

**Never** write a room's place into `layout_hand.json` by hand or from a new tool past these.

**The net.** `tests/test_hand_layers.py` and `tests/hand_edits_hold_smoke.gd` ask once more, late. Each hit goes into one
list (`<storage>/placing-hits/hits.json`: the day, the branch, the commit, the rooms, the spec and the commit that wrote each line),
counted only on `main` or a package's `land/` branch, once for the same kind and rooms; the package's steps output names them.
The count should stay 0: each hit gets a ticket that names the way in and closes it, never a repair of the rooms alone.

**Ground that went with a building.** A building holds its flat ground. Where a change takes one away or moves it, the same tools name
what a hand stood in that room and those beside it: a warning, since only a bake shows the land. Look at them after the bake.

## mapedit_batch.py

**For**: several specs at once, every proof, one `review.html` (policy: workflow, "Small map edits in batches").

```
tools/mapedit_batch.py run tools/place_by_hand/farm_house.json --trial --no-captures --out=../storage/mapedit-batch/try
tools/mapedit_batch.py remote feat/my-edits tools/place_by_hand/farm_house.json    # from the edit machine
```

**See**: the steps in order (drift check, base proofs, apply, check, proofs `--against` the base, captures,
`review.html`) and the first failing step. Exit 1 a step failed, 75 no Godot slot. `--trial` puts the layer back;
without it the layer stays applied for the user's look and the commit. Also `--allow-drift`, `--captures=N`,
`--views=play,wide`.

**Traps**: refuses a checkout with modified tracked files or a merge; `remote` needs the branch pushed and containing
`origin/main`, and its specs need not be committed. `found.json` is never written: the report says whether a refresh
is needed ([found-and-bake.md](found-and-bake.md)).

## side_kinds.py --add-line (a line of closed sides)

**For**: the user's kind for a line of neighbouring closed sides ("this river side is reeds", "a stone wall along these
fields"), written into `data/overlays/sides_hand.json`; the strongest evidence of `tools/side_kinds.py` (above a room's
own words), and the line's sides are kept as one run (FEAT.91 package 17).

```
python3 tools/side_kinds.py --add-line=lush-fields-reeds --kind=reeds --from="118806 north" --to="118805 north" \
  --evidence='the user, 2026-10-25: "reeds along the stream by the Lush Fields"'
python3 tools/side_kinds.py --add-line=mill-wall --kind=wall --sides="117326 north, 117326 west" --evidence='...'
```

**See**: the line's sides (`--from/--to` walks the border between the two sides), then a bake (the table is its stage;
`python3 tools/side_kinds.py --world=DIR --area=ID` shows the picks on a bake folder); the report's `hand sides that are no closed outdoor side` lists sides that have a way or
are not outdoor. Undo: delete the line from the layer. Kinds: `tools/side_kinds.py` KINDS.

## finds.py

**For**: turn players' `#createticket` requests, waiting on the project's Worker, into MAPEDIT task records ([intake](../mapedit-requests.md)).

```
python3 tools/finds.py pull                      # store finds; delete requests already filed; count what waits
python3 tools/finds.py review                    # read-only: the requests waiting, with reporter and contact
python3 tools/finds.py accept ID,ID              # preview only
python3 tools/finds.py accept ID,ID --write      # file the tickets, then delete them on the Worker
python3 tools/finds.py reject ID,ID --reason=... # delete them on the Worker, with why
```

**Traps**: run from a checkout with main's tickets (a request already filed there is deleted, not filed twice); the
admin token is the user's file `~/.config/indemma/finds-admin-token`; commit the new tickets on a branch.

## Map-edit script commands

The game's typed geometry editor was retired (FEAT.364): these verbs are lines of a script for `tools/geo.gd plan|apply`
(`GeometryOps.HELP` lists them all, [editor and map edits](../current/editor-and-map-edits.md#the-commands)). The ones
used most:

| Command | Example | Does |
|---|---|---|
| `mselect ID...`, `madd`, `mdrop`, `mclear` | `mselect mume:1917 mume:117184` | choose rooms |
| `mincx\|mincy\|mdecx\|mdecy [N]` | `mincx 0.25` | step the rooms N cells |
| `mset X Y [Z]`, `msetx\|msety\|msetz V` | `mset 205 -51 1` | put the first room there, the rest beside it |
| `msize W H\|off` | `msize 0.5 1` | draw the rooms W wide, H deep |
| `mraise U\|off\|auto`, `mscale S\|auto` | `mraise 0.8` | raise a room; scale its contents |
| `mpack A B [C ...]`, `msquash A B` | `mpack 1773 17877` | several rooms in one cell (mpack preferred) |
| `mrelax X0 Y0 X1 Y1 [options]` | `mrelax 15 -95 52 -68 scale auto` | the solver lays the rooms out in a box |
| `mreset`, `mkeep`, `mwhere`, `mstale` | `mwhere` | back to the rules; pin to MMapper; why a room stands there; lost hand places |
| `snew\|ssquash\|sinto NAME`, `sadd`, `sremove`, `smerge` | `snew stand` | local spaces and their members |
| `sdraw MODE`, `sname`, `salias`, `sreject`, `srestore` | `sdraw instance` | how a space is drawn, named, turned down |
| `sfront`, `sportal`, `sset X Y`, `ssize W H`, `sface DEG` | `sfront 1773 east` | the space's ways in (Portals) |
| `mlift`, `mput [X Y [Z]] [in SPACE]` | `mput 10 4 0 in world` | move rooms with their arrangement to another frame |
| `mclashes`, `msqueeze [N]` | `mclashes` | rooms left on one another; resolve |
| `mstorey N`, `mheight above B [by U]` | `mheight above 1773 by 1` | height statements, drawn after the next bake |

**Traps**: a refusal reads "Refused: why [ids]" and stops a script; a geo script names rooms with a prefix (`mume:`,
`map:`, `mm:`), never a bare number; `geo plan` first for anything over a few rooms. In the game, `#createticket TEXT`
files a ticket for the room viewed and `#goto ID` moves the view.

## Undo and provenance

- Every written line is an overlay entry with `evidence` (who, when, why, "Undo: ..."); a spec's lines end with the
  spec's tag. Undo a spec: take its lines out of the layer by hand, or drop them from the spec and `apply` again (a
  dropped field is listed "(dropped)", never silently kept).
- In the editor: `undo` / Ctrl+Z, one step per command (a script line is one); height statements are written at once,
  the rest at `msave`.
- From the shell, `geo.gd undo` takes the newest journal entry back where the file still is as it left it (journal in
  `user://geo-journal/`):
  `./run.sh --headless --no-header --script tools/geo.gd -- --map=$(tools/store_paths.py map) undo`.
  Also `query room KEY`, `query box X0 Y0 X1 Y1`, `plan FILE`, `apply FILE`, `verify`, `clashes`, `lost`.
  Exit 0 done, 1 refused, 2 usage or load error.

## Captures for a look

Off screen only, and only when asked (AGENTS.md). The batch tool makes before and after captures itself. By hand:
`tools/geo.gd ... render --view=NAME [--out=PATH]` (needs `Xvfb`, refuses without it, prints the PNG path). Keep
pictures in `../storage/`, never the repo.

## The layout editor (FEAT.562)

A browser page over the game's own resolved layout: rooms as squares with exit lines, one layer per storey (the one
above very faint, the one below faint), select and move rooms snapped to 1, 1/2 or 1/4 cell, squeeze rooms (1/4 to 1),
drafts, MAPEDIT rooms highlighted, and an export the bake reads. A developer tool; nothing of it ships.

```
./run.sh --headless --script tools/space_dump.gd -- --map=$(python3 tools/store_paths.py map) --all --out=<storage>/layout-editor/layout-all.json
python3 tools/layout_editor/server.py --layout=<storage>/layout-editor/layout-all.json [--port=8765]
```

Open http://localhost:8765 on the test machine, or from the edit machine through `ssh -L 8765:127.0.0.1:8765 <test
machine>` (the server listens on 127.0.0.1 only). In the page: Open takes a space id, an instance's name, an area
name or a box `x1,y1,x2,y2`; PageUp/PageDown change the storey; T switches the top and 3D views; click, Shift-click,
box and R (the connected run) select; drag or arrows move; 1, 2, 4 set the snap; [ and ] squeeze; Ctrl+PageUp/Down move
a selection a storey; Ctrl+Z undoes. Drafts are kept in `<storage>/layout-drafts`.

**Handing a draft over.** Save draft takes the MAPEDIT tickets the draft answers (`MAPEDIT.1148, 1150`) and a tick "I
edited it: hand the draft over" (it needs a move and a ticket). The session that takes over lists them with
`python3 tools/layout_editor/server.py --handed-over`, exports and checks the draft as below, sets the tickets' stage and
hands the branch to the coordinator.

**Export for bake** writes `tools/place_by_hand/layout_editor_<draft>.json` (the hand format: `position` on the world
grid, `local` in a space, `size.cells`; the draft's note and the user's words in each line's evidence) and an
`.overlay.json` beside it. Check it with the game's own layout before handing it over:

```
./run.sh --headless --script tools/space_dump.gd -- --map=$M --all --overlay=tools/place_by_hand/layout_editor_<draft>.overlay.json --out=AFTER.json
python3 tools/layout_editor/export.py check-after <storage>/layout-drafts/<draft>.json AFTER.json --map=$M --before=<storage>/layout-editor/layout-all.json
```

It exits 1 when a moved room is not where the draft put it, and lists overlaps and exits that stopped touching. The
hand file then lands like any place_by_hand spec (the package applies it into data/overlays/layout_hand.json).
