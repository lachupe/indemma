---
id: "MAPEDIT.215"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "acf54fb71dda4a529f4ab0d1299ff2eb"
requested_at: "2026-10-31T13:40:46Z"
stage: "in-progress"
branch: "mapedit/ten-1227"
worktree: "mume3d"
stage_note: "picture on the nb3 bake first, then the fix if it still fails"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d", "branch": "mapedit/ten-1227", "started": "2026-12-27T18:21:57Z"}
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "64285565-0a26-4adc-8e18-fb16884710d4", "7c9c9544-631c-59f0-8b4a-404938212f80", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "Ten map edits 1227", "mapedit-215"]
review: {"reviewer": "independent Sonnet review, fresh context", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "975054c489", "verdict": "land", "check": ["test_land_shader.py"], "remaining": "pictures of 900 and 901; the straight banks near the bridges are FIX.295's rule", "source": "<storage>/mapedits-1227/ten/review-215-2112b.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
---

# MAPEDIT.215 — A Bend in the Tributary #900 (exits south, west; heavy iron bridge over a small delta to the west). 

## Request and captured context

```json
{
  "context": {
    "current_room": "900",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "900"
  },
  "created_at": "2026-10-31T13:40:46Z",
  "description": "A Bend in the Tributary #900 (exits south, west; heavy iron bridge over a small delta to the west). 1. A depression at the left (west/south-west) corner of the river makes no sense: the ground dips into a pit with steep faceted walls beside the water. 2. A square blue corner of the river (hard right-angle water edge) adds to it. Water and bank follow the room grid instead of a natural bend. Description: the tributary bends west and south; banks too steep to leave the stream. So: a steep but smooth bank curving with the bend, no pits, no square corners. Part of the systemic water-handling problems; see the research note in chat.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "acf54fb71dda4a529f4ab0d1299ff2eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          65.0,
          -60.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          65.0,
          -60.0,
          0.0
        ]
      },
      "key": "900",
      "map_id": "900",
      "mmapper_cell": [
        65,
        -60,
        0
      ],
      "name": "A Bend in the Tributary"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Routed to the water track (BAKE.5, FIX.246): the pit and the square water corner are one class of bank bug, fixed at its source.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.246 (open); stays open until that fix lands.

Audit 2026-12-17: still open because its routed fix FIX.246 is itself superseded (2026-12-11, by FEAT.272); the pit and square water corner at #900 have no picture on record since.

## Audit 2026-12-20

Moved misfiled `owner: FIX.246` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.295 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Pit: still in today's baked data, a dry slot at the south edge of 901's cell (bed -1.84, water level 0; proven). Cause (read in code): the planes stage cuts the water room's bed on its cell, water.bin's rounded shape leaves the row dry, and the bank rule (LEVEE_MOST) takes it for a real drop. Fixed: fill_dry_slots() in bake/water/water_bake.py, unit test DrySlots (not proven by a bake); branch claude/mapedit-215-34339c @ d0da6e2630. Wakes bake step 5 and after. Square blue corner: NOT fixed, the water between 900 and 964 is still a straight band with right angles (proven in data); that is FIX.295 (open). Views: tributary-900:900:orbit:0:0.9:24, pit-901:901:orbit:180:0.9:20

## 2026-12-27

Pit: fixed on main by 179930a9db (a door holds its threshold alone). Square water corner: FIX.295, landed 2026-12-26, waits for its bake from step 5 and picture. The narrow dry-slot fill of d0da6e2630 was dropped on purpose (63a2c945cd).

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). No slope pit seen at 900; small dark notches remain at the water's corners and the water edge is still square. Recheck after the FIX.295 bake from step 5.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o900, o901: NOT met: banks still run in straight lines with square steps, dark triangular notches at the bank corners of 901. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Cause of the notches, 2026-12-27

Proven from the picture of 901 and the baked heights: no pit in the ground. The river's shader cut the water where a smoothly blended ground height rose over it, while the ground is drawn as triangles that dip lower at a bank's corner, so a dry dark notch showed. Fix without a bake: mapedit/215-banks-1227 @ 975054c489 (pictures and review pending). The straight runs of the bank are FIX.295's intended hold near a bridge; not changed here.

## Independent review 2026-12-27 · 975054c489 · independent Sonnet review, fresh context

- reviewer: independent Sonnet review, fresh context
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 975054c489
- verdict: land
- check: test_land_shader.py
- remaining: pictures of 900 and 901; the straight banks near the bridges are FIX.295's rule
- source: <storage>/mapedits-1227/ten/review-215-2112b.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Note 2026-12-27

Pictures of 900, 901 and 238 with the branch mapedit/215-banks-1227 @ 975054c489 (the water's edge now follows the land as drawn): the dark pits at 901 shrink, but the water's rounded corners become hard right angles, because the land's own edge goes in square steps there. Not handed over. The square steps are in the baked land, near bridges where the bend of a channel is held still (FIX.295); rounding them is work in the bake's planes step.

## Note 2026-12-27

The user, 2026-12-27, asked whether to round the banks in the bake as its own job, map-wide, with trial bakes: "better yes".
