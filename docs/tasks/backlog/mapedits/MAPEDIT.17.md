---
id: "MAPEDIT.17"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "762-769"
closed: "2026-10-29"
---

# MAPEDIT.17 The Endless Stair's layout, a proposal to review

## Current triage

Endless Stair proposal requires the four user design answers; review together with Durins Chimney MAPEDIT.22.

Evidence: ["TODO.md:762", "docs/endless-stair-proposal.md"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 762–769

- **MAPEDIT.17 The Endless Stair's layout, a proposal to review** *the user, 2026-10-08 (cloud session)*: "Endless
  stairs in moria ... What is the place like? Is it a spiral stairway up? How does the top look like? What would be
  the best layout?", then "Post proposal somewhere where it may be found and fits, add todo to review."
  docs/endless-stair-proposal.md reads the 24 rooms from the foot (38236) to the peak (38005) and proposes: one
  shaft in Durin's Chimney's east wall (both doors face the chasm), a helical stair round an open well, a quarter
  turn counterclockwise and one storey a room on Pandora's column (its two leans inside the turn), the camera's wall
  cut away, a short polished chamber, a small tower grown out of the summit rock, the peak's three falls as death
  exits. Open: the review's four questions at the end of the doc. Owner: none yet (the user reviews first).

## Handoff

### 2026-10-15 the user's answers (session mume-cf)

The review's four questions answered: (1) a HALF turn a room, not the proposal's quarter turn; (2) the shaft in the Chimney's east wall, as the doors say; (3) the well below is dark only; (4) the Above the Clouds rooms are falls (death exits, not drawn), with an open view out from the peak, e.g. onto the Redhorn Pass (the user: "it should be falls and open view on the redhorn pass or so"). Unblocked: status open, to build per docs/endless-stair-proposal.md with these answers.

### 2026-10-15 chimney-stair (batch chimney-stair: MAPEDIT.17 with MAPEDIT.22)

State: needs-verification (the user's look). Branch `chimney-stair` (worktree .claude/worktrees/agent-a668b20e757e135f5).

- **Built (schematic):** `src/world/endless_stair.gd` (EndlessStair, a MapWindow child): with the body in a room of the
  stair (the foot 38236, 38235, the landing 38003 and the twenty flights 38922-38941) the room's HALF turn of one
  helix (12 stone steps round the inside of its walls, radius 3.4 to 7.3, rising one storey, counterclockwise going up,
  each room half a turn on from the one under it) and the next half turn over it, dimmer, into the dark. Beneath the
  Tower (38942) ends it: no helix there.
- **As answered:** the shaft in the Chimney's east wall as the doors say: Pandora's column already stands so (the foot's
  door west onto the east road 37958, the landing's south onto the ledge 94997; flights in the column (118,-206), a
  cell north at storeys 14-15), nothing moved; the Above the Clouds rooms stay deathtraps (falls, not drawn, marked);
  the view from the peak stays open (38005 and 38004 are in the world since 2026-10-09, the Redhorn side seen from
  there). Beneath the Tower is already polished stone by its materials reading.
- **Not built:** the open well (each flight room keeps its floor; the helix stands on it), the cut-away of the shaft's
  camera wall beyond the rooms' own fading, a cloud sea under the peak (it would close the open view the user asked
  for), the peak's own snow (its ground is the bake's land: grey under the snow cover; data/world is another worker's).
  Each way's small winding stair (Pandora's `ways: winding`) still stands at its corner beside the helix.
- **Checks:** tests/chimney_shaft_smoke.gd (the stair's column one storey a room from -5, its rooms from the foot,
  each half a turn on, drawn on 38930 with its half turn and the next, nothing at 38942).
- **Pictures:** /home/aza/mume/captures-2026-10-15/chimney/after/38930-play.png, 38930-low.png, 38236-play.png,
  38942-play.png, 38005-north.png, 38005-wide.png (before/ beside). visual-checks.md J5.
- **Undo:** delete src/world/endless_stair.gd (and .uid) and its line in MapWindow's Durin's Chimney hook.

### 2026-10-25 the user's request at 38933, and round 1 (branch `mapedit/endless-stair`)

The user, 2026-10-25, at 38933 The Endless Stair (Moria, below Zirakzigil; reached from 38236 The Foot of the Endless
Stair), with a screenshot in the main build: "In this screenshot the durins chimney is present like 5 times. I also
imagined it differently. I though the whole room will be like a fragment of the winding stair like a sector of it. With
walls or without - i do not know the story or the lore. but right now we have a room with flat floor and one or even two
winding stairs in the room."

Then, at 37217 Durin's Chimney: "I think mapedit 22 nails the looks on endless stairs and durins chimney for me", and "It
should be distant and the stair is around it". So MAPEDIT.22's look (the one granite column standing distant in the
abyss, its ruined stair round it) is approved as the reference; the coordinator's reading of MUME's words: the stair
round the column is the Chimney's own ruined Central Stair (37217, 37452/3, 37521, 37770/1, 37894/6, 37958), and the
Endless Stair is a separate stair in its own shaft flanking the Chimney (38003: "a small landing on an ancient, seldom
used stair flanking the Chimney of Durin"). Linked: MAPEDIT.22.

- **Why the Chimney appeared about five times.** ChimneyLevels gave every level its own point for the tower (a cell
  offset from one room of that level), so the column stood somewhere else on every storey: from the stair's rooms,
  which run up beside all nine levels, it jumped about and stood through other levels' rooms (38934's storey: inside a
  walled room with a ladder). It was also drawn from inside the stair's rooms, and its model's sections (each a whole
  tower piece, `moria_durins_chimney_tower`) are stacked 14 high, which reads as several towers.
- **Built.** The tower has ONE point on every level (`ChimneyLevels.AXIS_ROOM`/`AXIS_FROM`: cell (118, -209) of Moria's
  frame, three cells south of the Endless Stair's column; probed as the only point near the levels' old ones half a cell
  clear of every room on all nine levels); the pockets and holes follow it. Inside the Endless Stair's shaft the Chimney
  is not drawn. The model's stacked sections are kept (the approved look).
- **The stair.** `SpiralStair` (tools/found_gd/ways/spiral_stair.gd), a rule: a room whose name calls it a stair, whose words say it
  spirals or winds, with a way up and down and at most one along the ground, is its share of one spiral, half a turn a
  storey (the 2026-10-15 answer), counterclockwise going up, fixed by its storey so that each room begins where the one
  under it ends. `SpiralStairSteps` (src/runtime/rooms/spiral_stair_steps.gd) builds it in the room's view in place of the floor:
  16 dwarf-sized steps round a solid core (radius 2.2 to 6.6), the shaft's rough rock wall round them (seen from inside,
  culled from outside so the camera looks in), the turns below open and dark. No walls of its own, no way pieces (the
  `ways: winding` props and the old helix are gone: src/world/endless_stair.gd deleted). Its spots stand half way up its
  steps on the floor's height, its way down at its foot and its way up at its head (`SpiralStair.lay_places()` from
  `RoomLayout.resolve()`).
- **Scope of the rule in this round:** applied to rooms named "The Endless Stair" only (`SpiralStair.APPLIED_NAMES`;
  38235 and 38922-38941); the foot 38236 and the landing 38003 stay rooms. The rule as written also takes, on adra.xml:
  5614, 5619, 15332, 17888, 34442, 37186, 37432, 37443, 38011, 38024, 95722, 101423, 101434, 117450, 117451, 118657,
  118671, 119200, 119461, 119778, 121138 (some are tower chambers with a spiral staircase in them, not stairs: 17888,
  34442, 101434, 117450, 117451, 118657 want a narrower rule or a look before widening).
- **Not done / known.** The window draws one storey, so the neighbouring shares are not seen together; the stair's
  column leans a cell north at 38941 (Pandora's layout), so the spiral jumps a cell there; first person has the room's
  flat ceiling; the old chimney position words (the column splitting the arch's bridge, 37771) no longer hold, the
  column stands 2 cells south-east of the arch.
- **Checks.** tests/chimney_shaft_smoke.gd: one tower point on every level, each flight a share beginning where the one
  under ends, 38930 built as steps (no pieces, no walls, the body on the steps), the Chimney hidden from the stair.
- **Pictures** (off screen, xvfb, Forward+): /home/aza/mume/storage/tmp/endless-stair/before/ and after/:
  38933, 38932, 38934 each `-side`, `-side90`, `-above`, `-play`.
- **Undo.** Revert the branch's commits (tools/found_gd/ways/spiral_stair.gd, src/runtime/rooms/spiral_stair_steps.gd, the hooks in
  map_room_view.gd / room_layout.gd / chimney_shaft.gd, the axis in chimney_levels.gd; restore endless_stair.gd).

### 2026-10-25 round 2: the Chimney not alone in the dark (with MAPEDIT.22)

The user, after round 1: "we can use both things I think i liked - the mapedit 22 look of durins chimney - distant, vast.
The only issue is - its very much alone in the dark. While it might look like this, see some of the screenshots. I have
no idea how to mimic such scenes for us though. At least the stair might be less shiny in the dark?" (references: the
film's Moria shots: layered silhouettes of stairs, ledges and broken bridges at many levels fading into haze, a faint
warm glow from below, narrow stair runs on the cliffs). MAPEDIT.22's look stays the reference (approved by the user,
2026-10-25 at 37217).

- **Matte.** `MaterialLibrary.MATTE` (no specular). The tower's sections near the level wear matte copies of the model's
  own materials (`ChimneyShaft.matte_looks()`: roughness 1, no metal, no specular), the far ones a matte dimmed stone;
  the shaft's walls, the Endless Stair's steps, core and wall and the new cliffs are matte.
- **Cliffs and layers** (`ChimneyDepths`, src/runtime/world/chimney_depths.gd; a rule for the Chimney's levels, drawn by
  ChimneyShaft with the body on a level): the shaft's east and west faces 2.2 cells either side of the tower (inside
  the walls under the pocket, one-sided so a camera behind one sees through), wandering, from 80 under the level to 80
  over it, left out across the level's band (2.5 under, 28 over: a face standing up beside the level came between the
  camera and the body at 37217) and opened full height where the level's rooms meet a face (the cleft a bridge runs
  into). Layers at fixed heights of the frame: the crossings at the levels' floors (a broken bridge's stub reaching
  toward the tower on each face, its hanging end, a corbel), seeded layers about 9.5 apart between them with ledges on
  corbels, tunnel mouths (black quads) and here and there a narrow stair run up the face. The repeats are two
  MultiMeshes; 3/5/7 layers each way by the prop detail (laptop/balanced/full). Darker away from the level into black.
- **Depth.** One warm OmniLight far down the shaft (no shadow), rimming what faces down. The haze is the existing
  void fog of the Chimney's storeys (MapLighting `over_void`), not changed.
- **Not done.** No cool tint on the haze; the cliffs are plain wandering sheets (no carved masonry, no arches on the
  tunnel mouths); the layers do not follow each level's own words beyond "a crossing at its floor"; Compatibility not
  looked at.
- **Pictures** (off screen, eye level and a wide orbit): /home/aza/mume/storage/tmp/endless-stair/chimney/before/ and
  after/: 37217 and 37894, `-eyes0/90/180/270`, `-wide`; `diag/` is 37894 with the surround hidden.
- **Undo.** Delete src/runtime/world/chimney_depths.gd (and .uid) and its lines in ChimneyShaft.build(); MATTE is harmless.

### 2026-10-25 round 3: a quarter turn a room, after the user's sketch

The user: "About the endless stairs. In general the concept is almost perfect. i am LOVING the durins tower and the
looks from the up there. Its perfect! As for the tower itself, we shouldn't fully replicate every degree of the stairs
circle. Also, it shouldn't be that round. Lets say, each room represents like 5 degree of 360. And we cover only 90 degree
rooms. Just as many as we get. So each room is a sector with just slight curvature. There are some stairs, but the height
change is little. And we have like 4 rooms total like that. Possibly just rotated design. There should be no dead space
btw." Then a sketch (/home/aza/mume/storage/tmp/endless-stair/refs/user-sketch-quarter-stair.jpg): one square room, a
small newel in one corner, about five wedge steps fanning over a quarter circle from one wall round to the other, the
outer edge an arc nearly the cell's side; side view a long low run of 4-5 shallow steps, "1 m?".

- **Built.** `SpiralStair.share_of()`: a room is a QUARTER turn round a newel in one corner of its cell; four designs by
  rotation, each storey the next quarter (counterclockwise going up), so the newel's corner walks round the cell.
  `SpiralStairSteps`: 5 wedge steps from the newel (radius 0.7) to an arc of radius 16 from it (corner to corner), a rise
  of 1.2 over them, solid rock under; the corner past the arc is rock to 2.2 over the head; the cell's four sides rough
  rock seen from inside. No dead space: steps and rock fill the square; no round shaft, no core. The shape is in
  SpiralStair's constants (STEPS, RISE, NEWEL, REACH, WALK) for the next adjustment.
- **Known.** The rise (1.2) is far less than a storey (4.6): with one storey drawn at a time it does not show, but a room's
  head does not meet the next room's foot in height. First person still has the room's flat ceiling. Durin's Tower and
  its views are untouched.
- **Pictures:** /home/aza/mume/storage/tmp/endless-stair/after-r3/: 38933-play, 38934-side90, 38932-above, 38933-eyes.

### 2026-10-25 round 4: the ways up and down marked, dwarven

The user: "I just realized we probably need to somehow highlight Up and Down exits. Add some textures? Dwarven origin".

- **Built.** A carved dwarven threshold on the first step (the way down) and the last (the way up) of every stair room:
  a band inlaid in the step's stone (src/world/shaders/dwarf_threshold.gdshader, one shared material, procedural):
  two border lines, end bars, a row of outlined arrowheads of straight strokes pointing the way the step leads (down
  the stair on the first step, up it on the last), and a rune inside each: a lozenge on the way up, a bar on the way
  down, so the two read apart. Worn by noise, dull silver with the faintest pale glow (emission 0.14), no specular; the
  rest of the stair stays matte. `SpiralStairSteps.threshold_mesh()` lays the UVs so the arrows point the right way.
- **With the way markers (FIX.272 `way_material`).** No doubling: `way_material` is the material of a way's built
  piece (stairs, ladder), and a spiral-stair room builds no pieces (the steps are the way), so it never applies here.
  The floating ↑/↓ exit labels (RoomExits.build_exit_marker) stay: they are the game's one interface marker for a way
  on every room, and they now stand over the carved thresholds (the ways' places are on those steps). The carving is
  the look in the world; the labels stay the interface.
- **Pictures:** before /home/aza/mume/storage/tmp/endless-stair/before-r4/ (38933-play, 38933-eyes); after
  /home/aza/mume/storage/tmp/endless-stair/after-r4/ (38933-play, 38933-eyes, 38933-close). Forward+ only; the
  shader follows colour_space.gdshaderinc, Compatibility not looked at.

### 2026-10-25 round 5: the usual arrows, and textured stone

The user: "About endless towers. No the up down like this do not work. I mean add usual up down arrows. And with textures
i mean the stairs, the walls etc".

- **Removed:** round 4's carved threshold bands (dwarf_threshold.gdshader, `threshold_mesh()`, its check).
- **Arrows:** the game's usual way arrow ("↑"/"↓", `MapRoomView.way_arrow()`, now shared with build_vertical_exit()),
  over the middle of the first step (the way down) and of the last (the way up); the ways' places moved there from the
  cell's edge, where the arrow stood inside the wall.
- **Textures:** the stair in the palette's stone, as the game's other stone and rock (Palette.shade(), the detail
  shader RoomWaysBuilder's flights and the cave walls use): treads and newel dressed flagstones (DETAIL_PAVING, with
  the rock grain on the risers), the shaft's walls and the corner rock the living rock's grain (DETAIL_ROCK), rough. The
  treads' front edges are rounded (a falling strip, NOSE_DROP 0.12).
- **Pictures:** /home/aza/mume/storage/tmp/endless-stair/after-r5/ (38933-play, 38933-eyes, 38933-close,
  38932-above); before: after-r4/ (38933) and after-r3/38932-above.png.

### 2026-10-25 round 6: each step its own stone block

The user: "End endless stair look needs improvement. It seems the stair segment is one object and it pulls on one texture.
Each stair step should be it's own one stone block and get textured on its own."

- **Built.** `SpiralStairSteps.build_steps()`: each of the five steps its own block (own mesh `Step0`-`Step4`, own
  material): a wedge between joints (JOINT_TURN round the newel, JOINT_IN from the newel and the arc), BLOCK_DEEP of stone
  under its tread, its front worn round; its UVs laid on its own faces (the tread flat across the block in its own turn,
  the riser, back and ends along their length and up), the rock texture (assets/mountain/rock_albedo_height.png) at its own
  offset and quarter turn, its tint and its height and turn varied a little by its own seed (quarter, number). A bed of
  dark rock under the blocks, a little in from their edges, so the joints read dark. The newel four stacked drums
  (`Drum0`-`Drum3`), each its own stone the same way. Still rough and without specular. The walls and the corner rock
  keep the palette's rock.
- **Pictures:** /home/aza/mume/storage/tmp/endless-stair/after-r6/ (38933-play, 38933-eyes, 38933-close, 38932-above);
  before: after-r5/.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.153: the Endless Stair and the Chimney are re-derived
