---
id: "MAPEDIT.1052"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4bb26e75d4b4f81f2e829c46c73fee87"
requested_at: "2026-11-19T00:14:46Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1052 — likely can be an instance too

## Request and captured context

```json
{
  "context": {
    "current_room": "108895",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108895"
  },
  "created_at": "2026-11-19T00:14:46Z",
  "description": "likely can be an instance too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4bb26e75d4b4f81f2e829c46c73fee87",
  "rooms": [
    {
      "authored": {
        "centre": [
          519,
          -80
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
          519,
          -80,
          2.98743200302124
        ]
      },
      "key": "mume:15709631",
      "map_id": "108895",
      "mmapper_cell": [
        521,
        -74,
        0
      ],
      "name": "A Tunnel under the Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:14:52.192Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Not done.

Left 2026-11-19: needs a hand-layer edit: making 108895 an instance leaves MAPEDIT.63's world position line for it (519,-80, spec mapedit63-mirkwood) stale, which counts as lost. The place_by_hand tool cannot take another spec's line out (a dropped line is put back), and layout_hand.json is not edited by hand in this pack. Once the coordinator takes the line out by hand, the instance is space {rooms [108895], display instance, icon cave, front 106628 east}. Visual acceptance: pending.

## Reopened 2026-12-02 (FIX.791 step 7)

Its last outcome said "Not done.", yet it was closed as done. A ticket that was not done stays open.

## Status 2026-12-23

Checked in the baked data of today: it looks met. space:a-tunnel-under-the-forest-108895 is a portal instance, front 106433 west Owed: a picture after the next bake (guard tests/test_specs_apply.py).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
