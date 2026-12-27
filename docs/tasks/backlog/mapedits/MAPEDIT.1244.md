---
id: "MAPEDIT.1244"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "15615ef2c8f13a56de7bacc267fae317"
requested_at: "2026-11-26T22:01:38Z"
landed: "0b5f16233bb8 2026-12-19"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "98eadd96-ad25-5797-8023-ee0843e66119", "Ten map edits 1227", "Tickets Verification"]
user_word: {"quote": "1 close", "day": "2026-12-27", "source": "chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-27"
---

# MAPEDIT.1244 — the door of the southern model stands like 1m in front of the house

## Request and captured context

```json
{
  "context": {
    "current_room": "17235",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17235"
  },
  "created_at": "2026-11-26T22:01:38Z",
  "description": "the door of the southern model stands like 1m in front of the house",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "15615ef2c8f13a56de7bacc267fae317",
  "rooms": [
    {
      "authored": {
        "centre": [
          185,
          -61
        ],
        "frame": "space:village-square-of-dwaling",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:village-square-of-dwaling",
        "position": [
          185,
          -61,
          0
        ]
      },
      "key": "mume:12152538",
      "map_id": "17235",
      "mmapper_cell": [
        185,
        -61,
        0
      ],
      "name": "Courtyard of the Waterside Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:01:49.944Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the double door of the southern round house still stands about a metre out in front of the house, with a gap between the door and the wall and its mat lying on the paving (17235-side-south, 17235-close, 17235-play-south)

Look at: room 17235, the southern round house and its door from the south at eye height

Pictures:
- <storage>/verify-queue/deepseek-1224/b10/MAPEDIT.1244/17235-play-south.png
- <storage>/verify-queue/deepseek-1224/b10/MAPEDIT.1244/17235-side-south.png
- <storage>/verify-queue/deepseek-1224/b10/MAPEDIT.1244/17235-overview.png
- <storage>/verify-queue/deepseek-1224/b10/MAPEDIT.1244/17235-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: at 17235 the southern round house has a tall square plank door standing proud in front of its round doorway, larger than the opening (17235-side-south, 17235-close).

## Note 2026-12-24

Re-fix on mapedit/refix-d-1224 @ 391b3f11f5: bake/edges/way_sides.py gives the legend home's way to its model house (edge.home.house), so WayObject hangs no plank leaf on the street face at 17235; the same rule reaches Maggot's Farm 3144 west (check it too). Unchecked: tests (one added), bake, pictures.

## Independent review 2026-12-25 · 391b3f11f5 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 391b3f11f5
- verdict: land
- check: test_edges_sides.py
- remaining: bake; pictures 17235, 3144 west
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1244/2026-12-27-17235-side-south.png
- <keep>/finds/after-pictures/MAPEDIT.1244/2026-12-27-3144-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1244/2026-12-27-17235-oblique.png

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

s17235, o17235: no plank door stands in front of the southern house; the door is in its wall. Looks met; waits for the user's look. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Closed by the user, 2026-12-27

> 1 close

Source: chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
