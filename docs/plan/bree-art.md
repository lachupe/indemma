# Bree | A town seen from the road

[Implementation order, scale rules and stage acceptance](city-house-implementation.md)

A traveller reaches Bree along packed earth, follows the hedge to the gate and finds the inn where the road opens out. The moment of arrival is the widening of the street. Preserve the space that makes that possible.

[Atlas direction](living-atlas.md) · [Accepted hill and boundary](../adr/0167-bree-on-its-hill-gentle-town-side-steep-back-dike-and-hedge.md) · [Proposed local treatment](../adr/0375-bree-reads-through-hill-hedge-and-road-the-pony-through-its-five-rooms.md) · [Room text](../../data/map/rooms/117.txt)

## Fixed features

Keep the road and inn at the foot of the gentle town slope. The back of Bree-hill falls away much faster. The dike and thick hedge make the town boundary. Each house meets its street. Keep the hedge irregular and every actual gate clear. Preserve the mixed scale of hillside homes and tall street houses.

| View along the route | What the room establishes | Direction for the artist |
|---|---|---|
| 117097, western approach | A busy packed earth road over twelve feet wide. Small bushes and grass. Greenway west, Bree hedge east | Keep the east–west route continuous. Let cart wear converge towards the entrance. Let grass return along the quieter edges |
| 117089, inside Bree | Two wagons can pass. Richly painted hillside doors north, an open yard and wooden house south, a lamp at the edge | Give inhabited doorways the rare strong colours. Keep the open yard distinct from the road |
| 117088, beside the inn | Large paving stones between inn and tall houses. Food and voices from the northeast. Fountain ahead to the east | Compress the view between the walls and let the next space open around the fountain |
| 117078, the hub | Road turns south. Inn north. East leads to Cobble Street | Preserve the clear turn and draw attention to the inn through its sign and threshold |
| 117077, south | Maintained white gravel and sand, level and about three yards wide | Keep the road pale. This is a useful exception to the town paving |
| 117081, east | Cobble Street narrows, with the tall stable to the north | Keep the stable’s working apron at the edge, with broad stone slabs and a passable lane |

## Proposed paint and light

Weathered brown timber carries the structure. Chalky warm plaster holds daylight. A few deep green, red or blue doors punctuate the hillside. In rain, deepen the base of walls and rut hollows while eaves shelter dry patches. At dusk, preserve a cool street with distinct pools of warmth where people enter and gather. Avoid a continuous orange wash or a uniform ring of brilliant windows.

At survey scale, the hedge, long slope and road must still describe the town without its label. From above the neighbourhood, read the change of street width and the roofs around the square. Up close, let handled wood, grit on a step and the different road surfaces show how the town works.

## What to check next

Read the approach in both directions. The first graphics capture shows a sharply bounded change of road texture west of the traveller. Check whether a material boundary is visible beyond its intended junction. Trace the height of the hedge and inspect the apparently isolated masonry before adding vegetation. In the street, make sure painted doors remain legible when a nearby wall fades. Compare the [Pony](prancing-pony-art.md) opening and returning to the street.

Ask a regular traveller where they first recognise Bree, where the road feels too narrow and where the passage between hillside homes and inn loses its character. Record a room, direction and time for each answer.

## City kit study, December 15

[ADR 0384](../adr/0384-city-house-kit.md) sets the scope. These constructions are proposals for the first asset trials. The town palette remains open.

Use a working market town as the visual guide. A late-medieval English timber town is a useful artist’s analogy. The room descriptions establish construction and use without dating the buildings to a historical century. Look for saw-cut planks, pegged frames, repaired shutters, soot at the flue and an uneven stone base that carries a level sill. Keep painted timber visible.

| Local evidence in [the room text](../../data/map/rooms/117.txt) | Construction to try |
|---|---|
| Old East Road 117088 has tall houses. The Pony has an upper floor beyond the foyer 117080. Its roof and smoking chimneys appear among the hills at 117672 and 117674. | A long two-storey inn with rooms in the roof suggested by dormers. A lower rear wing breaks up the mass. Give the main ridge priority from the hill. |
| The stable 117613 matches the inn’s height. Its south opening is nearly twenty feet tall. The fletcher’s workshop 117654 is almost two storeys high inside. | A tall open frame with a broad lintel, deep eaves and a hayloft. Keep the centre clear. A tall volume can contain one working floor. |
| The alley 117620 has folding shutters, patched doors and rain barrels. Rough wooden houses on Hummock Lane 117708 have golden thatch. | A narrow cottage with a steep thatched gable, low eaves and shuttered bays. Try a single floor and loft first. |
| The White Timber House 117705 has crossed white beams over dark planks. Harry’s Manor 117691 has black planks and a roof falling north. | Reverse the light and dark in the frame and infill. Try a tall street face with a single rear slope. |
| The forge 117653 is sooty brick. North Ridge Avenue 117721 has red brick homes. The roofed yard 117703 uses stone shingles. | Give the workshop a masonry wall, deep opening and substantial chimney. Try stone shingles over the yard. Keep the red brick local. |
| Westhill Way 117674 mixes freestanding buildings with homes dug into the slope. The smial 117696 has a red clay dome. | Preserve hillside entrances and their low outlines. Keep a distinct roof family for the smials. |

### Assembly proposal

[City house kit inventory and fitting examples](city-house-kit.md)

Start with one straight timber bay. Give it a sill, two post positions, an upper rail and interchangeable plank, window and doorway panels. Let adjoining bays share one post. Use a short plain closure to absorb spare length. Author inside and outside corners. Align the footing, sill, upper floor, eaves and ridge across pieces. Test close views of the back and both ends of a piece before repeating it.

Build roof sections to a common pitch within each family. Match eaves, verge, ridge cap and gable end. A rear return can use a lean-to below the eaves or a cross-gable with a valley. For the full-depth Pony wing, test a second ridge and valley first. Use a lean-to on shallow additions. Model the shingle edge, thatch thickness, recessed window and porch joints in relief. Reserve fine surface variation for shared textures. Fit dormers and chimneys to the roof plane. Avoid repeated accessories over every bay.

Keep a finished narrow house as a single set piece and the corresponding parts as an editable assembly. Give each a measured footprint, floor contact, front direction, opening position and clear approach. Keep the same door and window proportions across widths. Use a complete model where it fits. Add or remove bays and change the roof span where it does not. A porch, workshop front or dormer can itself be a detailed set piece.

### Building roles

| Role | Placement and proof |
|---|---|
| Instance entrance | Align the real opening to the baked front read by BuildingFront. Walk both ways. Keep any second real entrance and avoid a duplicate house. |
| Miniature | LocalSpaceRoot owns the shell. Approach, enter, move between rooms and leave. Check the walls stay hidden outside even when the shell fades. |
| Placeholder | Trial a complete house on a spare plot. Reserve its footprint and keep paths clear. A decorative front creates no exit. If substituting for an existing building, inherit its actual interactions. |
| Full-size Pony | Fit the assembly around the five rooms. Use the existing cutaway and keep the player at Bree scale. |

Test the same narrow house in the first three roles before ordering variants. Compare its joinery against the original model and its silhouette against the [Pony study](prancing-pony-art.md). Judge the roof from the normal elevated camera and the threshold at street level. Reject floating bases, open backs, stretched planks, visible joins, false openings and details that disappear at normal zoom.

## Vision (the user, 2026-12-16)

The user's words, with three reference pictures in `<storage>/topics/feat-633/user-refs/`: "This is what i imagined as bree kit. Basement, sometimes stone, sometimes not. fachwerkhouse mid, diverse fillings and roofs. Your prototype is one storey". Then: "It possibly is ok for now, to just replace a few things. But this is the vision I want to achieve later. THe bree remastering should include the vision."

The Bree remastering includes this vision. The base storey is either stone masonry or a timber frame on a low plinth. Above it stand one to three jettied half-timbered storeys on joist ends. The infill patterns vary, and so do the roofs: a street gable, eaves to the street with dormers, or a half-hip. Bree's rooms stay one storey in the map, so the upper storeys are look only. The block lab already models these as decorative upper storeys.

## Topic acceptance

- One complete roofed house serves as an instance entrance, a miniature shell and a placeholder in separate fixtures. Changing roles preserves its silhouette and gives only the intended access.
- A complete set piece and a longer assembly built from matching parts share material scale, joinery and detailed roof edges.

- From the west road the traveller sees a continuous inn frontage opening onto the square. The porch leads into the actual front room. The turn south, fountain and passage east remain clear.
- From overhead, the roof follows the five-room footprint, including its inside corner. It leaves the stable entrance and Hill Road approach clear. Walking in and back out changes the cutaway without exposing gaps or doubling walls.
- Every exposed wall meets the slope at its base and the eaves at its top. Timber, openings and roof details continue across room boundaries. A door stays usable at its actual position even on a short or uneven wall.
- Reuse the same parts on a second street. Preserve the stable’s tall opening, the bakery’s daylight and the White Timber House’s crossed white beams on dark planks. Retain the turf and low entrances of hillside homes.
- At ordinary play zoom the inn, stable and other houses can be distinguished in daylight and at dusk. Long views retain the roof shapes and street openings. Nearby views show depth at windows, thresholds and eaves.
- Before a town-wide claim, account for every Bree building and exposed frontage, including alleys and rear walls. Record the chosen treatment, any text-led exception and a view for each building family. Inspect gaps and repeats along a continuous walk.

## How to build it

FEAT.612 introduced façade pieces and window lighting. Today TownFacades chooses posts and gables by room side. RoomWindows independently places windows on closed sides. Both skip miniatures. These rules cannot coordinate a three-room frontage or place a window beside a door on the same side.

Plan the building perimeter once from the existing building group, side ownership, heights and openings. Follow straight runs across room edges, turn at convex and recessed corners, and reserve real entrances first. Divide the remaining length into bays between posts. Distribute short end panels at corners and keep windows clear of braces. Use the same opening for the outside frame, inside reveal and evening light. Preserve the existing roof and visibility owners. Retire the separate decorative pass wherever the shared plan takes over.

| Parts to prototype | What the first test must show |
|---|---|
| Stone footing, stepped base, threshold, corner and end stones | Contact with the sloping street without steps across the walking path |
| Timber posts, rails, braces, infill and corner returns | An unbroken run spanning the Lounge and Game Room with no doubled post at the room edge |
| Door surround, porch, recessed window, sill, shutter and lit pane | A door and window sharing a wall, clear inside and out |
| Eaves, roof planes, ridge, valley, gable, dormer and chimney | One readable roof from above and a clean cutaway underneath |
| Street lamp and painted board, fountain rim and running water | A clear meeting point with space to walk around it |

Use authored pieces for details visible in silhouette. Repeat materials along long runs at consistent scale. Keep the structure when distant trim disappears. Compare frame time and draw calls with the same route, camera and lighting before and after the trial.

## Review route

Start at 117097 and follow the road through 117089 and 117088 to 117078. Walk the [Pony route](prancing-pony-art.md), then turn east to 117081 and the stable 117613. Test reuse at the bakery 117658, the White Timber House 117705 and the alley 117620. Compare the same daylight and dusk views at gameplay zoom, a low angle and overhead. Use wet twilight last to check reflections and readability. Record separate findings for silhouette, material, lighting and navigation before expanding the kit.
