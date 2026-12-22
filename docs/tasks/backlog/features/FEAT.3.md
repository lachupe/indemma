---
id: "FEAT.3"
kind: "feature"
status: "done"
priority: "P1"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "900-974"
closed: "2026-10-17"
---

# FEAT.3 Elven architecture for the elven towns

## Current triage

Elven kits partially shipped; waterfront/floors/door leaves/plain wall/culture routing and visual issues remain.

Evidence: ["TODO.md:900 (live snapshot 2026-10-12)"]

## Decisions (the user, 2026-10-17)

- No new Meshy generation this month (credits nearly used up): integrate the models that already exist, fix them in
  code where needed, and coordinate any fix that would need credits with the user first.
- Re-checked 2026-10-17: the generation list's elven entries are made: `assets/wallkits/elven/door-leaf.glb` (entry 10)
  and `assets/wallkits/elven_house/wall-plain.glb` (entry 11) are installed; the five waterfront pieces (quay edge, quay
  steps, bollard, jetty, pier head) and the three floor pictures exist only in `/home/db/mume/storage/` and are not in
  the game. What is open is wiring, not generation.
- Elven floors (the user, 2026-10-17: "Try it now, carefully"): ONE picture, the leaf paving, 512 px mipmapped
  (`assets/elven_floors/paving.jpg`), laid by the ground shader in place of the flags only where a paved room's
  culture is elven (`RoomMaterials.dress_elven_floor()`, the shader's `elven_floor`, a branch on a uniform); it can be
  turned off without a build: `elven_floors = false` under `[mume3d]` in `user://renderer.cfg`. Shaders compile on
  Forward+ and Compatibility (llvmpipe, off screen); not run on the user's iGPU, not looked at. The plaza and quay
  pictures are not used.
- Built 2026-10-17 on branch `kits-integrate-2026-10-17`: ceilings under the elven/dwarven/orcish kits in the walls'
  stone; the elven quay edge, bollards and jetty (quays, wharves, piers of elven places); the elven paving. Already
  wired before (found 2026-10-17): the elven door pair (`ELVEN_LEAF`), the house wall without a window as the elven
  house kit's plain wall. Still open: the quay steps and pier head (never fitted), the doorway's stretched top (8),
  the user's look.
- Optional, credits needed, asked first: the elven doorway remade 1.4 m deep (about 15-30 credits) if its stretched top
  cannot be fixed by fitting in code.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 900–974

- **FEAT.3 Elven architecture for the elven towns** (F H · U H · I H · C L) *the user, 2026-10-04*, after the Meshy
  frontage buildings (9d03b262 took them out again): "This looks broken. And also this little buildings all over the
  rooms, with no purpose, brings nothing. Remove them. We need elven walls, roofs, the actual cell-buildings and likely
  doors / archways etc", "and this quality is awful". The Grey Havens, Rivendell, Lorien and Valinor are drawn with
  the same room walls, building walls, doors and city walls as Men's towns. Wanted: elven variants of what the room
  renderer itself builds -- a room's boundary walls, the walls of the cell-buildings (rooms indoors drawn as houses),
  doors, archways and gates, town walls -- in the elven style of the user's approved pictures
  (/home/db/mume/storage/openai-elven, prompts in /home/db/mume/storage/meshy/elven-kit/PROMPTS.md: pale stone and
  weathered wood, pointed arches, slender columns, leaf carving, muted). The roofs are the elven roof branch (31d83867,
  MapRoof: slate, flared eaves, gable trim, spires). Whole buildings from Meshy are out: at game size they break into
  shards (docs/meshy.md). Likely clean low-poly modules made for the renderer (procedural in code, or modelled in
  Blender to CaveKit's semantic pieces), chosen by region as MapRoof chooses its covering.
  Open questions: procedural shapes in code, pieces modelled in Blender, or a bought low-poly fantasy kit restyled?
  Which place first (the Grey Havens has the most streets)?
  - Preview 2026-10-05 (scratch checkout .claude/worktrees/elven-walls, not committed, replaced by the wall kits of
    2026-10-06; its edits are kept as /home/db/mume/storage/previews-2026-10-05/elven-walls.patch, where the
    waterfront pieces' wiring and the paving plane are the only parts not on main (the patch is on the laptop only,
    never pushed: archive: handovers/handover-2026-10-08/desktop.md (git tag docs-archive-2026-10-21)); pictures in
    /home/db/mume/storage/meshy/havens-walls and havens-lamp): the Meshy elven wall and gate (jobs
    storage/meshy/elven-wall, elven-gate; re-finished smooth with 1024 px textures), stretched non-uniformly onto the
    dungeon kit's boxes (wall -2..2 x 0..4.15 x -1..0, gate -2.2..2.2 x 0..4.4 x -0.7..0.7;
    /home/db/mume/storage/meshy/fit_box.py) as an "elven" CaveKit family (assets/elvenkit, CaveRule.FAMILIES), the
    elven regions' "worked" masonry switched to it in MapRoomView; and the Meshy elven street lamp in place of
    NatureKit's "lamp_post" (storage/meshy/elven-street-lamp). Both read elven at game scale; the user liked them.
    Faults: every 4-unit panel has a pillar at both ends, so spires come in pairs at each joint (a panel without
    pillars plus a separate pillar is the fix; prompt elven-wall-panel in storage/meshy/elven-kit/PROMPTS-2.md); the
    gate unchecked; corners borrowed from the dungeon kit; the lamp swapped everywhere, not only in elven places.
  - Where they go (the user, 2026-10-05): "make sure to use this elven gates and elven walls where no roof is needed.
    I.e. sort of stone fences, stone walls with archway etc". The elven wall and gate are for sides under open sky:
    courtyard and garden walls, stone fences between open rooms, town walls, gates and archways between open places.
    A side under a roof (a cell-building's walls, rooms indoors) does not get them; the elven house wall is its own
    piece, still to be made. The rule follows the side's sky (the roofed/open readings and MapRoof's lids), not the
    room's region alone.
  Built 2026-10-06 (branch wall-kits, WallKitRule); preview and as-built history in docs/history/todo-done-2026-10.md
  - Also wanted (the user, 2026-10-05: "Can we get something for piers? quays? And possibly the floor? tiles?"): elven
    waterfront pieces for the Grey Havens, replacing parts of what code builds today (ObjectView.build_quay_edge(),
    build_wharf_edge(), the "pier" prop): a quay-edge section, a bollard, quay steps, a jetty section and a pier head;
    and elven floors as seamless top-down textures (paving, plaza, quay) that the ground shader's paving pattern
    (terrain_body.gdshaderinc, paving()/cobbles(); RoomMaterials.dress_floor()) samples in elven places instead of
    drawing its own. Prompts: storage/meshy/elven-kit/PROMPTS-2.md, "Waterfront and floors".
  - Made 2026-10-05 (about 265 credits; the user's ChatGPT pictures in /home/db/mume/storage/openai-elven/{walls,quay,
    floor}): twelve pieces as Meshy models, each finished smooth with a 1024 px texture as
    /home/db/mume/storage/meshy/<job>/smooth.glb: elven-wall-panel (no end pillars), elven-wall-pillar, elven-wall-corner,
    elven-doorway, elven-archway, elven-garden-wall, elven-house-wall (roofed sides), elven-quay-edge, elven-quay-steps,
    elven-bollard, elven-jetty, elven-pier-head; 500-2,300 triangles each; the pillar, garden wall and bollard on
    meshy-6-lite (15 credits), the rest on latest. Unseen in the game. The three floor textures are the pictures
    themselves (floor/), unused yet. Quays and piers are square rooms in the game: the quay edge, jetty and steps are
    4 m sections to tile along a room's water sides (as build_quay_edge() and build_wharf_edge() do today) over a deck
    or paving floor; the pier head ends a pier room; nothing is one room-sized model.
  - Preview 2, 2026-10-05 (the same scratch checkout): the pillar-less panel as street wall with the pillar at corners,
    the doorway as gates, the house wall for INDOORS rooms (family "elven_house"), the quay edge and bollards in
    build_quay_edge() and jetty sections along the pier deck, and the leaf paving texture sampled in
    terrain_body.gdshaderinc's paving() for the elven places. Seen off-screen: the paving read elven but too large and
    too bright; the panel looked flat and dark under the region's stone tint (keep the pieces' own colour); Short Pier
    1731 and Windblown Jetty 1732 showed no quay or jetty pieces (find the rooms that build them). In the user's own
    run the game then hung the GPU (a 55 s frame, Vulkan device lost, Intel iGPU) and crashed; the paving-texture
    shader change, the only shader edit, was taken out of the preview first. A floor texture in the ground shader
    needs a careful step on the iGPU (filtering, one shared texture, P.5's measures), not a sampler added to every
    room's material.
  - The user, walking it: "Elven archway is archway only from one side" (Main Road 1631). A piece made from one front
    picture has a guessed, flat back, and a gate is shared by two rooms; the preview's gate now keeps its carved front
    half mirrored to the back (/home/db/mume/storage/meshy/mirror_front.py), which any two-sided piece (doorway,
    archway, garden wall) wants. Also seen: the game's own door frame and leaf (RoomDoors, sized for the dungeon
    kit's gate) stand dark in the elven doorway's opening; with the kit's own arch only a leaf fitted to its opening
    belongs there.
    Left: (1) the waterfront pieces and (2) the floors, as above, untouched; (3) door leaves to generate
    (docs/meshy-generation-list.md 10: a pair that swings; RoomDoors then hangs two) and (4) a house wall without a
    window (11); (5) the culture is per area or region: Elostirion in the Tower Hills, Lorien's Men-free flets and any
    elven house in mixed country are elven only where their own readings say so, a hand `culture` on a room being the
    way to say it; silvan places take no kit; (6) in a kit's room a door that is a piece of the wall, a cloth or a
    bookcase, the flights of the ways (RoomWaysBuilder), the ceilings and the outside models of instances are still
    the dungeon kit's stone; (7) a face looking into a room with no kit is dungeon stone (a Man's house in the Havens);
    (8) the rebuilt doorway's top face is stretched (fit_box stretched its depth seven times; it wants the piece
    generated 1.4 m deep); (9) the user has not walked it: captures in
    /home/db/mume/storage/captures/wall-kits-2026-10-06.

## Closed 2026-10-17

The user, after looking at the landed kits (065670176): "All the elven and dwarven things look great"; closed as done, the user will recheck later. Dwarven props still wanted are in FEAT.61.
