---
id: "MAPEDIT.216"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "aa59d78bb6f54fbeb709a06690193696"
requested_at: "2026-10-31T13:41:35Z"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "64285565-0a26-4adc-8e18-fb16884710d4", "7c9c9544-631c-59f0-8b4a-404938212f80", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "Ten map edits 1227", "mapedit-216"]
stage: "in-progress"
branch: "mapedit/215-banks-1227"
worktree: "mume3d-mapedit-215-banks-1227"
stage_note: "round the banks in the bake, map-wide"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-mapedit-215-banks-1227", "branch": "mapedit/215-banks-1227", "started": "2026-12-27T20:43:18Z"}
---

# MAPEDIT.216 — Iron Bridge #238 (exits north, south, down; over the River Lhun, west of A Bend in the Tributary #90

## Request and captured context

```json
{
  "context": {
    "current_room": "238",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "238"
  },
  "created_at": "2026-10-31T13:41:35Z",
  "description": "Iron Bridge #238 (exits north, south, down; over the River Lhun, west of A Bend in the Tributary #900).\n1. The same senseless depressions as at #900: pits with steep faceted walls in the banks on the left (west) side of the bridge, and also at the south abutment. Group with acf54fb71dda4a529f4ab0d1299ff2eb and the water tickets.\n2. Boulders right on the road: a huge rock cluster sits on the bridge's north end and almost blocks the path; more boulders lie beside the trail to the east. Why does rock scatter land on roads and bridge decks? Rule: no boulders or rock props on a way (road, trail, bridge deck, exit path); keep them clear of the walk line. Probably systemic; check the prop placer's exclusion of ways.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "aa59d78bb6f54fbeb709a06690193696",
  "rooms": [
    {
      "authored": {
        "centre": [
          64.0,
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
          64.0,
          -60.0,
          0.0
        ]
      },
      "key": "mume:10991805",
      "map_id": "238",
      "mmapper_cell": [
        64,
        -60,
        0
      ],
      "name": "Iron Bridge"
    },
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

Part 1 (pits) routed to the water track (BAKE.5). Part 2 (boulders on the road) is FEAT.169.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.246/FEAT.169; stays open until that fix lands.

Audit 2026-12-17: still open because its routed fix FIX.246 is superseded (by FEAT.272) and part 2 (boulders on the road) is FEAT.169, still open.

## Audit 2026-12-20

Moved misfiled `owner: FIX.246` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.295 covers it; this place is in its note of 2026-12-21.

One part belongs to FEAT.169; see its note of 2026-12-21.

## Session 2026-12-23

Part 1 (pits): today's data shows no dry hole in 238's own cell or west of it (proven from height and water data, not seen in a picture); the only one near is the slot at 901's south edge, fixed in claude/mapedit-215-34339c @ d0da6e2630 (MAPEDIT.215, not proven by a bake). Banks at the deck ends still stand about 1.8 over the water. Part 2 (boulders on the road and deck): NOT done, FEAT.169 (not started) owns it; not checked in today's data. Views: iron-bridge-238:238:orbit:270:0.8:26, iron-bridge-238-north:238:orbit:0:0.8:22

## 2026-12-27

Boulders: FEAT.169, closed by the user 2026-12-25. Pits: as MAPEDIT.215. Waits for a picture.

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). No boulder on the Iron Bridge deck or its approaches. Water corners as in 215; recheck after the FIX.295 bake.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o238, n238: no boulder on the deck; NOT met: dark triangular notches and square steps in the bank west of the bridge. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Cause of the notches, 2026-12-27

Proven from the picture of 901 and the baked heights: no pit in the ground. The river's shader cut the water where a smoothly blended ground height rose over it, while the ground is drawn as triangles that dip lower at a bank's corner, so a dry dark notch showed. Fix without a bake: mapedit/215-banks-1227 @ 975054c489 (pictures and review pending). The straight runs of the bank are FIX.295's intended hold near a bridge; not changed here.

## Note 2026-12-27

Pictures of 900, 901 and 238 with the branch mapedit/215-banks-1227 @ 975054c489 (the water's edge now follows the land as drawn): the dark pits at 901 shrink, but the water's rounded corners become hard right angles, because the land's own edge goes in square steps there. Not handed over. The square steps are in the baked land, near bridges where the bend of a channel is held still (FIX.295); rounding them is work in the bake's planes step.

## Note 2026-12-27

The user, 2026-12-27, asked whether to round the banks in the bake as its own job, map-wide, with trial bakes: "better yes".
