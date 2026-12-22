---
id: "MAPEDIT.1025"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a40bf381639e403225cdddd6e84b0877"
requested_at: "2026-11-18T23:52:28Z"
closed: "2026-11-20"
---

# MAPEDIT.1025 — make this 4 rooms plus the hut 2n and room 2nd one instance

## Request and captured context

```json
{
  "context": {
    "current_room": "10358",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10358"
  },
  "created_at": "2026-11-18T23:52:28Z",
  "description": "make this 4 rooms plus the hut 2n and room 2nd one instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a40bf381639e403225cdddd6e84b0877",
  "rooms": [
    {
      "authored": {
        "centre": [
          516,
          -41
        ],
        "frame": "space:country-courtyard",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          507,
          -40,
          2.13145661354065
        ]
      },
      "key": "fp:9c23f96f2607",
      "map_id": "10358",
      "mmapper_cell": [
        516,
        -41,
        0
      ],
      "name": "Country Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:52:33.644Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: the Country Courtyard's place (10358, 10359, 10363, 10362, the Woodman's Hut 10360 and its Crawl Space 22635) an instance, not a miniature. Undo: drop the line. Visual acceptance: pending.
