---
id: "MAPEDIT.1063"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit orphans"
request_id: "85c7504fd6add3495bfcf90753131fbe"
requested_at: "2026-11-19T00:38:04Z"
stage: "in-progress"
branch: "claude/mapedit-orphans-1227-abd506"
worktree: "mapedit-orphans-1227-abd506"
assignment: {"session": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "name": "Mapedit orphans", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-orphans-1227-abd506", "branch": "claude/mapedit-orphans-1227-abd506", "started": "2026-12-26T23:30:02Z"}
implementers: ["13927d6c-bc79-4fc5-b259-a0a893c88531", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits"]
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["test_side_rim.py"], "remaining": "The north door leaf to 107779 is missing.", "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e"}
---

# MAPEDIT.1063 — totally missing the door and blocked exit here. rocks are not representing enough

## Request and captured context

```json
{
  "context": {
    "current_room": "107778",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107778"
  },
  "created_at": "2026-11-19T00:38:04Z",
  "description": "totally missing the door and blocked exit here. rocks are not representing enough",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "85c7504fd6add3495bfcf90753131fbe",
  "rooms": [
    {
      "authored": {
        "centre": [
          542,
          -77
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          542,
          -77,
          3.86379075050354
        ]
      },
      "key": "mume:4156831",
      "map_id": "107778",
      "mmapper_cell": [
        542,
        -77,
        0
      ],
      "name": "Rocky Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:38:10.255Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Rocky Hills 107778's closed west side ("The view to the west is blocked by a steeply ascending hillside ... the rock wall") is a hand side line of kind cliff (data/overlays/sides_hand.json, line mapedit1063-rocky-hills-west). Undo: drop that line.

Left 2026-11-19: needs code: its north door to Steep Hillside 107779 is not drawn, a matter for the doors and sides drawing (FIX.375 track). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still the same

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1350 (A side closed by a drop looks open from above: give its rim a standing course), and this ticket waits for it.

## Status 2026-12-23

Looked into today; it waits on FIX.1350: it does not cover this place yet. NOT fixed as claimed: 107778 W rim course covers only half the line (50% at 1.0, gap 8; 13 pieces, all on one half). FIX.1350 offline said 100%. North door leaf 1.2x2.2 boulder in a cliff course

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). North of 107778 still has no door leaf to 107779. The covered west side waits for the bake.

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_side_rim.py
- remaining: The north door leaf to 107779 is missing.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Handed to the coordinator 2026-12-27

Its work is on claude/mapedit-orphans-1227-abd506 at ba7ff617707a34f188d30e357562076b5b1240c7, sent with PLEASE LAND (message 898010e3ea45). No Fixes trailer; after landing, what the review record names as remaining is still open.
