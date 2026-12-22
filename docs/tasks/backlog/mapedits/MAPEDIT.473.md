---
id: "MAPEDIT.473"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "da59a176db498e844305efa7c7142524"
requested_at: "2026-11-07T17:11:43Z"
closed: "2026-11-20"
---

# MAPEDIT.473 — and add an entrance to the east here, also to the tharbad

## Request and captured context

```json
{
  "context": {
    "current_room": "11262",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11262"
  },
  "created_at": "2026-11-07T17:11:43Z",
  "description": "and add an entrance to the east here, also to the tharbad",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "da59a176db498e844305efa7c7142524",
  "rooms": [
    {
      "authored": {
        "centre": [
          247.0,
          -175.0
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
          247.0,
          -175.0,
          0.0423260889947414
        ]
      },
      "key": "mume:2819588",
      "map_id": "11262",
      "mmapper_cell": [
        247,
        -175,
        0
      ],
      "name": "The Greyflood"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975: space:tharbad has the hand way in "map:11262 east" (The Greyflood 11262 to Outside the West Gate 11599); geo lists it in the space's hand_ways on main 594d0d6e0. No edit. Undo: drop that portal of tools/place_by_hand/tharbad.json. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11262 east: water and a cliff face with an obelisk; no entrance to Tharbad to the east.

Look at: 11262-side-east

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.473/11262-play-east.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.473/11262-side-east.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.473/11262-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.473/11262-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the city's way in east from The Greyflood 11262 (to Outside the West Gate 11599) was a bare way of space:tharbad; it now looks "model" with the gate icon, the city's water gate drawn at the way (tools/place_by_hand/tharbad.json, portal map:11262 east). Undo: drop "look" and "icon" of that portal and apply tharbad.json. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> very  nice
