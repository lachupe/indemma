---
id: "MAPEDIT.744"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d674f3114563bab29cb8f5182311b3f5"
requested_at: "2026-11-14T16:18:39Z"
closed: "2026-12-18"
---

# MAPEDIT.744 — exit south is not blocked. RESEARCH WHY

## Request and captured context

```json
{
  "context": {
    "current_room": "5427",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5427"
  },
  "created_at": "2026-11-14T16:18:39Z",
  "description": "exit south is not blocked. RESEARCH WHY",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d674f3114563bab29cb8f5182311b3f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          295,
          -88
        ],
        "frame": "space:the-stoor-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-stoor-village",
        "position": [
          295,
          -88,
          0
        ]
      },
      "key": "mume:7873421",
      "map_id": "5427",
      "mmapper_cell": [
        295,
        -88,
        0
      ],
      "name": "Gate to the Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:18:44.386Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 5427's south is a ruin wall from end to end (o744). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

## Needs verification 2026-12-11 (mapedit close pass)

Room 5427 Gate to the Valley, south side: the walls worker's look of 2026-11-22 on main found a ruin wall from end to end. Take a picture of 5427 looking south.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 5427 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer ee78da160de8, 2026-12-17 23:06):

> its ok, close
