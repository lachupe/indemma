---
id: "MAPEDIT.1070"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "64ed9f52452089660e8931c1ba086b6b"
requested_at: "2026-11-19T01:03:45Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 08e7eb09a65a5c7f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1070 — this area shoud fit well into the world, i mean from here to there E E S S S, all rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "107275",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107275"
  },
  "created_at": "2026-11-19T01:03:45Z",
  "description": "this area shoud fit well into the world, i mean from here to there E E S S S, all rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "64ed9f52452089660e8931c1ba086b6b",
  "rooms": [
    {
      "authored": {
        "centre": [
          570,
          -76
        ],
        "frame": "space:secret-clearing",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:secret-clearing",
        "position": [
          570,
          -76,
          0
        ]
      },
      "key": "mume:14360760",
      "map_id": "107275",
      "mmapper_cell": [
        570,
        -76,
        0
      ],
      "name": "The Dark Forest Hillside"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:03:50.645Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Not done.

Left 2026-11-19: needs a hand-layer edit: putting the secret clearing (space:secret-clearing: 107275 E E S S S and the rest) into the world means turning the space down, and that leaves MAPEDIT.63 item 4's four local lines in its frame stale (108657, 108658, 111069, 111070, spec mapedit63-mirkwood), which counts as lost. The tool cannot take another spec's lines out, and layout_hand.json is not edited by hand in this pack. Plan once the coordinator takes those lines out: secret-clearing state rejected; 108657 at (571,-77) and 108658 at (570,-77) in the world; the two tunnels 111069/111070 a small instance entered south from 108657 (their storey under it). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still outside. it does fit

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
