---
id: "MAPEDIT.1183"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9f621579ef50653e123ec00dbef93699"
requested_at: "2026-11-25T22:31:32Z"
stage: "user"
branch: "mapedit/last-bridge-1129@4dd1b5f46"
stage_note: "verified by shots 2026-11-30: The Guardroom 103155 no longer shows the NOT MAPPED down arrow; the room is unchanged otherwise."
---

# MAPEDIT.1183 — there is no exit down, override

## Request and captured context

```json
{
  "context": {
    "current_room": "103155",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103155"
  },
  "created_at": "2026-11-25T22:31:32Z",
  "description": "there is no exit down, override",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "9f621579ef50653e123ec00dbef93699",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -67,
          0
        ]
      },
      "key": "mume:2321585",
      "map_id": "103155",
      "mmapper_cell": [
        328,
        -67,
        0
      ],
      "name": "The Guardroom"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:31:38.183Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-29 (laptop map-edit batch, mapedit/last-bridge-1129): tools/place_by_hand/mapedit_1129_last_bridge.json gives The Guardroom 103155 `no_exits: {down}` (as MAPEDIT.888), taking out the map's UNMAPPED way down. Spec NOT applied in the branch (its 5588 lines are refused, see MAPEDIT.1171); the landing package applies it with --force. Undo: drop the line. Visual acceptance: pending.

Handoff 2026-11-29 (laptop map-edit batch): branch mapedit/last-bridge-1129@4dd1b5f46; apply tools/place_by_hand/mapedit_1129_last_bridge.json with --force in the package; checks: check --drift, apply --dry-run, space_dump --all --against (2 rooms differ, both intended), tests/test_specs_apply.py + test_hand_layers.py OK.
Track: FEAT.272 (ways up and down, 2026-11-29)
