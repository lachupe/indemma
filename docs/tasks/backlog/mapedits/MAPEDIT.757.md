---
id: "MAPEDIT.757"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "64ceaff15a5b86e9c432b65d81bb7f74"
requested_at: "2026-11-14T17:01:33Z"
closed: "2026-12-12"
---

# MAPEDIT.757 — the last bridge icon is a bit too wide. i mean in X axis. it takes like 2 rooms. Its western part is

## Request and captured context

```json
{
  "context": {
    "current_room": "5549",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5549"
  },
  "created_at": "2026-11-14T17:01:33Z",
  "description": "the last bridge icon is a bit too wide. i mean in X axis. it takes like 2 rooms. Its western part is probably ok, but eastern part goes at least half way in into the eastern room and then there is a drop down from the bridge to the trail. Like 1m drop",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "64ceaff15a5b86e9c432b65d81bb7f74",
  "rooms": [
    {
      "authored": {
        "centre": [
          319,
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
          319,
          -77,
          0.96721738576889
        ]
      },
      "key": "mume:15642136",
      "map_id": "5549",
      "mmapper_cell": [
        319,
        -77,
        0
      ],
      "name": "The Last Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T17:01:39.043Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): main already does it: MAPEDIT.1147 (the user, 2026-11-22) drew the Last Bridge 5549 by its own model at 0.85 (23.2 m, its ends 3.6 m into 5548 and 5550; data/props/bridges.json model_scale, model_yaw 5), and HS.696 holds the east bank Junction to an Inn 5550 level with the deck, so the 1 m drop to the trail is gone. Staged shots for the verifier's look.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main, evidence in the record (map-edit worker 2026-12-01)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
