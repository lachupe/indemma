---
id: "MAPEDIT.449"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f31ac1ec61d2fbd49a6973c6f4f5144"
requested_at: "2026-11-01T11:45:30Z"
closed: "2026-12-12"
---

# MAPEDIT.449 — deathtreap to the east is just a small hill. What is it really?

## Request and captured context

```json
{
  "context": {
    "current_room": "15251",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15251"
  },
  "created_at": "2026-11-01T11:45:30Z",
  "description": "deathtreap to the east is just a small hill. What is it really?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f31ac1ec61d2fbd49a6973c6f4f5144",
  "rooms": [
    {
      "authored": {
        "centre": [
          375.0,
          -150.0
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
          375.0,
          -150.0,
          23.8519020080566
        ]
      },
      "key": "mume:5446339",
      "map_id": "15251",
      "mmapper_cell": [
        375,
        -150,
        0
      ],
      "name": "The Redhorn Pass"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-14 (arch): not a hand fix. East of The Redhorn Pass 15251 is Bottom of a Crevice 15252, a one-room DEATHTRAP; the crevice dug as a one-room fall body sunk about 16 under 15251 is FEAT.227 (canyons as one gorge, R2b: "15252 98.95 under 15251 115.01"), not landed in the shipped bake yet. Stays open with FEAT.227.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): still open with FEAT.227 R2b (one-room fall bodies): on the last bake Bottom of a Crevice 15252 stands at 117.56, over The Redhorn Pass 15251 at 116.97, not sunk under it. No hand fix; waits on the canyon rule.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 15251 "The Redhorn Pass" (MOUNTAINS): east exit to 15252 "Bottom of a Crevice" (INDOORS, loadflag DEATHTRAP, one room, you tumble down a steep crevice and die).
- ADR 0142: a fall death-trap is not drawn as a place; the plan is a cleft in the land, sunk under 15251 (FEAT.227 R2b: "15252 98.95 under 15251 115.01"). Worker 2026-12-01: on the last bake 15252 stood at 117.56, over 15251 at 116.97, not sunk.
- Reply: what you see is the crevice's plain land, a lump; it is meant to be a deep crevice and waits on FEAT.227 R2b (open). No hand fix.
