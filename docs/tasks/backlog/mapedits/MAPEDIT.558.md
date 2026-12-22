---
id: "MAPEDIT.558"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd64f6d02a854d374563d09db247957f"
requested_at: "2026-11-09T23:17:13Z"
closed: "2026-11-14"
---

# MAPEDIT.558 — there needs to be a village icon like exactly between this and geometrically southern room!

## Request and captured context

```json
{
  "context": {
    "current_room": "117013",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117013"
  },
  "created_at": "2026-11-09T23:17:13Z",
  "description": "there needs to be a village icon like exactly between this and geometrically southern room!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd64f6d02a854d374563d09db247957f",
  "rooms": [
    {
      "authored": {
        "centre": [
          366.0,
          -118.0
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
          366.0,
          -118.0,
          1.58500337600708
        ]
      },
      "key": "mume:10832498",
      "map_id": "117013",
      "mmapper_cell": [
        366,
        -118,
        0
      ],
      "name": "Bend in the Ancient Broken Road"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: space:path-to-the-bandit-camp is a village (icon and family village); its way in is a village icon 0.8 by 0.8 at (366,-118.5), centred between Bend 117013 and Dry Field 118849. Spec tools/place_by_hand/hand_20261110_broken_road_b5.json (batch hand-20261110-broken-road-b5, mapedits B5, 2026-11-10). Undo: drop the line or entry from the spec and re-apply. Visual acceptance: pending the user's look.

## Acceptance 2026-11-14: done

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Works, but add a ticket to actually generate such icons

Model request: `icon:bandit-camp-ragged` (new, P3) and the generic `building:village-entrance-icon` in docs/model-requests.md (2026-11-15)
