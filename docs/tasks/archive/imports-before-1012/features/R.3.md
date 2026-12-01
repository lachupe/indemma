---
id: "R.3"
kind: "feature"
status: "done"
priority: "P2"
area: "The architecture refactoring (under way)"
legacy_id: "R.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "190-279"
---

# R.3 Ground and height unification

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 190–279

- **R.3 Ground and height unification** (F H · U H · I H · C XL) *the user, 2026-10-03*. FIX.44-46 were one class of
  fault: two pieces that must meet work out their heights on their own (about ten drifting copies: floor vs drawn land,
  continuous vs triangulated ground, LAND_UNDER four times, swim per room vs water painted per pixel, ground built under
  contents-scaled frames), and floors are open sheets with the land cut away under them. `docs/ground-unification.md`
  holds the design and the user's decisions (one surface query reading the kept floor grid; the land follows the
  settled floors; soil skirts as the step lip generalised along the wandering edge, no bedrock slab, no shadows;
  instances stay in shared coordinates; light stays global). Packages: P0 audit first, then the kept grid, P1 the
  surface query and P1b the land following the floors in parallel; P2 the land frame and P3 the skirts after the
  audit's counts. Also R.3's: FIX.36's three options as the user chose them (see FIX.36), and Y.2b (the bands' and
  hedges' straight runs along cell edges; follows the wandering edge line the skirts use).
  Done: P0, the audit (docs/ground-audit-2026-10-03.md); the pre-step (2026-10-04): every shaped floor's mesh keeps
  the grid it was laid on (MapTerrain.relief_grid(), keep_grid(), grid_height()) and MapTerrain.ground_height() reads it
  once the mesh has its surface, so what stands on a floor cut by holes stands on its triangles (audit c: 0 of 19 cut
  floors in 15 rounds; the whole map had 27 of 1,143). Next: P1, the surface query on that grid.
  - P1 in part (2026-10-04, branch soil-p1): `GroundField.surface(x, z, y_hint)` (src/runtime/rooms/ground_field.gd) over
    MapTerrain.surface_room() (the kept grid), level floors and LandHeight, with the water kinds (land, bank, shallow,
    open, deck, under_deck) from a CPU copy of the floor shader's pool and river-course channel, read off the floor
    material's own uniforms (tests/ground_field_smoke.gd: constants and formula held to the shader, grid equality on 50
    floors, 5939, a course room, 5375's deck, the land). The eased rooms' builders (plinths' ground_beyond(), the
    ledges' lie, the abutments' bank edge, a space's inside side door) read TerrainFacts.drawn_height() (the mesh's own
    function and triangles) instead of relief_height(); the Solver's ground_at() stays (layout time). Figures: the body,
    the ghost and the crowd take their water from the ground under their feet (Walker.water_at()); the first-person eye
    swimming follows the body's lowering. The ground pile stands on the drawn ground; LAND_UNDER is defined once (the
    land shader's `base` set from it). Architecture rule `relief_height` (allowlisted: shading, the Solver, the audit).
  - P1 closed (2026-10-04, branch soil-p1b): the crowd's stand points and walks on GroundField.stand_y() (level floors,
    bridge decks at the deck, the land within half a storey, the instance sea's surface; RoomOccupants.ground set by the
    navigator); props on the drawn ground (MapTerrain.ground_height(), the same grid) and a boat's ashore() by the painted
    water's margin at its circles; the click pick (RoomMenu.ground_hit(), which the geometry editor's press takes through
    room_at_screen()) marched against the drawn ground, LayoutLand.ray_floor() left for the land and rooms not built;
    a path's walk stood by the field and swum or floated where its course crosses open water (Walker.path_waters());
    MapTerrain.ground_at()/on_ground() gone; the water copy is the shader's whole river branch (rapids' narrowing, a
    course's mouth and marsh stop, lake and wide-river shores, banks along land and straight sides, quay corners,
    funnels), held to the shader's lines by ground_field_smoke; architecture rule `place_read` (layout.floor_of()/
    land_at() outside src/map and src/ground; today's readers allowlisted with reasons). Bands (room_bands.gd,
    side_kind_bands.gd) keep their own reads: built on workers from ctx, they read the room's own drawn floor (the same
    triangles) and the room across by its function (up to 0.19 off its mesh), which GroundField (main thread, built
    views) cannot be asked for. Next for the water: hand the mask to the shader as data (one CPU field, the shader
    reading it) rather than keeping two copies of ~300 lines in step; the copy is now large enough that this is the
    simpler way to keep paint and query from drifting.
    - Open questions: should a figure in a river course's shallow edge (inside the channel by less than 1 unit) wade
      rather than swim, as now, or swim from the painted edge on? Unseen: the eye height swimming (now 0.55 of the body
      over the water treading, about 0.37 swimming along, was 0.32 flat).
  - P3 done (2026-10-05, branch soil-p3): soil skirts and the lower-ground rule. `SoilSkirt` (src/runtime/rooms/soil_skirt.gd)
    hangs a curtain of soil from every floor edge, as the shader draws it (its wandering line round span ends and
    corners, the road's fray), that stands more than 0.08 over the ground across, down to under the lower of the two;
    in the room's Ground, no shadow, the ground's tint to earth to rock by vertex colour; the LAND_DROP floor copy is
    gone (fewer triangles than before: 23,852 floor triangles a window of 40 rooms, now 18,907 + 863 of skirts). Walls'
    pieces, seams, hedges, the boundary's stones and the bands onto the land stand on the lower ground they straddle
    (MapRoomView.foot_ground(), reach_to_ground(), RoomBands.beyond_ground()). Audit b, default rounds: 123 open or short
    sides -> 7; `--settled=24`: 211 -> 11; a's "over the land across" 143 -> 23 (default), 124 -> 15 (settled); whole map: b 5,304 (2026-10-03) -> 1,295 (515 up a tree or raised by design; world/world corners 802 -> 1), stone walls over the land 2,287 -> 90.
    docs/ground-unification.md, open item 7, has the rest. Left: bands over a room across (both rooms build the one band;
    69 pieces in the settled rounds), the door leaves (room_doors.gd, another session's), FIX.36 (3) the portal ground
    seated on the land (done 2026-10-05, below), instance skirts (none measured).
    - Unseen (nothing rendered): the skirts' look and colours, the walls reaching down to the land, the road's fray.
  - FIX.36 (3) done (2026-10-05, branch soil-r3tail): a portal's footprint ground seated on the land. A footprint whose
    level stands more than a storey off the land drawn over its cells somewhere (the bake's SEAT_LIMIT rule, over the
    drawn land: the bake lays its texels level, the land falls away between them) lies on that land, its model on it
    (LocalSpaceRoot.seated_space(), seat_of()); every footprint's ground comes down to a lower room or footprint across
    a straight side (across_level()). ground_audit_smoke k: worst 8.90 -> 3.18 (2547805 -> 0.19), 3-10 10 -> 2; 34 level
    grounds within a storey stand 1-3.2 over the land hidden under them. docs/ground-unification.md, open item 10.
    - Unseen (nothing rendered): the seated slopes, the models on them, the eased steps down.
  Built 2026-10-03..05 (P0 audit, the kept grid, P1 surface query, the audit h fix, the ground digests on a fixed test map; branches soil-p1, soil-p1b, soil-r3tail, soil-fixture); history in docs/history/todo-done-2026-10.md.
  - P2 done (2026-10-05, branch soil-p2): the ground in its own land-scale frame. Every room view has a `Ground` child
    (MapRoomView.ground; ground_basis() turns a mild miniature's scale back, identity for any other room) holding
    everything that meets the ground: floor, faces, lips, ribs, corner masses, plinths, terraces, the ways up and down and
    their walk route (MapWindow.in_ground(), ground_placement()), path climbs, steep marks, abutments, a tree's ground.
    A side's faces stand in a Ground holder per side or piece (ground_side(), land_segment) that shows with the wall's
    shell (show_side()). LocalSpaceRoot.is_land_scaled() and its name list are gone; in_room() keeps a mild miniature's
    spot heights at the land's. And FIX.36 (1) (see FIX.36): RoomFacts.land_cell() for the ground's rules, so a group of
    mild miniatures takes the cliff look; a lone one is squeezed (MapElevation.squeezed()). ground_audit_smoke: e 37 -> 0,
    i 203 -> 0 (both now clean checks). docs/ground-unification.md, open item 6, has the rest.
    - Open questions: is "squeezed onto the parent's trail or land" read right as the lone room's ground running on into
      every room beside it as a slope (no face, however high the step; climbs and built rooms keep theirs), or should the
      lone room's floor itself be moved onto its parent's height (a layout change)? Unseen: the group cliffs, the lone
      rooms' slopes (up to 31.6 over half a cell each side at 8223 Mountain Peak), ways and ledges at the land's scale.
  - P1b done (2026-10-04, branch soil-land): the land follows the settled floors. The layout's land sampler is a
    `SettledLand` (src/shared/map/settled_land.gd); `LayoutLand.settled_heights()` stamps the floors settle_surface() moved
    off the baked land (rivers under bridges and their course's dip, banks lifted, town plates; not caves, tunnels,
    the water's bottom or a bridge's deck) into a copy of the baked heights, under the room and one texel round it;
    `height_at()` stays the baked land settle_surface() reads; WorldTerrain shows the stamped copy as the surface's
    heights and texture (`show_settled()`), so the shader, LandHeight, lands_between(), land_edge() and the probes read
    one image. At load in the client rather than in the bake (docs/ground-unification.md, open item 5, says why). And
    FIX.36 (2), the rock face on steep land. `tests/world_surface_smoke.gd` checks it; `ground_audit_smoke --settled`
    measures rounds round the stamped rooms. Unseen: the river dipped and the banks raised in the land, the town
    plates' edges, the rock faces (nothing was rendered). Left to P3: the LAND_UNDER slit (0.3-0.6) where the land now
    meets a town plate or a lifted bank, which a plinth or nothing covered before.

  **Decided 2026-10-05 (left to the Coordinator by the user):** the lone relief room squeezed onto its parent's land
  keeps its ground running on as a slope (no layout change). The new terrain shaders' GPU compile (shader_compile_smoke
  under xvfb, off screen) was left to the Coordinator too: allowed as one off-screen run, named as such.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; GroundHeight is the one API (FEAT.85/88)
