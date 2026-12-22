---
id: "MAPEDIT.168"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.168"
owner: "unassigned"
request_id: "09ff2e48af1a5d0de3bd3018c4da7437"
requested_at: "2026-10-28T22:05:54Z"
closed: "2026-12-12"
---

# MAPEDIT.168 — this needs to be presented in a different way. Bridge is the may in-world visual part and the room t

## Request and captured context

```json
{
  "context": {
    "current_room": "118836",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118836"
  },
  "created_at": "2026-10-28T22:05:54Z",
  "description": "this needs to be presented in a different way. Bridge is the may in-world visual part and the room to the east is a small miniature or instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "09ff2e48af1a5d0de3bd3018c4da7437",
  "rooms": [
    {
      "authored": {
        "centre": [
          363.0,
          -128.0
        ],
        "frame": "space:covered-bridge-over-loseithel",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          362.0,
          -127.0,
          2.12126350402832
        ]
      },
      "key": "mume:5225498",
      "map_id": "118836",
      "mmapper_cell": [
        363,
        -128,
        0
      ],
      "name": "Covered Bridge over Loseithel"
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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): done as far as the world look: the bridge is no longer a squeezed house miniature (that space is rejected) and stands in the world; the Guardroom 119163 east of it is its own one-room instance (space:the-guardroom-by-the-covered-bridge, front 118836 east), the trial shows it as a door instance 1x1 at 363,-128. The bridge's column (362, with the banks) is Left, see MAPEDIT.167. Undo: drop the two entries of spec hand-20261107-e4-redhorn for these spaces. Visual acceptance: pending.

Capture rooms: 118836

## Acceptance 2026-11-28: broken

The user's words (tools/accept.py, 2026-11-28-1321.json):

> The bridge is still not in the right place, the guardroom should be literally on the bridge and NE of the bridge. Much closer then now

## Triage 2026-11-30

Verdict c (failed verification, still open): Bridge moved out of the squeezed miniature and the Guardroom made its own instance (outcome 2026-11-07); user acceptance 2026-11-28 broken: bridge still not in the right place, the guardroom must stand on and NE of the bridge, much closer. Owner: other: bridge/guardroom hand layout (FIX.390). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
