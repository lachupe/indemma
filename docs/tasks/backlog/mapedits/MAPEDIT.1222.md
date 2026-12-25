---
id: "MAPEDIT.1222"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8eaaa6794ed2ac8d0fa40edf938fed9c"
requested_at: "2026-11-25T23:37:52Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 180982a655ffd60e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1222 — we got to replace this bedrolls with better models

## Request and captured context

```json
{
  "context": {
    "current_room": "109647",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109647"
  },
  "created_at": "2026-11-25T23:37:52Z",
  "description": "we got to replace this bedrolls with better models",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "8eaaa6794ed2ac8d0fa40edf938fed9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          355,
          -24
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          355,
          -24,
          0
        ]
      },
      "key": "mume:3073074",
      "map_id": "109647",
      "mmapper_cell": [
        355,
        -24,
        0
      ],
      "name": "Stark Dwelling"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:37:57.725Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Model plan (2026-12-11)

- Thing: `prop:troll-sleeping-pile (installed 2026-12-01, a troll sleeping pile of straw, leaves and matted furs)`
- Classification: READY
- Place: map room 109647 Stark Dwelling (the Trollshaws), three tall piles of grass, leaves and animal furs
- Culture: trollish / primitive cave-dwellers (the Trollshaws)
- Tone: stark, bare, rough, grim
- Existing models checked: assets.py find sleeping, bed, fur: troll-sleeping-pile (109530 "crude sleeping piles of straw and fur"), orc_pallet, next_hut_sleeping_bed_furs; today bedroll.glb (nature kit survival pack) is drawn
- Verdict: READY: place the troll sleeping pile instead of the survival bedroll, three times; no new model.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
