---
id: "MAPEDIT.1214"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2edbfacbf2c937efc99c67d216592500"
requested_at: "2026-11-25T23:28:00Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 950c0d036419d0f3 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1214 — and place this one above down exit too, or rather U N of the down exit

## Request and captured context

```json
{
  "context": {
    "current_room": "109757",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109757"
  },
  "created_at": "2026-11-25T23:28:00Z",
  "description": "and place this one above down exit too, or rather U N of the down exit",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "2edbfacbf2c937efc99c67d216592500",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -15
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          357,
          -15,
          -4
        ]
      },
      "key": "mume:5483806",
      "map_id": "109757",
      "mmapper_cell": [
        362,
        -11,
        0
      ],
      "name": "Precipitous Slope"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:28:06.063Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: the component is 24 rooms with a second vertical way; layout work. Not staged.

Track: FEAT.272 (ways up and down, 2026-11-29)


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Grown past a map-edit batch: the Trollshaws space (space:the-trollshaws, 170 rooms) has 18 ways up or down whose rooms stand 4-9 cells apart (geo query space, 2026-12-01: e.g. 109757 down to 109755 offset (4,2), 109828 down to 109832 (9,7), 109835 down to 109834 (8,5), 109780 up to 109786 (8,1)); the relax solver measures compass ways only and leaves them. One job: lay the troll caves out storey by storey so every up/down pair stacks (MAPEDIT.1213, 1214, 1221 with it). Not staged.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
