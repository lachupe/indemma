# City houses from blocks to Bree

Implementation brief for [FEAT.633, the city house kit](../tasks/backlog/features/FEAT.633.md) · 2026-12-15 · Planning complete, implementation unstarted at writing.

**First assignment for the next builder** — Complete stages 0 and 1, then prove a single adjustable wall in stage 2. Use generated solids with flat colours. Keep production art, the live map and the existing model library unchanged during these steps. Show the first street of test houses at stage 4. Record results after each stage so another session can resume at the first unmet check.

[Construction inventory and dimensions](city-house-kit.md) · [Bree routes and local evidence](bree-art.md) · [Pony floor plan and room contents](prancing-pony-art.md) · [Decision on order](../adr/0386-prove-city-houses-in-blocks-before-the-bree-art-and-regional-rollout.md)

### Milestones and entry conditions

| Stages | Deliverable | Ready when |
|---|---|---|
| 0–3 | [Construction lab](#delivery-sequence) | Baseline recorded, joints and roofs proven on isolated geometry |
| 4–5 | Test street | Four houses stand together, the user has seen the block shapes and the [scale matrix](#scale-test-matrix) passes |
| 6 | Bree block pilot | Layout and visibility fixes proven, three real frontages inspected. Entry condition (the user, 2026-12-16): scaling, combining multiroom places and squeezed rooms are solved first, see below |
| 7–8 | Place study and asset trials | Local evidence reviewed, each replacement batch passes in the original fixtures |
| 9–10 | Finished pilot and town | Approved pilot, complete inventory and repeatable route checks |
| 11–12 | Regional and future extensions | Separate scoped trials retain earlier checks |

**Stage 6 entry condition, the user, 2026-12-16:** "If the whole thing is not yet solved / changed. I wrote enough additional requirements for the house kit. We have to solve them before we get to actual application: * scaling * combining (multiroom places, like khuzur, also scaling) * miniatures or rather squeezed in rooms - roof height, walls height, double walls issues. palisades etc. We had a bunch of issues and errors with this city or wall kit. We need to make this solid." The three requirements are scaling, combining multiroom places and squeezed rooms. Combining and squeezed rooms get their own slices after an inventory of the known bug tickets.

## Scope and authority

The user wants high-quality set pieces and reusable parts. A single design should work as an instance entrance, a miniature shell or a placeholder. The Pony adds the harder fourth case, a walkable five-room building. Preserve real exits, heights, signs, visibility, navigation, discovery and distinct neighbouring properties. The existing Pony mesh supplies a look. It cannot dictate the new floor plan.

The accepted sequence is block trials, Bree block pilot, place study, first production batches, Bree, surrounding houses. The algorithms, test lots, tolerances and batches here are engineering proposals. Record changes to these proposals with the evidence that prompted them. Resolve a conflict with an accepted decision before changing behaviour. No new navigable storey, generic door, culture assignment or historical date is implied.

### Read before editing

1. Start in the assigned client checkout. Read AGENTS.md, check Git and the board, then run `tools/status.py brief FEAT.633`. Check the live records for [FIX.1174, hidden miniature walls](../tasks/backlog/fixes/FIX.1174.md), [FIX.1172, full-size inn](../tasks/backlog/fixes/FIX.1172.md) and [MAPEDIT.1450, front row](../tasks/backlog/mapedits/MAPEDIT.1450.md). Coordinate those owners. The isolated test lots can start independently.
2. Read [the issue procedure](../agents/issue-tracker.md), [the fact registry](../contracts/facts.json), ADRs 0215, 0234, 0334, 0374, 0382, 0384 and 0386. Check live owners with `tools/facts.py who` before introducing a writer. This brief describes the December 15 checkout. Confirm against current code.
3. Pick one bounded deliverable. Use the existing ticket for its scope. Split independently landable later work into linked records at pickup with their own acceptance, evidence route and dependencies. Keep FEAT.633 open through its Bree checks. Separate later regional and cultural adoption from completion of Bree.
4. Save the input revision, layout and asset versions, renderer, graphics settings, camera, time and weather. Keep disposable captures and traces in storage. Keep the durable study in the knowledge repository per the place procedure. Only approved inputs the game or tools need belong in the client.

## One building plan, four uses

Use the same measurements, joint positions and assembly decisions for blocks and detailed meshes. Test fixtures feed synthetic rectangles and openings through the same planner as real data. The block renderer can be a debug option or test scene. The shipping path consumes only the approved representation. Avoid separate hand-authored block layouts that cannot receive art.

| Role | Geometry and interaction | Visibility and scale |
|---|---|---|
| Instance entrance | Fit the exterior at the baked front. Match the active doorway to the way. Travel loads the destination instance. Preserve other entrances. | Use the existing icon classification and placement. If eligible, transform the whole exterior about the contact at its door. |
| Miniature | Preserve the nested frame, real fit and mapped player scale. A shell covers the miniature rooms. | Outside, hide all interior renderers. Inside, hide shell and attached detail together. Use the frame scale once. |
| Placeholder | Decorative lot has no real doorway, click target or generated exit. A stand-in for an existing building keeps that building's interaction contract. | Inherit the actual placement class. Keep the lot clear of paths. A temporary stand-in must match the final footprint and facing. |
| Playable house | The floor plan itself is the building. A shared wall has one structural owner, with suitable finishes on either face. | Cut away the roof and obstructing upper work together. Keep floors, actual openings and adjoining buildings in registration. |

### Ownership map

| Existing authority | Reuse and check |
|---|---|
| [Grid](../../src/shared/core/grid.gd), layout rectangles and [building grouping](../../bake/layout_py/map_buildings.py) | Use final placed rooms in one coordinate frame. Verify the active bake path for `building.one_roof`. Keep actual storeys and heights. |
| [KitFace](../../bake/edges/kit_face.py), [side stretches](../../bake/side_pieces/side_stretches.py) and [SidePieces](../../src/runtime/rooms/side_pieces.gd) | Use existing ownership of each wall and stretch, course holds, gaps, wall top, storey and tile visibility. Do not select a second owner by looking at the camera or room order. |
| [Folk sizes](../../data/folk_sizes.json), [door openings](../../bake/edges/way_opening.py), [measured leaves](../../data/doorway_openings.json) | Reuse the actual opening, leaf shape, direction, state key and clearance. New surrounds must pass the measurement pipeline. Decorative shutters do not change discovery. |
| [Front placement](../../bake/planes/building_fronts.py), [near fit](../../bake/planes/building_size.py), [BuildingFront](../../src/runtime/world/building_front.gd) | Plot, facade line, ground seat, door limits and frame transform stay authoritative. Avoid an independent recenter or automatic lift. |
| [RoomWindows](../../src/runtime/rooms/room_windows.gd), [MapRoomView](../../src/runtime/rooms/map_room_view.gd) | TownFacades, a separate facade layer, was deleted on 2026-12-16 (FIX.793, ADR 0402): a facade is a finish of the owning wall. RoomWindows places a window only on a side's drawn bake wall that covers it (RoomBuild.side(): stretches, foot, top; never a model's inside wall; FIX.1203); for each migrated family, replace that placement decision with the owning face's window slots. Reuse lighting and glass behaviour at planned openings. |
| [MapRoof](../../src/runtime/rooms/map_roof.gd), [LocalSpaceRoot](../../src/runtime/world/local_space_root.gd) | Keep the building-level lid, current-room visibility and shell state. MapRoof is the one owner of chimney placement. |
| [Room look](../../bake/room_rules/room_facts/look.py), [wall kits](../../data/props/wall_kits.json), [model pool](../../bake/room_rules/model_pool.py) | Read culture, condition, chosen models and stable variation. Extend the existing lookup where required. Preserve explicit hand choices. |
| [Prop seats](../../src/runtime/rooms/prop_slots.gd), [static prop plan](../../bake/room_tiles/room_emit.gd) | Offer available wall stretches and exclusions to the current prop system. Keep gameplay objects, lights and street clutter from being placed twice. |

Keep [SideDraw](../../src/runtime/world/side_draw.gd) in the visibility and refresh tests. Hiding a room node alone cannot prove that its separately batched walls vanished. Respect the current room and model loading order in ADRs 0317 and 0329. Include shell and coarse model dependencies in the existing prefetch path. Refreshing one model must preserve unrelated in-progress wall work. Do not block the first usable frame on optional trim.

### Suggested data contract

Keep the input independent of mesh filenames. These are logical fields for the implementer to map onto existing records. Reuse an existing field wherever possible. If a placement decision is new, give it one registered owner and contract test in the same change. Prefer the bake for stable spatial decisions. Keep changes from door state, cutaway, distance and lighting at runtime.

| Record | Minimum information |
|---|---|
| Building | Stable building and frame keys, role, occupied rectangles per storey, finished floors, real entrances, front direction, culture, condition, authored overrides, near bounds, visibility group |
| Wall run | Stable owner, two ordered endpoints, outward normal, room on each side, floor and top heights, exposed or partitioned intervals, permitted projections, corner classifications |
| Aperture | Source way or decorative window, exact interval, sill, head, shape, clear depth, hinge, swing or sliding envelope, discovery and state reference |
| Part definition | Joining length and depth, local origin and axes, end joints, compatible neighbours, allowed orientations and handedness, material slots, projection bounds, permitted length adjustment, detail variants |
| Placement | Stable part key, local transform, supporting run or roof plane, visibility group, attachment sockets, variant seed and provenance |
| Roof | Occupied boundary including holes, ridge axes, pitch and height, eave lines and clearance, intersections, gable ends, compatible roof material and penetrations |
| Decoration | Parent part, socket or surface mask, clearance volume, allowed condition, density and detail class, effect or prop reference |
| Diagnostics | Source room and side, selected owner, measured span, reserved intervals, remaining fit, rejected piece and reason. A failed fit must be reproducible. |

Use stable persistent identities for variation. Sort inputs canonically. Seed each optional decision from building, storey, run, socket and purpose so adding a barrel cannot change the roof. Never reseed on reload, zoom, weather or camera motion. Cache immutable plans by relevant inputs and schema version. Invalidate affected neighbours at shared edges. A stale record must be detected during the build.

## Geometry rules

- A full cell is 16 × 16. Use actual rectangle edges for narrow, offset and scaled rooms. Horizontal bays favour 4 and 2. The current mannish wall is 4.15 high. The grid step between map levels is 4.6. Use the established floor and wall-top readers for the joint. A visible second storey may be an exterior detail if there is no playable floor above.
- Work in local building space. Convert coordinates through the existing frame once. Use a consistent endpoint convention. Snap coincident generated joints to the same source coordinate. Keep a mesh's projecting bounds separate from its connecting length. Rotate through all four headings. Test mirrored hinges, collision, normals and back faces.
- Form each storey's boundary by splitting at partial overlaps, height changes and owners. Shared sides may be a solid partition, open passage or doorway. Keep one wall where required. Find exterior loops and inner courtyard loops separately. Merge collinear compatible runs while retaining the source intervals for doors and visibility.
- Reserve openings, thresholds, required corner joints and no-build volumes first. Pack fixed bays into each free interval. Divide a residual span among plain panels at consistent texture scale. Use a short continuous closure if necessary. Never stretch a window, move an exit, bridge a secret opening, trim a doorway or let a brace cross a clear path. If nothing fits, report the exact conflict. No per-room exception in the generator.
- A wall opening needs depth through the lining and outer face. Fit reveals and a lintel around the actual aperture. Keep the door leaf independently controlled by the way. Align exterior and interior window faces, sill and light. Exposed room edges need finished returns when cut away. Window views must respect visibility, discovery and room lighting.
- Derive a connected roof from each building footprint. Classify exposed eaves, gables, valleys, hips, ridge ends and attachment planes. Trim overhangs at the adjacent plot. Keep roof holes over courts and uncovered returns. Flash chimney bases and dormer cheeks. Close the underside. Reject overlaps, internal gables, flat overlapping faces, unsupported loads and valleys with no drainage path.
- Keep existing terrain ownership. Sample the finished ground under the sill and at every corner. Step the foundation on a slope. Maintain a level threshold against its real route. Never flatten adjacent rooms to fit a porch.

### Worked Pony fixture

Local X runs east from the west wall. For this diagram north is up. The nominal front is 48 units and the rear is 32 units. Actual baked positions supersede the fixture.

```text
North
         0             16             32             48
         · · · · · · · ┌──────────────┬──────────────┐
         unused corner │ Common Room  │ Lodging Foyer│
         · · · · · · · │      │       │      │       │
         ┌─────────────┼──────┴───────┼──────┴───────┤
         │ Game Room ────── Lounge ────── Front Room │   Stable
         └─────────────┴──────────────┴──────┬───────┘
                                           porch
                                      sign and fountain
```

The nominal five cells cover 1,280 square units. Their exposed boundary before neighbour classification totals 160 units. The notch is one 16 × 16 cell. These are synthetic fixture checks, never goldens for the live map. Four of the five shared edges carry routes. The two rear rooms share the fifth wall without a through exit. Validate that partition specifically. The front entrance is at X = 40 only in the centred example. Test an offset version too.

Trial a long main range with a second parallel ridge above the two rear rooms. Give the valley a visible outlet. Check the return against Hill Road and the independently entered stable. A lean-to spanning 16 at the existing example pitch of 4.2 rise over 8 would drop 8.4. Test headroom before using that solution. Use a shallow porch to exercise lean-to joints. The inn and stable can touch in an instance. Inspect the baked group under ADR 0334 before designing a split. If it contains both, preserve the authoritative group and test separate visual ranges, door routes and cutaway requirements. Escalate an unresolved grouping conflict at the grouping rule.

## Scaling, detail and visibility

**Near means the fitted size for that role.** Zooming in near the building should restore that exact transform. A faraway building can still be distance-reduced when the camera is zoomed in. The player's size, collision, picking of real ways and walk graph must never be driven by decorative detail.

**Decided by the user, 2026-12-16:** "Bree and instances don't shrink really. I only talk about the outer world, where we have distance and huge zoom and actual scale problems." The scale-down applies to a kit house standing in the outer world, as an entrance or placeholder on DistanceDial's structure path. Houses in Bree's town frame and inside instances keep their size. There the camera alone reduces them and far detail is simplified.

### Current behaviour to preserve

- [ADR 0215](../adr/0215-a-building-is-drawn-as-large-as-its-plot-and-its-people-allow.md) governs eligible building models. Their near fit uses plot, door, storey and land limits, including explicit overrides. It is not a rule to contract playable room rectangles to 80 percent.
- [DistanceDial](../../src/shared/rooms/distance_dial.gd) and [the data table](../../data/render/distance_dial.json) currently combine horizontal distance from the figure to the nearest point of the **near** box and logarithmic camera zoom by taking the larger normalized value. Current distance endpoints are 16 and 96. Current camera sizes are 40 and 300. First-person contributes zero zoom. Structure follows tree, currently 0.35 at the far end. Read these values through the owner. Never copy them into the kit.
- [DialFollow](../../src/runtime/world/dial_follow.gd) updates eligible icons through BuildingFront. Its classification excludes earthen and already scaled outside cases. Existing miniature shells and playable wall courses are not automatically structure icons. Verify each integration path and the dial-off case. Do not apply a second shrink to a miniature.
- For a structure, apply the existing factor to one parent using the stored near transform, never the previous frame. For every local vertex the result is the pivot plus the scaled offset from that pivot, then the original placement. Bounds used to decide the factor stay at near size. Preserve the pivot's world position. Existing BuildingFront uses the bottom front centre. For an asymmetric model measure the real threshold and extend the same owner to use a verified offset where necessary. Test old centred assets unchanged.
- For a playable building leave the structure attached to its floors, ground and openings. The camera reduces projected size. At distance simplify geometry and materials as a unit. Never shrink wall pieces separately. With multiple doors a uniform shrink around one pivot cannot preserve every threshold. Keep multi-entry connected geometry in registration. If a separate far representation is needed, prove approach, selection, restoration and coverage before enabling it.
- Treat detail reduction as a separate decision from scale. Near shows reveals, hardware, textured beams and individual roof trim. Middle keeps openings, porch, silhouette and readable glazing. Far uses joined low-detail volumes, ridge, chimney and major colour blocks. Keep the same anchor, orientation, relevant holes and silhouette. Derive change points from projected size and existing quality controls, with a small hysteresis band. Avoid two coincident opaque surfaces. Reuse an existing transition policy if possible.
- Keep shadow casters, collision proxies, picking bounds, sign lights, moss, shutters, chimney emitters and attached clutter in the correct visibility group. World-owned street props keep their own ground contact. Hide child effects before hiding the parent. Never leave a smoke trail running from an empty roof. Re-evaluate on teleports, frame changes, loading and graphics tier changes.

### Scale test matrix

| Exercise | Pass condition |
|---|---|
| Near focus, dial disabled, first-person and play view | Disabled factor is one. At near distance and near zoom the fitted transform is restored. First-person adds no zoom reduction. |
| Fixed focus near the wall, slow zoom through both endpoints, reverse and jump | Eligible structure follows the live curve monotonically. Door foot stays fixed. The same transform returns without cumulative error. |
| Constant zoom, figure moving from the door beyond far range and back | Reduction follows the nearest unscaled bounds. A long facade stays near while the figure is near its far end. |
| Offset threshold and asymmetric porch, four orientations, slope | No drift, buried step, floating attached prop, detached shadow or visible gap underneath. Flag exposed land holes before rollout. |
| Enter and leave at several zooms, including during transition | The intended way remains selectable, the body crosses its threshold, the correct detail appears and no interior renderer leaks through the exterior. |
| Two doors, touching buildings, shared walls and miniature within Bree | No crack at either door, no local-frame double scale, no neighbouring cutaway and no lost side coverage. |
| Orbit, reload, stream away and return, switch renderer or quality | No new decoration layout, stale transforms, blinking windows, duplicate roof, orphan effects or flicker around a detail threshold. |

Use the project’s approximate transform comparisons. For synthetic joint tests propose a maximum difference of 0.001 local units at shared endpoints, with exact interval coverage in grid math. Exercise at least ten near–far–near cycles and compare with the initial transform. A screenshot cannot prove a stable pivot. Log world positions, scale, detail class, visible owners and draw groups with the pictures.

## Delivery sequence

Each stage has a bounded output, an acceptance check and evidence. Keep the current stage open on failure. Fix a geometric fault at its source before adding decorative coverage. A successful synthetic test does not constitute a town acceptance.

### 0 · Establish the baseline and a small reference set

**Build** — Capture the existing square, inside the Pony, stable, Hill Road and one unaffected town. Save an outside → inside → outside transition of the original miniature before conversion. Inventory the actual mesh bounds, room groups, openings, wall owners, visibility and scale classes. Record existing defects separately. Reproduce FIX.1174 with the visible geometry, including side batches, while the shell is available.

**Reference work** — Spend one short pass identifying structural differences. Compare a narrow street shop with a projecting floor, a long inn with a rear wing, a working stable and a low cottage. Extract bay spacing, relationship of roof to street, support under projections, door placement and roof drainage. For examples see [Historic England’s Abbot’s House record](https://historicengland.org.uk/listing/heritage-gateway/results/record/2f000900-da89-446c-af1a-55ae6fb05a9d/MSA4985) and [the Harrow hall study](https://historicengland.org.uk/research/results/reports/7101/Nos3-7WESTSTREETHARROW-ON-THE-HILLLONDONBOROUGHOFHARROWANOTEONTHEARCHITECTURALINTERESTOFTHEBUILDING). Use them as structural analogies. The room text and accepted design decide Bree. Keep source links and rights notes. Defer the full place study.

**Pass** — A second builder can repeat the baseline. Each target has a role, footprint, scale path, known conflicts and a labelled reference. The old Pony wall defect remains independently tracked. Save a route manifest, baseline captures, version and timing notes.

### 1 · Make a procedural block library

**Build** — Implement a small isolated fixture scene and a deterministic placement test. Use boxes for posts, wall panels, frames, floors and stairs, wedges for roof planes, prisms for gables and simple volumes for chimney, porch and dormer. Use an actual hole for each opening. Give solids, clear volumes, exterior, interior and cutaway different debug colours. Add optional outlines for joints, local axes, footprint, owner, pivot and reserved approaches.

**Place now** — Corners, door and window intervals, floor and roof heights, supporting posts, threshold, porch envelope, ridge and valley lines, chimney socket and one removable detail. Reserve the swing of shutters and the street lamp position. Leave final ornament, moss, clutter, texture variants and particles out.

**Pass** — One command or documented fixture selector recreates the same layout. Every piece has a readable source and placement. All four rotations close a square. A simple replacement mesh can use the same joints without moving neighbours. Submit debug and clean views plus a placement dump.

### 2 · Prove walls, openings and shared sides

**Build** — Exercise the [inventory examples](city-house-kit.md), including a 16-unit wall with a centred surround, a 4.4-unit reserved span, a displaced entrance, two windows, a short residual, a narrow return and a T-junction. Add two adjacent rooms with an open passage, a closed partition and a real hinged doorway as separate cases. Include a secret way and a wall with a height change.

**Pass** — All allowed intervals are covered exactly once. Every required aperture remains clear through both faces. Door closed, opening, open and return work from both sides. A hidden exit stays hidden. A narrow remainder has no scaled leaf or cut-off frame. An impossible fit yields a named diagnostic. Save numeric coverage tests, a view through each opening and an intentional failing example.

### 3 · Prove roofs and floors

**Build** — Close a 1 × 1 cottage, a 3 × 1 hall, a 2 × 2 building, the five-cell Pony and an open courtyard. Include an internal corner, gable, lean-to, valley, one stepped base and a real upper floor. Show the difference between playable and decorative upper floors. Exercise repeated entry and exit.

**Pass** — Roofs cover every intended room, leave holes and setbacks clear, have no seam on internal boundaries and meet wall tops. The valley drains outside. No wall, ceiling or furnishing appears at an absent storey. The correct lid and child pieces disappear and return together. Record top, low, underside and section views with roof-on and roof-off coverage.

### 4 · Build a street of test houses together

**Build** — Assemble a cottage, a narrow two-storey shop, a tall stable and the inn in one test scene. Share parts. Rotate one building, raise one plot, include an alley and a shared property line. Vary width, entrance offset, upper floor, roof direction and attachment placement. Test one compact house in each of the three exterior roles, plus a walkable example. Show the group to the user before fixing the visual direction.

**Pass** — Purpose and silhouette differ even in flat colours. The same pieces form a short and a long house without stretched openings. A door, corner and upper window can change independently. No overlap, accidental shared roof, blocked lane or behaviour change at another building. Record the shared parts list, one group view, a continuous walk and the user's observations.

### 5 · Prove zoom, streaming and cost on the test street

**Build** — Run the complete scale matrix above. Instrument the building as one assembly. Add a coarse roofed substitute and test actual transition behaviour. Verify near geometry with the dial off. Test a scaled outside room, a distant placeholder and a house with multiple entrances. Include one territory beyond the current streaming window.

**Pass** — All scale rows pass. Identical input after reload produces the same choices. Camera-only motion does not replan the building or regenerate mesh resources each frame. Retained instance, light and emitter counts settle after repeated cycles. Record the baseline comparison below. No unresolved route, scale, memory or visibility regression proceeds to Bree.

### 6 · Pilot blocks in Bree

**Build** — First prove the independent miniature fix on a retained miniature. Coordinate the real layout change with FIX.1172 and MAPEDIT.1450. Use a reproducible trial selection for the Pony, Towering Stable 117613 and one contrasting frontage, preferably the bakery 117658 or White Timber House 117705 after checking its actual role. Keep the adjacent unconverted houses as controls. Use the same planner as the isolated fixture. Remove old placements for selected surfaces in the trial. Keep a clean revert path.

**Pass** — Enter from 117078, walk north to the foyer, back and west to the lounge, north to the Common Room, back and west to the Game Room, then return to the street. Preserve scale and all real exits. Inspect the east windows, stable approach from 117081, free northwest corner and burrow from 117664. No double front, ground leak, extra room, copied street paving, disappearing neighbour or false door. The control house remains unchanged. Compare matched before and block views with the user before commissioning detailed art.

### 7 · Conduct the Bree place study

**Build** — Follow the current indemma-looksmaxing procedure. Survey every room, linked floor and surrounding approach, including open reports. Reconcile the [Bree brief](bree-art.md), [Pony rooms](prancing-pony-art.md), historical references, actual captures and player observations. Build a building-by-building inventory of use, material, height evidence, roof form, author overrides, neighbours, state and reusable parts. Distinguish precise room facts, approved decisions and proposals. Identify missing pieces and genuine exceptions.

**Pass** — Every building in scope has a justified treatment or an explicit unresolved decision. The proposed kit covers at least two contrasting houses and all necessary Pony joints. List duplicate candidates to reuse, new parts with dimensions and example placements, exclusions, source provenance and cost before requesting assets. Record the accepted art direction and the first batch list. Keep the durable study in knowledge and the runtime inputs in the client.

### 8 · Replace blocks in small production batches

**Build in order** — Batch A replaces one plain bay, corner, door, window and base, including their inner faces. Batch B replaces the roof field, verge, eaves, ridge, gable, valley and one chimney. Batch C adds the porch, dormer, shutters, sign, lamp and a complete compact house. Reuse installed assets where measured fit and art allow. For generated details, rebuild precision joints and pivots as needed. Verify provenance and component rights before store intake.

**Pass each batch** — Replace blocks on the same fixtures without hand-moving adjacent parts. Dimensions, apertures, state, clearance and scale checks still pass. Inspect backs, underside, normals, texture density, grain direction, material joins, shadows and missing-resource fallback. Compare near and play-distance views in plain daylight before dusk. A failed asset returns for correction. Save the asset list, measured fit report, source records and matched comparison for each batch. Advance only after the current batch passes.

### 9 · Finish the Pony and the contrasting pilot buildings

**Build** — Apply accepted parts to the pilot. Review silhouette and grounding, then materials, then light and use. Inspect the painted sign on the lamp, flowing grey fountain, entrance, pale-blue timber, stable-facing windows, rounded foyer opening, lounge hearth and bar, Common Room board and tables, and quiet Game Room. Keep observed visitors and loose items under their real gameplay owners. Check chimney outlets from Bree-hill 117672 and Westhill Way 117674.

**Pass** — The inn reads as one establishment from either street and above. It remains navigable from inside. Its roof and stable have a credible relationship. The other pilot building shares construction quality with a recognisably different purpose. Check all stage 6 routes, roof-on and cutaway, daylight, dusk and wet twilight. Repeat the cost and scale comparison with finished meshes. Save a matched sequence and record the user's first finished look and outstanding defects.

### 10 · Extend through Bree in neighbourhoods

**Build** — Use the study inventory. Suggested order is Old East Road and the square, Cobble Street and workshops, alleys and poorer timber homes, ridge houses and hillside exceptions. Revisit the order if the survey shows a better shared dependency. Treat gates, smials, towers and stated stone buildings individually. Each batch removes replaced placement logic for its migrated scope. Delete transitional selectors after coverage.

**Pass each neighbourhood** — Walk both directions across its boundaries. Verify every exposed side, entrance, upper floor, rear face and roof return, with an unaffected neighbouring view. Resolve new shared problems in the common owner, rerun the previous pilot and compare the affected route. Record coverage as migrated, retained by design, or outstanding with a linked issue. No silent omissions.

**Pass Bree** — The inventory balances with zero unexplained or outstanding buildings. The west and east approaches, square, turns, stable, hillside and representative interiors pass in motion and in stills. Test at least one dark, busy and low-detail view. Compare the full settlement budget. Confirm no duplicate facade or legacy pilot override remains. Route the finished evidence through independent review and visual acceptance.

### 11 · Extend to houses around Bree

**Build** — Choose examples from the actual nearby map. Include a freestanding house on a slope, an instance entrance, a compact building and a roadside building at a different orientation. Respect ADR 0134 for open-world models on level sockets. Use a completed assembly as one model where that rule applies. Reuse the production parts and fit data without exporting Bree's authored floor plans or signs.

**Pass** — Near placement respects door and folk limits. The far representation follows the existing classification, including during transitions from Bree to the world and back. No floating footprint, double wall, route gap, disappearing settlement or leaked atlas treatment. Verify an unrelated region as a control. Only expand the matching family after this sample passes.

### 12 · Extend detail, condition and cultures as separate trials

**Build** — Reserve the attachment and state inputs from stage 1. In the block lab prove that one detail can be disabled or swapped without changing the building. For later visible trials choose one inhabited and one disused building, then a different culture. Introduce one new family at a time in a linked ticket. Do not blanket-convert established locations.

**Pass** — Each chosen row below passes with its base building before wider use. A culture pack can replace the materials, profiles, ornaments and roof rules on a test lot without a copy of the layout, visibility or scaling code. Disabling a trial restores the accepted base building. Keep unapproved variants out of the shipping selection.

## Extension contracts

| Feature | Reserve now and implement later | Failure check |
|---|---|---|
| Moss, damp and dirt | Exposed foundation surfaces, local ground height and optional wet or shaded masks. Weight from ground contact and climate. | No horizontal band across stepped ground, upstairs moss from a global height, moss on glass or inverted scale at distance. |
| Clutter and wall detail | Mark dry wall slots, beams, porch ceiling, sign brackets and keep-clear volumes. Let the existing prop owners place barrels, benches, tools and lamps. | Clear actor and cart routes, hinges, shutters, secret ways and sight lines. No duplicate lamp, floating object or clutter left after cutaway. |
| Roof families | Keep pitch range, span, thickness, eave projection, ridge, valley, gable and socket compatibility together. Trial shingles, deep thatch, stone shingles and lean-to roofs. | Material changes retain support and drainage. A thatch edge has thickness. A dome or turf roof uses its established specialist construction. |
| Smoke and fire | Give each functioning chimney an outlet with position and direction. Resolve active hearth, weather, wind, distance budget and shell visibility before emission. | No smoke through a roof, from a cold ruin or from an invisible chimney. Clear or detach old particles intentionally on teleport. No extra light from a decorative flue. |
| Wear and random breakage | Select stable per-socket variants within a permitted damage range. Start with a chipped board, repaired brace, crooked shutter or missing decorative tile. | Reload and zoom cannot reroll damage. No broken structural support, traversable hole, lost handle or false opening from a random choice. |
| Abandoned | Preserve the authored condition. Permit boarded windows, faded finishes, weeds and fewer movable props. Use the actual light state. | No automatic closed exit, missing quest object or default occupied cues. Abandonment alone does not collapse a roof. |
| Defiled | Use explicitly allowed culture-specific overlays, marks, damaged ornament and furnishing substitutions. | No inferred defilement from age, no cross-culture motif leakage, no revealed secret or lost sign needed for navigation. |
| Broken down or ruined | Author connected damaged wall ends, exposed trusses, partial roof boundaries and debris footprints. Respect a chosen ruin model under ADR 0259. | Every unsupported part is removed or supported. Closed sides remain legible. If damage changes travel or sky classification, resolve it through the real map and roof owners first. |

Keep condition, occupancy, decoration density and culture distinct. Read existing state mappings before extending them. A named override outranks stylistic variation. Document the allowed substitutions per profile. Reject unsupported combinations in validation and preserve the existing valid appearance on non-migrated sites.

### Other cultural families

Reuse the assembly contract, square-room topology, aperture clearance, stable variation, ground seats, cutaway, quality controls and test suite. Give each family its own measured dimensions, wall depth, roof forms, trim library and weathering rules. Reuse the folk table. Never assume every material accepts the same pitch or a timber-sized joint.

- **Elven trial** — Review ADR 0174 and local evidence first. Test a lighter post-and-beam span, different eaves and a tiled roof. Retain the existing elven roof checks and keep the Rivendell palette local.
- **Númenórean trial** — Use the existing `numenorean` identifier. Test a deep masonry reveal, stone arch and a parapet or roof supported by the location. Test a ruined counterpart with matched broken returns.
- **Dwarven trial** — Test heavy lintels, deep stone portals and piers. Support an interior hall under rock with no exterior pitched roof. Test existing defiled and ruined variants. Preserve cave ownership, ceiling clearance and underground visibility.

These are trial subjects. Local sources and approved cultural designs decide final form.

## Verification and handoff

### Automated checks

Run the smallest applicable checks through the repository's [test instructions](../manual/tests-and-gates.md) and authorised slots. Read what each test actually covers before relying on it. Extend current tests where the behaviour already has an owner. The new fixtures described here are work to implement.

| Scope | Existing starting points | Add or verify |
|---|---|---|
| Assembly and sides | `tests/test_side_stretches.py`, `tests/test_wall_kits.py`, `tests/test_building_rooms.py` | Synthetic rectangle unions, reversed input order, rotations, partial overlaps, inner holes, T-joints, exact coverage, no double posts and diagnostics for impossible fits |
| Doors and seating | `tests/test_building_fronts.py`, `tests/test_building_size.py`, `doorway_openings_smoke`, `house_door_smoke` | Measured openings, both sides and door states, offset approach, blocked swing, full clearance, no fake way, hidden doors |
| Roof and grouping | `one_building_smoke`, `plain_roof_smoke`, `buildings_smoke` with its roof_fit helper | Shared indoor wall without a way, L and courtyard coverage, touching stable, continuous eaves, attached effects and correct cutaway |
| Scale and visibility | `structure_dial_smoke`, `distance_dial_smoke`, `space_shell_smoke`, `body_scale_smoke`, `side_draw_smoke`, `kit_warmer_smoke` | Verify geometry actually drawn including separate batches. Move Pony-specific miniature expectations to a confirmed miniature. Add full-size Pony continuity and the scale matrix. |
| Cultural controls | `elven_roof_smoke`, `smial_roofs_smoke`, `roof_dome_smoke` | Test one unchanged specialist site and one existing state override before changing a shared provider |

Tests guard rules on synthetic examples. Use actual map rooms for visual and walking evidence. Avoid assertions on the current room census, exact shipped coordinates or screenshot hashes. The retained miniature must genuinely exercise the old behaviour.

### Pictures, performance and release checks

- Capture the same camera pose, viewport, renderer, quality, map revision and light state on both sides of each change. Save street, low oblique, elevated, overhead and interior views. Include a sweep through the transition. Start in daylight. Add evening and rain after fitting. Check Forward+, Mobile and Compatibility on the paths affected. Follow capture limits and serialize captures.
- Compare the current accepted build and candidate on the same host. Warm the route, then repeat at least three times per build. Record median and slow-frame time, CPU and GPU where available, draw calls, visible triangles, resident memory, loaded resources, material count, light and particle counts and streaming stalls. Separate first load from a warm walk. For synthetic work also compare one house with a repeated street.
- Use current project budgets. When no boundary is published, show the paired differences and repeat spread. Investigate sustained regressions beyond baseline variation before expansion. An unavailable measurement stays unverified. Any continuous resource growth, per-frame plan rebuild, missing asset, crash, broken route or visible corruption fails the trial. A fast run with missing details is invalid evidence.
- Use one reversible migration unit at a time. Keep prior inputs recoverable through Git and the store workflow. Revert the affected selection and regenerated records together on failure. Never hand-edit generated output or keep a second production renderer as a permanent fallback. Remove temporary debug choices from shipping defaults.
- On completion of a step record the exact revision and inputs, what passed, what failed, evidence paths, relevant before and after images, unanswered choices and the first action for the next builder. Update the ticket and board. Use the normal worker gate and coordinator handoff for implementation. A new ticket requires fresh review before closure. A completed plan, a successful gate or one attractive image alone does not verify the feature.

### Copy into the next handoff

| Field | Record |
|---|---|
| Scope | Ticket, stage, revision, owner, dependencies and next action |
| Inputs | Layout and asset versions, fixture or route, placement role, renderer, tier and camera |
| Geometry | Joint error, opening clearance, roof coverage, active owners and any unresolved exceptions |
| Behaviour | Walk results, visibility states, scale sweep, reload and controls |
| Performance | Paired measurements, repeat variation, missing counters and decision |
| Evidence | Commands, logs, matched views, reviewer, user observations and remaining work |
