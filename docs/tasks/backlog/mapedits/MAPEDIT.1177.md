---
id: "MAPEDIT.1177"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0f5a5bd7262bf05db261426869671b42"
requested_at: "2026-11-25T22:24:04Z"
closed: "2026-12-11"
---

# MAPEDIT.1177 — water trickles in through narrow fissures

## Request and captured context

```json
{
  "context": {
    "current_room": "5593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5593"
  },
  "created_at": "2026-11-25T22:24:04Z",
  "description": "water trickles in through narrow fissures",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0f5a5bd7262bf05db261426869671b42",
  "rooms": [
    {
      "authored": {
        "centre": [
          322,
          -71
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          322,
          -71,
          -1
        ]
      },
      "key": "mume:12691907",
      "map_id": "5593",
      "mmapper_cell": [
        322,
        -70,
        0
      ],
      "name": "Damp Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:24:10.181Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-10)

Covered by FIX.1062 (a reading's water and ground cover inside a room are never drawn). Close this map edit when that ticket's verification on this room passes.

## Done 2026-12-11 (branch mapedit/east-temple-1210)

The user: "We have places where water is dripping from the floor. We also have the sound". The drips particles
(src/runtime/world/place_particles.gd) and their sound pt.drips existed; 5593's reading had no particles row. tools/readings_ground.py
now takes drips from a room's own words where its reading gives no particles (a sentence of water dripping, trickling,
seeping or leaking): 288 more rooms, 5593 among them ("water trickles in through narrow fissures in the roof").
