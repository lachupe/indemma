---
id: "MAPEDIT.1050"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b52bbf58fa5190d5bdb895d4f37f36a"
requested_at: "2026-11-19T00:14:29Z"
closed: "2026-11-20"
---

# MAPEDIT.1050 — actually also a tunnel, place this tunnel like cave icon between the rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "109056",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109056"
  },
  "created_at": "2026-11-19T00:14:29Z",
  "description": "actually also a tunnel, place this tunnel like cave icon between the rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b52bbf58fa5190d5bdb895d4f37f36a",
  "rooms": [
    {
      "authored": {
        "centre": [
          522,
          -72
        ],
        "frame": "space:a-tunnel-under-the-forest",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-tunnel-under-the-forest",
        "position": [
          522,
          -72,
          0
        ]
      },
      "key": "mume:11417229",
      "map_id": "109056",
      "mmapper_cell": [
        522,
        -72,
        0
      ],
      "name": "A Tunnel under the Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:14:34.683Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): A Tunnel under the Forest 109056 (MAPEDIT.63's instance under the Old Forest Road, kept) shows a cave icon at both its mouths: south from Spidery Grove 106290 (the main way) and north from Ravaged Mirkwood 108901, where MAPEDIT.63 had said look none. The road row between the two rooms is taken, so the icons stand at the two mouths and not between them. Spec hand_20261119_mirkwood_west.json (applied with --force: it takes over MAPEDIT.63's entry of this space and keeps its fields). Undo: drop the a-tunnel-under-the-forest line (MAPEDIT.63's entry comes back with the next mapedit63 apply).

Left 2026-11-19: needs a model: the same two-mouthed tunnel icon as MAPEDIT.1046. Visual acceptance: pending.
