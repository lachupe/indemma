---
id: "MAPEDIT.557"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8a411802fa541c2364fa4f4ca3330f18"
requested_at: "2026-11-09T23:15:33Z"
closed: "2026-11-20"
---

# MAPEDIT.557 — i think this and western room need to be higher, also to place the instance entrance like W N (geome

## Request and captured context

```json
{
  "context": {
    "current_room": "118660",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118660"
  },
  "created_at": "2026-11-09T23:15:33Z",
  "description": "i think this and western room need to be higher, also to place the instance entrance like W N (geometrically) of this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8a411802fa541c2364fa4f4ca3330f18",
  "rooms": [
    {
      "authored": {
        "centre": [
          356.0,
          -141.0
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
          356.0,
          -141.0,
          11.8512229919434
        ]
      },
      "key": "mume:14000343",
      "map_id": "118660",
      "mmapper_cell": [
        354,
        -140,
        0
      ],
      "name": "Silent Peak"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: Silent Peak 118660 raised to elevation 4.6 and Along a Ridge 118659 to 2.3, both in place, so the ridge climbs east from the Mountain Staircase 118658 and their ways still meet. The cave's way in (space:the-ancient-broken-road-2, front 118662 south) is a small mouth 0.375 by 0.25 at (355,-140.375), against the south side of Mountain Slope 118662, in the cell north-west of Silent Peak. Spec tools/place_by_hand/hand_20261110_broken_road_b5.json (batch hand-20261110-broken-road-b5, mapedits B5, 2026-11-10). Undo: drop the line or entry from the spec and re-apply. Visual acceptance: pending the user's look.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> No, not done, must be like twice higher

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: already done 2026-11-15 (719b0782f, hand_20261110_broken_road_b5.json): Silent Peak 118660 `elevation` 9.2 (was 4.6) and Along a Ridge 118659 4.6 (was 2.3), twice as asked. Waits for a bake's look.
