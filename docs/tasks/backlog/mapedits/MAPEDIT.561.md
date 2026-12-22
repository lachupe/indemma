---
id: "MAPEDIT.561"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "624db8c0b1178943d25b4bf407240fdd"
requested_at: "2026-11-09T23:19:08Z"
closed: "2026-11-20"
---

# MAPEDIT.561 — to the east is not a cave, its a building

## Request and captured context

```json
{
  "context": {
    "current_room": "117032",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117032"
  },
  "created_at": "2026-11-09T23:19:08Z",
  "description": "to the east is not a cave, its a building",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "624db8c0b1178943d25b4bf407240fdd",
  "rooms": [
    {
      "authored": {
        "centre": [
          370.0,
          -108.0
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
          370.0,
          -108.0,
          1.8138587474823
        ]
      },
      "key": "mume:11699631",
      "map_id": "117032",
      "mmapper_cell": [
        370,
        -108,
        0
      ],
      "name": "Ancient Broken Road"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: space:dark-cavern (21 rooms, the Ruined Inn 118617 with loft and cellar) gets icon house, so its way in from 117032 east is drawn as a building. Sky-rule misread, not changed here: found.json facts.sky gives the inn, loft and cellar 'underground' though they are INDOORS; likely sky_rule.gd flanked_by_rock() counts MMapper's cave terrain beside them. Spec tools/place_by_hand/hand_20261110_broken_road_b5.json (batch hand-20261110-broken-road-b5, mapedits B5, 2026-11-10). Undo: drop the line or entry from the spec and re-apply. Visual acceptance: pending the user's look.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> The building-entrance to the east somehow ends up RIGHT in the middle of the room. GET FABLE TO ANALYSE ENTRANCE ISSUES

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not mine: the building entrance east of Ancient Broken Road 117032 stands in the middle of the room (entrance position, the entrance worker's scope). Left in fixing.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:dark-cavern's way in from Ancient Broken Road 117032 east is placed by hand against the room's east side (portal 370.3125,-108, 0.375 x 0.5, facing west), not the middle of the room. Spec tools/place_by_hand/hand_20261110_broken_road_b5.json. Undo: drop the portal, apply again. If the bake still stands it mid-room, it is FIX.531's class (entrance pieces in the middle of the parent room). Visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
