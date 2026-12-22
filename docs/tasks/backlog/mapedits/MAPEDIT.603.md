---
id: "MAPEDIT.603"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5c95016be2fb936f410f16a7da41c93a"
requested_at: "2026-11-13T19:04:55Z"
closed: "2026-11-27"
---

# MAPEDIT.603 — eastern wall is missing. It should be rendered by a miniature to the east, i guess, but it does not

## Request and captured context

```json
{
  "context": {
    "current_room": "3854",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3854"
  },
  "created_at": "2026-11-13T19:04:55Z",
  "description": "eastern wall is missing. It should be rendered by a miniature to the east, i guess, but it does not",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5c95016be2fb936f410f16a7da41c93a",
  "rooms": [
    {
      "authored": {
        "centre": [
          217.0,
          -12.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217.0,
          -12.0,
          0.0
        ]
      },
      "key": "mume:8172304",
      "map_id": "3854",
      "mmapper_cell": [
        217,
        -12,
        0
      ],
      "name": "By the Gate"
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

## Outcome 2026-11-14 (batch 1 Fornost, branch mapedit/batch1-fornost)

Fixed by MAPEDIT.604's move: the cell east of By the Gate 3854 (218,-12) is now the Exercise Yard 3856 at full size (no miniature, no stretched Animal's Court), with no way between them, so the side is a closed side between two rooms. If it is still drawn open after the bake, it is the class FIX.496 (a side drawn open where the room has no exit), not this layout. Spec tools/place_by_hand/fornost_hand_20261114.json (the yard's line). Undo: as MAPEDIT.604. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> Still broken, no wall to the east

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the east wall of By the Gate 3854 stands (side view s603e: a Numenorean wall from end to end). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.
