---
id: "MAPEDIT.159"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.159"
owner: "unassigned"
request_id: "9bad1d2a7ec0854736bc210607a62f9f"
requested_at: "2026-10-28T21:46:09Z"
closed: "2026-11-02"
---

# MAPEDIT.159 — Why is this room using stair with ruined look? This is a fully normal dwarven city, alive and kickin

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-10-28T21:46:09Z",
  "description": "Why is this room using stair with ruined look? This is a fully normal dwarven city, alive and kicking",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9bad1d2a7ec0854736bc210607a62f9f",
  "rooms": [
    {
      "authored": {
        "centre": [
          26.0,
          -39.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          26.0,
          -39.0,
          -2.0
        ]
      },
      "key": "fp:2ba7e8170ee3",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: Kizdin Crafts, map id 1, key fp:2ba7e8170ee3, cell (26,-35,0); member of space:the-dwarven-halls-of-the-blue-mountains (instance, front mume:9349375 west).
Reading: the user's words say the room is drawn with the ruined stair look; a living dwarven city has no ruin. This is a look (props/kit) choice, not a membership edit: find which stair kit and ruin variant the room's way up/down takes and use the intact dwarven one. Linked: FEAT.144 (door/way kit choice), FEAT.145 (props); not part of the membership batch.

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Outcome (2026-10-29): cause found: the way up of Kizdin Crafts 1 is a slope in a city drawn as stairs; no word names a stair model, so pick_model() takes any untagged flight by a hash, and the hash gave stair_flight_weathered (broken edges). Hand fix for this room only (no new rule): way_models {"up": "stair_flight_sandstone"} on fp:2ba7e8170ee3, the flight room 69 (the other end) already draws; spec tools/place_by_hand/mapedit159_kizdin_stair.json. Other city rooms may draw the weathered flight by the same hash; not changed (hand fixes only, say which if seen). Undo: drop the room's way_models line. Look at: the way up from Kizdin Crafts (26,-39,-2) in the Dwarven Halls. Visual acceptance: pending. Batch: branch mapedit/batch-159-173 (map-edit batch of 2026-10-29: MAPEDIT.159, 161, 171, 172, 173; 164 skipped).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
