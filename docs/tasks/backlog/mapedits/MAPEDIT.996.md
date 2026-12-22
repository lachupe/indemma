---
id: "MAPEDIT.996"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "4b03ff8c22d8b7d6350562abf97f33c4"
requested_at: "2026-11-18T22:16:36Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:16Z"}
---

# MAPEDIT.996 — add this instance to the southern instance. or the other way around - doesn't matter

## Request and captured context

```json
{
  "context": {
    "current_room": "116618",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116618"
  },
  "created_at": "2026-11-18T22:16:36Z",
  "description": "add this instance to the southern instance. or the other way around - doesn't matter",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4b03ff8c22d8b7d6350562abf97f33c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -144
        ],
        "frame": "space:narrow-passage",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:narrow-passage",
        "position": [
          513,
          -144,
          -1
        ]
      },
      "key": "mume:5467372",
      "map_id": "116618",
      "mmapper_cell": [
        513,
        -145,
        0
      ],
      "name": "Massive Pile of Rubble"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:16:41.393Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Read: one instance either way; the 22 rooms of the Narrow Passage mine (space:narrow-passage, entered west from Under a Stone Bridge 115326) are added to space:dol-guldur (the southern instance Massive Pile of Rubble 116618 reaches through the rubble at 116244) and narrow-passage is turned down; Dol Guldur's main way stays north from Naked Hillside 116022, the mine's way from 115326 is a second way in. The mine keeps its own MMapper offsets in Dol Guldur's frame, some 30 cells north of the grotto (no room there), so the rubble way still does not meet. Spec hand_20261119_dol_guldur.json. Undo: drop the dol-guldur and narrow-passage lines. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> May be they are one instance, but connection S is still miles apart. Place rooms next to each other

Capture rooms: 116618

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261119_dol_guldur.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119
