---
id: "MAPEDIT.1172"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "10eada760fdff0e23833322c8a278325"
requested_at: "2026-11-25T22:19:50Z"
stage: "shots"
branch: "feat/battlements-322"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1172 — this two rooms are perfect for adding and trying out battlements

## Request and captured context

```json
{
  "context": {
    "current_room": "5633",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5633"
  },
  "created_at": "2026-11-25T22:19:50Z",
  "description": "this two rooms are perfect for adding and trying out battlements",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "10eada760fdff0e23833322c8a278325",
  "rooms": [
    {
      "authored": {
        "centre": [
          320,
          -69
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          320,
          -69,
          2
        ]
      },
      "key": "mume:12459352",
      "map_id": "5633",
      "mmapper_cell": [
        321,
        -63,
        0
      ],
      "name": "Southern Battlements"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:19:56.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: the two rooms are the walk's pair, 5633 Southern Battlements and 5634 Decaying Battlements east of it. Not a hand edit: the bake draws their closed sides (main's edges: 5633 north/south and 5634 north/east/south closed, kit mannish_ruined, no `low`), so they stand as room-high ruined Mannish walls, and the hand's `side_kinds` parapet of MAPEDIT.16 is read only by the game's LowWallRun, which builds only a city's own sides. Battlements need the bake: side_kits.parapet() laying the installed ruined merlon run (Numenorean_Battlement_Ruined, today laid only on top of a full numenorean_ruined wall, BATTLEMENT_KITS) and the wall-top `low` for these rooms; that is FEAT.322's slot (parked by the user 2026-11-19 until special objects). Question for the user: may FEAT.322's bake step (a wall walk's outer side a waist-high crenellated run, its inner side a knee-high kerb) be built now with 5633/5634 as the trial, or does it still wait for special objects?

Worker feat/battlements-322, 2026-12-01: the user answered the question above "ok" (2026-12-01). FEAT.322's first slice (bake/battlements.py) draws 5633's and 5634's south sides (and 5634's east end) as a waist-high ruined Mannish merlon run (m1123_battlement_mannish_ruined, 1.38 m) and their north sides over the Old Courtyard as a knee-high kerb (0.5 m), no room-high wall; no hand edit. Undo: revert the branch. Unseen until the coordinator's bake.
