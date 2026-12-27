---
id: "MAPEDIT.1062"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a0ab8967cacdaa8fdcbaabb8504b5a8"
requested_at: "2026-11-19T00:35:45Z"
implementers: ["13927d6c-bc79-4fc5-b259-a0a893c88531", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "Ten map edits 1227"]
user_word: {"quote": "1 close", "day": "2026-12-27", "source": "chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-27"
---

# MAPEDIT.1062 — west is not covered anyhow. there is just this ancienttrees exit and the rest is open

## Request and captured context

```json
{
  "context": {
    "current_room": "106078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106078"
  },
  "created_at": "2026-11-19T00:35:45Z",
  "description": "west is not covered anyhow. there is just this ancienttrees exit and the rest is open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a0ab8967cacdaa8fdcbaabb8504b5a8",
  "rooms": [
    {
      "authored": {
        "centre": [
          534.75,
          -83
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          535,
          -83,
          2.0142662525177
        ]
      },
      "key": "mume:10407991",
      "map_id": "106078",
      "mmapper_cell": [
        535,
        -83,
        0
      ],
      "name": "Primeval Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:35:50.581Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Not done: Primeval Forest 106078's west side holds its hidden door to Dreary Woods 123119 (the ancient trees), so tools/side_kinds.py takes no hand line there (a line covers closed sides only).

Left 2026-11-19: needs code: the rest of a side that has a door is drawn open; it should be closed with the side's kind beside the doorway. That is the open-sides track, FIX.375. Visual acceptance: pending.

## Reopened 2026-12-02 (FIX.791 step 7)

Its last outcome said "Not done: ...", yet it was closed as done. A ticket that was not done stays open.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on FIX.375: it does not cover this place yet. NOT fixed: 106078 W side pieces 95% at 1.0 but only 25% at 1.7, widest gap 10.6 (before 78%/40%). Way-object hedgerow cover (unfound only) is not in this count

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). West of 106078 shows hedges, trees and a log barrier; the side view is very dark.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

w106078, o106078: thicket, trees and a log barrier close the west beside the ancienttrees way. Measured 94.5% covered at the room's eye height (1.2 over the floor, room scale 0.7071); the only gap is the 0.88 doorway. The earlier 25% was measured at 1.7. Looks met; waits for the user's look. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Closed by the user, 2026-12-27

> 1 close

Source: chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
