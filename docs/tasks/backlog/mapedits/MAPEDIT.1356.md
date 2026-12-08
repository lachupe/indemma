---
id: "MAPEDIT.1356"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7e61abd0538290a89fedad323affc513"
requested_at: "2026-12-02T23:46:29Z"
landed: "6892878c8527 2026-12-03"
asked_user: "2026-12-08 6892878c8527 264badb6c91c64d5 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# MAPEDIT.1356 — riding a horse does not work. i am riding this pack horse

## Request and captured context

```json
{
  "context": {
    "current_room": "3885",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3885"
  },
  "created_at": "2026-12-02T23:46:29Z",
  "description": "riding a horse does not work. i am riding this pack horse",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 202980,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3120,
        17.46,
        -428.72
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "7e61abd0538290a89fedad323affc513",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -7
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -7,
          0
        ]
      },
      "key": "mume:5444094",
      "map_id": "3885",
      "mmapper_cell": [
        221,
        -7,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:46:36.766Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): In all four pictures of room 3885 the player stands on foot on the cobbles (close, play-north, play-south) and no pack horse appears anywhere; the off-screen shot carries no live mount, so riding cannot be judged from these stills.
Missing view: Live capture in room 3885 (Market Square) while riding the pack horse: close view at play eye height from the side, the character seated on the horse's saddle in the ride pose.

## Live evidence 2026-12-03

Live test 2026-12-03 10:14-10:19 CET, Idwar online on Indemma's main of that morning through the sandbox MMapper (release build session).
NOT TESTED: Idwar has 0 gold (his equipment was confiscated at the last rent: "Your rent was two copper, but you had no money."), so no horse could be ridden. Needs money for a pack horse in Fornost, or the user. Stays at shots.


## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: in all four pictures of room 3885 Market Square (play-north, play-south, overview, close) the player stands on foot on the cobbles and no pack horse is anywhere in the square; the off-screen capture carries no mount, the same as the 2026-12-03 retake
Missing view: Live capture in room 3885 (Market Square) while riding the pack horse: close view at play eye height from the side, daylight, the character seated on the horse's saddle in the ride pose
