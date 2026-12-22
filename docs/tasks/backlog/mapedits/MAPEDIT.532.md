---
id: "MAPEDIT.532"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "27e5fe022f57d1c321a7ca02f0bcf6b1"
requested_at: "2026-11-09T22:41:40Z"
closed: "2026-11-14"
---

# MAPEDIT.532 — as well as this and room 12338 should be part of souther instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12334",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12334"
  },
  "created_at": "2026-11-09T22:41:40Z",
  "description": "as well as this and room 12338 should be part of souther instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "27e5fe022f57d1c321a7ca02f0bcf6b1",
  "rooms": [
    {
      "authored": {
        "centre": [
          284.0,
          -166.0
        ],
        "frame": "space:in-a-hidden-village",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          281.0,
          -166.0,
          1.31347823143005
        ]
      },
      "key": "mume:4651739",
      "map_id": "12334",
      "mmapper_cell": [
        284,
        -166,
        0
      ],
      "name": "In a Hidden Village"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B1 2026-11-10, spec `tools/place_by_hand/hand_20261110_eregion_village.json`, branch mapedit/eregion-village-b1): In a Hidden Village 12334 and its Dwellings 12338 are in one instance with the rooms south of them: `space:hidden-village` (12334, 12338, Fishing Platform 12335, Common Area 12336, Room of Guarding 12337, Flooded Underground Chamber 12339, Underground Sluice 12340), entered south from Entrance to a Hidden Village 12112. The rules' house `space:in-a-hidden-village` (12334+12338, a miniature on the entrance) and cave `space:fishing-platform` (12335-12337, 12339) are turned down.
Choice: "southern instance" read as the rules' Fishing Platform cave south of 12334; with 531 the sluice joins too, so the village is one place, not two or three.
Undo: drop space:hidden-village and the two rejections from the spec and apply again (or take them out of data/overlays/layout_hand.json).
Visual acceptance: pending (the user's look after the landing).
