---
id: "MAPEDIT.1132"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "952e2fc84da1b5ddf5ce53826e3aff19"
requested_at: "2026-11-20T00:58:17Z"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
landed: "1f09259e0763 2026-12-28"
landed_work: "b3bb09b5544b"
review: {"reviewer": "Review 1132 game half", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "da22b6734232", "verdict": "land", "check": ["door_leaf_fit_smoke", "test_edges_sides.py"], "source": "<storage>/mapedits-1227/ten/review-1132-client.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80", "landed": "1f09259e0763 2026-12-28"}
user_word: {"quote": "Waiting on you: may 530, 1132 and 1535 be closed? Yes", "day": "2026-12-29", "source": "chat with the session Ten map edits 1227", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-29"
---

# MAPEDIT.1132 — this white boulder does NOT look like an exit

## Request and captured context

```json
{
  "context": {
    "current_room": "108901",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108901"
  },
  "created_at": "2026-11-20T00:58:17Z",
  "description": "this white boulder does NOT look like an exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "952e2fc84da1b5ddf5ce53826e3aff19",
  "rooms": [
    {
      "authored": {
        "centre": [
          520,
          -79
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
          520,
          -79,
          2.2291100025177
        ]
      },
      "key": "mume:12528053",
      "map_id": "108901",
      "mmapper_cell": [
        522,
        -73,
        0
      ],
      "name": "Ravaged Mirkwood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:58:22.975Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): white rocks block an exit / do not read as one: the class is FIX.568; fixed with it.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the white boulder is the leaf of the hidden door north (data/door_reads.json: "a vine- and moss-covered round boulder", door_leaf_dispatch.gd 'boulder'), not one of FIX.568's white rocks; it should read as the way (mossy, a tunnel behind) and roll aside when the door opens: a door-leaf code fix, needs a FIX ticket (with MAPEDIT.1133).

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1351 (A round-boulder door rolls only a little, stays in its gap, and is a pale plain stone), and this ticket waits for it.

One part belongs to FIX.794; see its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on FIX.1351 (a round-boulder door). NOT fixed: 108901 N leaf is kind boulder, look rock, cover rocks; no mossy/vine look

## Independent review 2026-12-28 · a89dbf546441 · Review 1132 and 315

- reviewer: Review 1132 and 315
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: a89dbf546441
- verdict: land
- check: test_edges_sides.py
- remaining: the client half (mapedit/1132-1227) hangs the moss and vines; it waits for its picture
- source: <storage>/mapedits-1227/ten/review-1132-315.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Independent review 2026-12-28 · da22b6734232 · Review 1132 game half

- reviewer: Review 1132 game half
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: da22b6734232
- verdict: land
- check: door_leaf_fit_smoke, test_edges_sides.py
- source: <storage>/mapedits-1227/ten/review-1132-client.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Picture check 2026-12-29

Picture check on main 7faf72b0cd, 2026-12-29: the exit is now a rounded boulder hung with vines against a rock face, with its name over it; the white boulder is gone. Waits for the user's look.

## Closed by the user, 2026-12-29

> Waiting on you: may 530, 1132 and 1535 be closed? Yes

Source: chat with the session Ten map edits 1227. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
