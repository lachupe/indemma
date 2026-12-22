---
id: "MAPEDIT.699"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b5d1d0f024c9f10fb00273cb7684cc3"
requested_at: "2026-11-13T21:39:41Z"
closed: "2026-12-12"
---

# MAPEDIT.699 — place the lower level - the stoor village in its own instance and likely place it on the map as an i

## Request and captured context

```json
{
  "context": {
    "current_room": "5427",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5427"
  },
  "created_at": "2026-11-13T21:39:41Z",
  "description": "place the lower level - the stoor village in its own instance and likely place it on the map as an icon. Preferably in the room 2n of this",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b5d1d0f024c9f10fb00273cb7684cc3",
  "rooms": [
    {
      "authored": {
        "centre": [
          295.0,
          -81.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "",
        "position": [
          296.0,
          -83.0,
          0.223760187625885
        ]
      },
      "key": "mume:7873421",
      "map_id": "5427",
      "mmapper_cell": [
        295,
        -88,
        0
      ],
      "name": "Gate to the Valley"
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

Triage 2026-11-14 (arch): partly done, the rest put back. Done (batch 6 of 2026-11-14, branch mapedit/batch6-caves, spec tools/place_by_hand/hand_20261114_hollow_ridge.json): the lower level, the stoor village, is an
instance of its own (`space:the-stoor-village`, 19 rooms at MMapper's places: Gate to the Valley 5427, the village
paths, the Gate-watchers' Hut, the Mathom-House with its cellar, the homes and park, the Stone Walk, the Important
Looking House with the Chief's Office, the Boat House and the small river), entered west from the stair's bottom 5426.
Undo: drop `space:the-stoor-village` from the layer and the spec. Left, needs code: "place it on the map as an icon.
Preferably in the room 2n of this" -- the village is entered only from inside the cave's instance, and an instance's
icon is drawn only in the frame of its way in; a world icon at (295,-86) for a place with no way in from the world needs
a layout/renderer change (no ticket covers it yet; proposed to the coordinator).

Model request: `icon:stoor-village-valley` (new, P2) in docs/model-requests.md (2026-11-15)

Capture rooms: 5427

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_hollow_ridge.json

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
