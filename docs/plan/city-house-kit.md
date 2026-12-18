# A house kit for square rooms

[Implementation order, scale rules and stage acceptance](city-house-implementation.md)

Proposal for [FEAT.633](../tasks/backlog/features/FEAT.633.md), 2026-12-15. [ADR 0384](../adr/0384-city-house-kit.md) settles the building roles. The component list and roof construction below are proposals. No production models have been commissioned or rendered.

## What to borrow

- [Bethesda’s modular design process](https://www.gamedeveloper.com/design/skyrim-s-modular-approach-to-level-design) tests rough pieces in difficult configurations and loops before detailing. Our first loop closes around the missing corner of the inn.
- [Epic’s architectural modeling guidelines](https://dev.epicgames.com/documentation/fortnite/architectural-modeling-guidelines-in-unreal-editor-for-fortnite?lang=en-US) specify consistent grid placement, pivots and allowances for trim. Use Indemma’s measurements below.
- [SideFX’s building generator](https://www.sidefx.com/docs/houdini/nodes/sop/labs--building_generator_utility-2.0.html) distinguishes fixed features, repeated infill and corner modules. Treat the baked doorway as fixed.
- [The Medieval Market breakdown](https://80.lv/articles/medieval-market-a-detailed-guide-on-stylized-environment-art-in-unreal-engine) shows how compatible windows, doors, roofs and tiling materials support different silhouettes. Prove one roof family before expanding the set.
- [How other games and tools build towns from modules](city-house-kit-research.md) (2026-12-17): corner posts chosen and owned at the room corner from its four rooms, a pattern per storey run with weighted variants and hand overrides, roofs per rectangle of the building's rooms with valleys between, the jetty as its own beam piece, one merged far model per building, and other styles as a swapped table of part names.

## Measurements and joints

[Grid](../../src/shared/core/grid.gd) gives a full cell 16 units per side and a vertical map step of 4.6. [Folk sizes](../../data/folk_sizes.json) gives a mannish wall storey of 4.15 and a nominal roof rise of 4.2. The remaining 0.45 between wall height and level step must be checked at the floor edge against the actual floor and wall top. Never add it as a gap. Do not equate a decorative upper storey with another playable level.

Measured the untransformed mesh bounds in the installed mannish GLBs. Width × height × depth in local units, before placement.

| Existing reference | Dimensions | Use |
|---|---|---|
| wall | 4 × 4.15 × 1 | Nominal bay |
| wall-half | 2 × 4.15 × 1 | Half bay or plain end |
| gate | 4.4 × 4.4 × 1.4 | Outer mesh bounds. The measured arch opening is 2.75 × 3.4. |
| corner | 1.3 × 4.6 × 1.3 | Check overlap at both legs and under the roof |
| Pony | 32 × 14 × 18 | Reference for detail, proportions of individual features and finish |

Use one local frame per wall run. Put the authoring pivot on the starting grid line at the finished floor, local X along the wall, Y up, Z outward. Export to the existing loader’s convention. Record the end joint, opening centre and clear rectangle, hinge axis, floor, eaves, optional attachment points and maximum projection. A post straddling a joint belongs to one piece. Distinguish connecting length from visual bounds. A projecting sill must never push the next wall sideways. Rotate the same parts through all four headings. Use separate handed hinges when required.

## First kit inventory

Each row names construction pieces. Some are combinations of the same meshes. Materials, states and the four compass directions do not multiply the model list.

| Family | First working set | Add after the trial |
|---|---|---|
| Footing | Straight stone course, stepped end, corner return, door threshold | Tall retaining base, stair cheeks |
| Frame | Straight post, outside corner, inside corner, sill, floor beam, diagonal brace | Projecting floor with brackets, paired braces |
| Walls | Full and half plain bay, adjustable plain end, interior partition with finished faces, partition T-joint | Narrow service bay, open stall, battered repairs |
| Entrances | Square doorway surround, round arch, jamb and lintel for wide spans, hinged plank leaf, hinge and latch | Paired stable leaves, glazed shop door, porch variants |
| Windows | Recessed opening with finished inner reveal, sill, small casement, pane insert, hinged shutter | Paired casement, high game-room window, shop display |
| Floors and ceiling | Tiling floor surface, edge board, ceiling underside, exposed joist | Beamed hall, raised landing and rounded opening |
| Upper floor | Plain and windowed bays reusing the frame, floor-edge cover | Overhanging corner, gallery |
| Ups and downs | Straight stair, quarter-turn stair with landing, ladder, trapdoor with hatch; each cuts its well in the floor above (lab: `tools/house_lab/climb.py`) | Spiral stair, stair cheeks and rail, attic hatch |
| Dwarven halls | Rooms one to three storeys high, halls of joined cells, square, round, fluted and stone-tree columns, ribbed vault, a ceiling cut round a taller wall (lab: `tools/house_lab/plan.py`) | Curved vault, carved capitals, galleries in a tall hall |
| Castle | Ashlar walls, arrow slits, gate arch, roof walk with parapet and merlons on every top edge, towers taller than the block, columned undercroft (lab: `tools/house_lab/plan.py`) | Thick walls by family measures; round towers, caps, portcullis and machicolations as models on their sockets |
| Irregular houses | Seeded per-house pitch, eave, tint, window, door and chimney places, each settable on request (lab: `tools/house_lab/vary.py`) | Ridge sag, gable lean, jetty |
| Main roof | Adjustable pitched field, eaves with underside, verge, ridge with end cap, gable infill, wall flashing | Hip, valley and crossing ridge junction |
| Roof features | Dormer with cheeks and little roof, chimney with flashing and cap, lean-to connection | Thatched edge and ridge, smoke vent, roof hatch |
| Landmark pieces | Porch with posts and steps, sign bracket and painted board, lamp | Awning, hoist, hay door, guild signs |

The high game-room window belongs in the Pony pass before sign-off. The first fitting test can use the small casement mounted higher. The street sign belongs on the lamp in the square. A decorative board above the porch cannot replace it.

### Where quality comes from

Block out one reference bay and a complete narrow house first. Finish their artwork after the Bree block pilot and place study. Use precise geometry for joints and apertures. Give the window a real recess, the door a thick reveal and the roof a readable edge and underside. Use authored set pieces for the porch, dormer, decorated frames and chimney. Keep load-bearing edges and pivots exact when adapting a generated model. A single generated house mesh has no reliable separable joints.

Use shared tiling plank, plaster, rubble stone, brick and shingle surfaces. A shared texture strip can carry beam edges, mouldings and iron straps. Keep grain direction and board width constant. Adjust repeated plain surfaces by material coordinates. Vary paint, repairs and shutter state per building with stable choices. Reserve silhouette changes for structure. At distance keep the roof, chimney, entrance and large braces: the lab's far model (`tools/house_lab/far.py`) is one block per roof range, one prism per roof side, the chimney and the outside doors; its outline, heights and roof surface are checked against the full house. Batch static parts by material within a visibility group. Keep moving leaves and cutaway elements separately controllable.

## Fitting an actual side

1. Read the building group and actual rectangles. Split the boundary wherever ownership, height or neighbouring space changes. Distinguish open passage, internal partition, adjoining building and exposed exterior. A missing exit can still require a partition. Respect partial contact, displaced rooms and smaller footprints.
2. For each owned stretch reserve real doorways, clear approaches, corner returns and collision clearance. Carry the true door centre through to the porch and steps. Never invent an exit because a panel has a painted door.
3. Fit window or solid bays into the remaining intervals. Use 4 and 2 as preferred widths. Distribute residual length into plain panels or a continuous span of planking. On a tight return omit ornamental trim before compromising clearance. Report a physically impossible opening to layout.
4. Place shared posts once, then trim, sill and upper-floor alignment. Keep one structural wall with exterior finish and interior lining. A window is a hole through both finishes. A partition meets its neighbour at a T-joint without a second facade.
5. Compose the roof from the building perimeter. Hide the upper dressing, roof and all roof attachments together when the existing cutaway calls for it.

Examples below use nominal joint positions without projecting trims. Each line is one 16-unit room side.

```text
Solid         4 wall   | 4 wall   | 4 wall   | 4 wall
Two windows   4 wall   | 4 window | 4 window | 4 wall
Centred door  4 window | 2 plain  | 4 door   | 2 plain | 4 window
```

The third line assumes a new surround with a 4-unit connecting length. For a centred 4.4-unit reserved span the clear intervals are 5.8 on each side. Each can take one 4-unit bay and 1.8 of plain infill. For an offset opening solve left and right independently. The 4.4 mesh width alone does not establish the reserved span. Read actual placement and clearance first.

## Roof construction

Generate broad roof surfaces to the measured span, then fit authored parts along the edges and intersections. A course of shingles repeats at constant scale. The gable closes the vertical triangle. The verge finishes its sloping edges. The eaves cover the low edge and underside. The ridge caps the peak. A valley closes an inward intersection and a hip an outward one. Keep dormers and chimneys clear of joints. Cap overhangs at adjoining properties and maintain room for the street below.

| Footprint | Construction trial | Failure to catch |
|---|---|---|
| 1 × 1 | One gable roof, ridge parallel to the street or turned through 90 degrees | Roof floating above the gable |
| 2 × 1 or 3 × 1 | Extend the ridge along the row. Repeat bays below it. | A gable or duplicated post at every room seam |
| 2 × 2 | Test a pair of connected spans with a drained valley against one broad roof | Excess ridge height, flat stretched shingles or trapped water |
| Pony, 3 front and 2 rear | One 48 × 16 main range. Attach a 32 × 16 rear wing behind the east two cells. | Roof over the empty northwest cell, blocked stable, separate cutaways |
| Courtyard | Run roofs around the occupied perimeter, leave the central opening clear | Filled courtyard or exposed inner eaves |

Roof forms and coverings from the towns study (indemma-knowledge `readings/towns-houses-2026-12-17/house-design.md`, 2026-12-17). A house names a form and a covering; its pitch must lie where both allow, and irregular houses swing only inside that range.

| Form | Pitch | Covering it takes | Where the words ask for it |
|---|---|---|---|
| Gable | 45–55° | thatch (50–55°, 0.45 thick, eave 0.6–0.9), shingle (45–50°, eave 0.5–0.8), slate | Bree: "their thatched roofs glistening with a hint of gold" [117708] |
| Low, walkable | 15–25° | slate | Tharbad: "Balancing atop the high roofs" [11583] |
| One-sided | 35–45° | shingle (at 45°), slate | Bree, Harry's Manor: "The roof slopes only northwards, making an impressively tall front" [117691]; the high wall carries it |
| Flat | 0–3° | stone slab, no eave, a parapet of a quarter storey on every open edge | Fornost: "roofs either flat, or slanted ones made of dried grass" [3910] |

Stone bases: none, plinth, a third of a storey, half a storey (the five-foot foot of [117694]), a storey, or all stone (Fornost and Tharbad). A slope that would bare more than a storey of footing is refused: the house then needs a storey below. The lab's narrow street is five feet (half a storey), Mason Road's "a narrow five feet" [117629]; eaves from both sides must stay inside its allowance.

For the Pony test a second ridge over the rear wing first. The kit's main roof pitch is 50 degrees (the user, 2026-12-17: the 27.7 degrees of a 4.2 rise over an 8-unit half-span looked too modern); at that pitch a 16-unit lean-to would drop 19 units, so it cannot share the main pitch. Check headroom before adopting it. A shallower rear pitch with a high attachment or an independently ridged rear range joined by a valley can preserve clearance. Prefer the latter if the rear needs full upper-storey height. Check the entrance centre at 40 units from the west end for three regular front cells with the door centred in the eastern cell. The actual way wins.

## Integration and proof

- Reuse the building cluster, side ownership and opening records. Follow [side_stretches.plan](../../bake/side_pieces/side_stretches.py), [way_opening](../../bake/edges/way_opening.py), [measured openings](../../data/doorway_openings.json) and [wall kits](../../data/props/wall_kits.json). One placement plan must feed facade and window positions. Replace conflicting TownFacades and RoomWindows placement on migrated walls. Never layer another wall over the old one.
- [MapRoof](../../src/runtime/rooms/map_roof.gd) already receives a building cluster, coverage and ridge direction. Preserve its visibility and wall-top checks. Resolve the inn and adjoining stable grouping before roof generation. Honor ADR 0334. Map a plain test opening, an offset one and an adjoining no-exit wall before detailing.
- Keep one assembly description. Produce an entrance aligned to BuildingFront, a closed shell controlled by LocalSpaceRoot, or a static placeholder without new travel. Keep the full-size inn’s usable floors, partitions and roof independently visible. A role change must never manufacture extra rooms.
- First fit a plain wall, window, door, inside and outside turns and a gabled roof. Close a four-sided loop, rotate it, add a neighbouring room and vary its width. Then test the five-room L and one cramped miniature. Inspect from above, from inside and from the street with warm windows and shut doors. Validate no double faces, holes, unexpected occlusion, floor seams or stuck routes.
- After the Bree block pilot and place study finish the prototype bay, roof joint and narrow house. Compare static batches, frame time and memory on the same route before and after. Keep the [Bree material choices and role checks](bree-art.md) and [Pony walk](prancing-pony-art.md) with the trial.
