---
id: "MAPEDIT.564"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1e0738bc42e4ac1457cdb62d824399e0"
requested_at: "2026-11-10T23:39:01Z"
closed: "2026-11-14"
---

# MAPEDIT.564 — starting from this room, the rest should be its own instance

## Request and captured context

```json
{
  "context": {
    "current_room": "13350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13350"
  },
  "created_at": "2026-11-10T23:39:01Z",
  "description": "starting from this room, the rest should be its own instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1e0738bc42e4ac1457cdb62d824399e0",
  "rooms": [
    {
      "authored": {
        "centre": [
          288.0,
          -193.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          288.0,
          -193.0,
          -1.0
        ]
      },
      "key": "mume:10420886",
      "map_id": "13350",
      "mmapper_cell": [
        287,
        -202,
        0
      ],
      "name": "Threshold to the House of Mirdain"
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

Outcome (2026-11-11, spec `tools/place_by_hand/hand_20261111_mirdain.json`, branch mapedit/mirdain-darkdell; the cut-short copy of this request is MAPEDIT.563, closed as its duplicate): the House of Mirdain is its own instance, `space:house-of-mirdain` (display instance, front "map:13351 north": the hidden door north of Toppled Stacks). Its 23 rooms are the halls reached from the Threshold 13350: 13334-13350 and 13353-13358 (the MAPEDIT.537 note said 24; the closure of the Threshold's ways inside the halls is 23: the shaft 13351/13352 stays the city's, and so do the water works and the west quarter that 13357's way down 13374 leads to; that way stays a way out of the instance). No room has a hand line in the town's frame, so none leaves a world cell: the vacated-cells rule has nothing to do. The instance's layout is the rules' own, by the exits (MAPEDIT.541: the halls' own cells, no level exit inside, the way out stays a way out).
Undo: drop the entry `space:house-of-mirdain` (tag hand-20261111-mirdain) from data/overlays/layout_hand.json or from the spec and apply again.
Visual acceptance: pending (the user's look after the landing).
