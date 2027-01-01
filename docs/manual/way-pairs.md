---
status: current
checked: 2027-01-01
---
# Catalogue vertical openings

From the repository root, inspect the connections touching one or more rooms.

```sh
python3 -m tools.way_pairs --room 17716 --room 118092
```

Omit the filters for every vertical edge. Use `--world PATH` to read a complete staged world. The command writes JSON to standard output. It does not run Godot or start a bake. Use the same map and shape tables as the bake under review.

## How to read a pair

- `key` retains the edge order. `ends.up` and `ends.down` identify directions within their own rooms regardless of that order. A missing or mismatched end is reported explicitly. A nonreciprocal connection may have just one end.
- `hidden` combines hidden and secret evidence from the edge census. It does not expose a character's discovery state. The report can contain spoilers.
- `room_cells` gives west, south, width and depth in cells. `frame` is empty on the world grid. `local_at`, `local_size` and `support_local` retain the fitting record. `reach` is the fitting's rise where available. Two rooms on the same storey can still have different standing heights.
- `anchor`, `mouth` and `arrival` are plan points in east and north order. The room dimensions stretch the anchor. The fitting scale applies to offsets. Null means the record lacks that measurement. No runtime fallback is simulated.
- `owns_prop` names a prop drawn by the fitting itself. A public ladder can claim a single generated ladder when both use the same passage in the room description and agree on the corner. The game then draws one ladder. Hand placements, hidden exits and ambiguous matches keep their props.
- `piece` and `reservation` are the stored footprint and opening bounds in west, south, east and north order. An arrow alone may have a floor opening even when it has no piece.
- `nominal` evaluates the current shared shape rules before the reservation margin. The ceiling follows the up footprint. The floor uses the down cut, including any door restriction. `local_size` is width and depth before rotation. `plan_bounds` encloses the turned shape, including a round cut. `base_hatch_bounds` gives the down door's initial envelope before any runtime rim adjustment. For a door on the way up, `upper_lid_rule` is the local hatch specification. Final leaves, coverings, cave cuts, terrain, collision and sightlines need a Godot check.
- `comparison` gives signed spans along east and north. A negative span measures a gap. Zero means the bounds touch. The screen compares the stored reservations, with nominal spans alongside when available. It skips unrelated frames, ground routes, absent geometry and ambiguous links. Even separated reservations can describe a deliberate traverse. Overlap alone cannot prove clearance or a good approach.

To compare two designs, inspect both mouths and arrivals, confirm support and evidence at each end, then compare the openings. Keep actor scale and camera identical in the corresponding views.

## Read the vertical section

`section.status` says which measurements apply. The report measures public ladders and straight stairs with a linked upper end, a measured pair rise, coincident anchors, matching frames, scale and room rectangles, and cardinal facings. Straight stairs also need matching headings. A secret, door or unknown cover goes to separate review. An unmeasured section makes no claim about clearance.

- `footprint_world` and `floor_cut_world` give width and depth along the fitting axes. Both apply the room scale to the shared shape rules. The lower footprint can exceed the upper floor cut. The reservation margin belongs to neither measurement.
- `rise_local` divides the recorded world rise by the room scale. On stairs, `nominal` uses the full footprint depth. `to_lip` measures from the foot to the upper cut's front edge. The two local axes point in opposite directions, so the upper edge changes sign in the lower frame. Each option gives the horizontal run in world units, rise divided by run, and pitch in degrees. These compare possible profiles. Inspect the selected mesh in Godot to see where it ends.
- `straight_arrival` checks the segment from the upper mouth to its recorded arrival against the interior of the upper floor cut. It gives the length inside in world units. Touching an edge alone counts as zero. A missing point leaves the check null. A crossing flags a possible shortcut across the opening. The actual path can follow other points, and the final standing spot can move around props. A clear line still needs room for the figure and rails.
