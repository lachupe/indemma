---
id: "MAPEDIT.641"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "815f6c51b3a5701e601f07721f782ed1"
requested_at: "2026-11-13T20:20:52Z"
closed: "2026-12-18"
---

# MAPEDIT.641 — east here looks way too traversible, no exit

## Request and captured context

```json
{
  "context": {
    "current_room": "117289",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117289"
  },
  "created_at": "2026-11-13T20:20:52Z",
  "description": "east here looks way too traversible, no exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "815f6c51b3a5701e601f07721f782ed1",
  "rooms": [
    {
      "authored": {
        "centre": [
          221.0,
          -59.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          221.0,
          -59.0,
          1.62024462223053
        ]
      },
      "key": "mume:1402013",
      "map_id": "117289",
      "mmapper_cell": [
        221,
        -59,
        0
      ],
      "name": "Bend in a Narrow Track"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496): looked at with FIX.496's census, not proven in its class. 117289 east (117283:west|117289:east): reeds the words name, with brambles measures closed on the bake's own pieces in the release land of 2026-11-14, before the fix and after it (no gap of 0.9 units where nothing 1.0 tall stands, counting a wall's stacked courses). The FIX.496 rule (taller fillers, ruin heaps over 1.0) also applies here. Look again after the next release bake: if it still reads open, say what is seen there (a missing wall piece in the client, a stretch that reads low), and it gets its own ticket.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1809.json):

> East is covered, north should get a better side

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o641): east closed (as the user said); north 117287:south|117289:north carries only 4 filler rocks (x 3539-3543, 2.3 tall) on part of the side, the rest left to the land: reads open on the picture. Needs its own side kind (a hand line) or the land face; not fixed here. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Walls worker round 3, 2026-11-22

Fix on fix/miniature-walls: hand line mapedit641-narrow-track-north (data/overlays/sides_hand.json, kind thorns: dense thickets) on 117289 north, from its words "Dense thickets at the edge of a steep slope" and 117287's "the upward slope becomes too steep for travel". Undo: delete the line. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East of 117289 is covered, but the north side is a bare flat-faced earth block with no texture or rock detail, not a better side.

Look at: 117289-side-north

Pictures:
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-play-east.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-play-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-side-east.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-side-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-overview.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.641/117289-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

117289 north is a ridge body's side: bodies never read hand lines. Fix: a hand line decides over a land body (side_compose.py). Offline: the side is now the hand's thorns (15 thickets, 5 tufts), but a 2.9-unit stretch on the steep face still holds none (thickets cannot stand on it, T1 footing); the land's face shows there. Partly fixed. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North still shows the bare flat-faced earth block with no texture or rock (left of the thorns), and east reads as low bushes and grass, walkable.

Look at: 117289-side-north (left), 117289-side-east

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-play-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-play-north.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-side-east.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-side-north.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.641/117289-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Needs verification 2026-12-11 (mapedit close pass)

Room 117289 Bend in a Narrow Track: a hand side line for the north (data/overlays/sides_hand.json, 117289 north) is on main after the verifier's two failures of 2026-11-22 (bare flat-faced earth block north). East is also named: check that it reads closed. Take pictures of 117289 looking north and east.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 117289 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer 98f3ec6cc939, 2026-12-17 23:04):

> Its okayish, close
