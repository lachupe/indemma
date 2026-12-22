# Dwarven stair: rail and winding form (FEAT.729, proposal)

Status: proposal of 22 December 2026. Nothing here is built. The straight stair is laid from step, cheek and newel; the user sees it first.

The measures follow from the ways as they stand and the parts that exist. Counted on the bake of 21 December, finished rooms in the dwarven kits: 116 ends of straight stone stairs, 64 of winding ones.

## 1. Rail

The words ask for one here and there: Moria 37256 has stairs "capped by a wide hand rail". The cheek is a low wall, 0.5 m over the treads. A figure's hand is at 0.8 to 0.9 m.

| Part (slot) | Measure in metres | Triangles, at most | What it is |
|---|---|---|---|
| `rail` | 1.0 long, 0.24 wide, 0.16 high | 80 | A broad stone coping with a rounded top, laid along the climb like the cheek |
| `rail_post` | 0.20 x 0.20, 0.45 high | 90 | A squat post on the cheek, one to a metre, its foot cut to the slope |
| `rail_end` | 0.36 x 0.36 x 0.30 | 120 | A carved block where the rail meets the newel |

- Rail's top 0.95 over the treads. It stands on the cheek, so the clear width of 1.16 m stays.
- Only where the room's words name a rail or a balustrade, or the hall is a grand one. A plain stair keeps its low cheek.
- It ends below the ceiling as the cheek does. The last 1.2 m of climb have no rail in today's footprints.
- Change: three parts in `tools/blender/dwarven_stairs.py`, a row in `dwarven_stairs.json`, one function in `kit_stair.gd`. No bake.

## 2. Winding form

Today a winding stair of stone is one spiral model for every people. Its footprint is 3.2 x 3.2, its outer radius 1.5, one full turn of 18 steps.

| Part (slot) | Measure in metres | Triangles, at most | What it is |
|---|---|---|---|
| `wedge` | 20 degrees, radius 0.25 to 1.5, 0.26 high | 110 | One step cut as a wedge, its nose worn hollow, its narrow end a ring of the column |
| `drum` | radius 0.27, 0.26 high | 60 | The column's stone at each step, with one band of knotwork every fourth |
| `drum_foot`, `drum_head` | radius 0.36, 0.30 high | 120 each | Foot and head of the column |

- 18 wedges for a climb of 4.6 m: 0.256 a step, as today. The figures walk a circle of radius 0.9, which stays.
- Built this way it takes about 3,400 triangles. The spiral model stays for every other people.
- No outer wall: the rooms' walls or the well close it.
- Change: four parts, a second list of parts in the table, the same rule as for the straight stair. No bake.

## Order

1. A picture of the straight stair in the Blue Mountains (18058) and in Moria.
2. The winding form, since it touches more rooms than the rail.
3. The rail, first in 37256.

## What a wider stair would need

"Grand" and "broad" stairs (18058, 34065) stay 1.8 m wide here. A wider one changes the way's footprint, its opening and the walk, so it needs a flight in the way's record and a bake. That is FEAT.451's matter, not a drawing.
