---
id: "MAPEDIT.1171"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "027bea7e81dda69529a769336d4786eb"
requested_at: "2026-11-25T22:19:02Z"
stage: "user"
branch: "mapedit/last-bridge-1129@4dd1b5f46"
stage_note: "verified by shots 2026-11-30: Ruined Tower 5588 is now a normal-sized room inside the tower block (orbit before/after)."
---

# MAPEDIT.1171 — i think there is no need to make this room this huge. Make it normal sized

## Request and captured context

```json
{
  "context": {
    "current_room": "5588",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5588"
  },
  "created_at": "2026-11-25T22:19:02Z",
  "description": "i think there is no need to make this room this huge. Make it normal sized",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "027bea7e81dda69529a769336d4786eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          319.5,
          -69.5
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          2,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          319,
          -70,
          0
        ]
      },
      "key": "mume:7602400",
      "map_id": "5588",
      "mmapper_cell": [
        320,
        -69,
        0
      ],
      "name": "Ruined Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:19:07.602Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-29 (laptop map-edit batch, mapedit/last-bridge-1129): tools/place_by_hand/mapedit_1129_last_bridge.json makes the Ruined Tower 5588 one cell, its south-east quarter (320,-70) in space:the-last-bridge-fortress, and stretches the Old Courtyard 5581 two cells deep (320,-68.5) so the tower's hidden door north still meets it; its way east to the Tower Stairwell 5587 meets. space_dump --all against the base: only 5588 and 5581 differ. Spec NOT applied: apply refuses the 5588 lines (MAPEDIT.16's lastbridge-fort, 2026-10-15, holds them); the landing package applies it with --force. Left as before: the tower's way down to the Tower Basement 5599 is still a stub (did not meet before either); the cells under the Crumbling Stairs 5631 (319,-69) are now open ground inside the place. Undo: drop the two lines. Visual acceptance: pending.

Handoff 2026-11-29 (laptop map-edit batch): branch mapedit/last-bridge-1129@4dd1b5f46; apply tools/place_by_hand/mapedit_1129_last_bridge.json with --force in the package; checks: check --drift, apply --dry-run, space_dump --all --against (2 rooms differ, both intended), tests/test_specs_apply.py + test_hand_layers.py OK.
