---
id: "MAPEDIT.1188"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cf892626ef6271b9850c19bc6bca6d0e"
requested_at: "2026-11-25T22:36:33Z"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "Ten map edits 1227", "e9966fd5-5c66-404e-ac2e-473a8f1d8e77"]
user_word: {"quote": "1 close", "day": "2026-12-27", "source": "chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-27"
---

# MAPEDIT.1188 — i guess we need terrain type "used to be a wheat field" this one is desolated. a bit of wheat, but m

## Request and captured context

```json
{
  "context": {
    "current_room": "5765",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5765"
  },
  "created_at": "2026-11-25T22:36:33Z",
  "description": "i guess we need terrain type \"used to be a wheat field\"  this one is desolated. a bit of wheat, but mostlz grass",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "cf892626ef6271b9850c19bc6bca6d0e",
  "rooms": [
    {
      "authored": {
        "centre": [
          320,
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
          320,
          -80,
          0.861497938632965
        ]
      },
      "key": "mume:16188335",
      "map_id": "5765",
      "mmapper_cell": [
        320,
        -80,
        0
      ],
      "name": "Old Farmland"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:36:39.208Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1348 (A room's hand floor and hand state are lost: three bake readers skip the hand layer), and this ticket waits for it.

## Finding 2026-12-23 (Mapedits)

Waits on FIX.1569 (the hand state of a room does not reach the ground cover). FIX.1348 named above does not exist.

## Status 2026-12-23

Looked into today; it waits on FIX.1601 (hand-given materials are lost). data row applied (state abandoned) but cover.json 5765 still weeds "patches", variant 0, basis neighbour; 5766 has whole/3. FIX.1348 named by the ticket does not exist

## 2026-12-27

Landed as FIX.1569 (694ad32b46); FIX.1601 superseded by it. Waits for a picture of 5765.

## Picture check 2026-12-27

No picture taken: room dressing is baked, so a branch picture shows the last bake. Picture after the next bake.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o5765, n5765: a few standing patches of wheat, faded furrows, weeds and ruins. Looks met; waits for the user's look. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Closed by the user, 2026-12-27

> 1 close

Source: chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
