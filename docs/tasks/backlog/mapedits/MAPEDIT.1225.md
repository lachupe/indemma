---
id: "MAPEDIT.1225"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "09e867d963f842c4a315cd175b3a51c8"
requested_at: "2026-11-25T23:45:29Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 04cccf34b3db360f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1225 — make this and eastern rooms an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "99972",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99972"
  },
  "created_at": "2026-11-25T23:45:29Z",
  "description": "make this and eastern rooms an instance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "09e867d963f842c4a315cd175b3a51c8",
  "rooms": [
    {
      "authored": {
        "centre": [
          401,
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
          401,
          -77,
          7.96875
        ]
      },
      "key": "mume:14447451",
      "map_id": "99972",
      "mmapper_cell": [
        401,
        -77,
        0
      ],
      "name": "Narrow Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:45:34.558Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: the room sits in a nested rule space (narrow-tunnel-99972 inside a-lonely-hill); which rooms form the instance is unclear. Not staged.

## Spec written, not applied 2026-12-21

99972 and 99973 one instance, space:a-lonely-hill, entered east from 7285 by the hidden bush. One reading only: 99972's sole exit is east to 99973, whose words say it is not reachable except by the tunnel; its south exit is one-way out to the open grove 7268. space:narrow-tunnel-99972 rejected in its favour. Spec tools/place_by_hand/mapedit_20261221_dark_well.json on mapedit/1221-dark-well @ 2d558ef25b. NOT APPLIED: place_by_hand.py apply/check start Godot, held for the 0.3.0 release; layout_hand.json is unchanged. Owed: apply SPEC --force (it rejects a world-caves line), then check. Trial on a scratch layer with the Python layout, Godot probes stubbed: no lost line, no new warning, no other room changed. Visual acceptance: pending. Undo: drop both entries.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
