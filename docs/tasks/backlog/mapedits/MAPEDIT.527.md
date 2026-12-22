---
id: "MAPEDIT.527"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "194f87d70c43ec38731dd812b107cab0"
requested_at: "2026-11-09T22:32:45Z"
closed: "2026-11-20"
---

# MAPEDIT.527 — actually no, 99326 should be squeezed with 11898 and 11897 with 99327

## Request and captured context

```json
{
  "context": {
    "current_room": "99327",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99327"
  },
  "created_at": "2026-11-09T22:32:45Z",
  "description": "actually no, 99326 should be squeezed with 11898 and 11897 with 99327",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "194f87d70c43ec38731dd812b107cab0",
  "rooms": [
    {
      "authored": {
        "centre": [
          252.0,
          -168.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          252.0,
          -168.0,
          -0.47826087474823
        ]
      },
      "key": "fp:df958b0ab6df",
      "map_id": "99327",
      "mmapper_cell": [
        252,
        -168,
        -1
      ],
      "name": "Glanduin Delta"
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

## Handoff / resume

Updated: 2026-11-10 CET
Commit: branch mapedit/tharbad-eregion-1109 (see the hand-over)
Implemented: tools/place_by_hand/hand_20261109_tharbad_eregion.json (527's version; 526 superseded): 99326 shares cell 255,-168 with 11898 (99326 west half, 11898 east half) and 11897 shares 254,-168 with 99327 (11897 west half, 99327 east half), size 0.5 x 1, storey 0 in the world; applied. Undo: drop those four lines (spec hand-20261109-tharbad-eregion).
Validation: place_by_hand check; hand_edits_hold_smoke; see the hand-over
Next action: user looks at it in game
Blockers / unverified: the squeezed pairs leave 11897-11898 and 99327-99328 ways not meeting across a half cell (check lists them); order west to east as the user wrote it

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Squeezed, but in wrong order and layout
> 11897 must be squeezed in one room with 99327, 11897 is north, 99327 south
> 11898 (north) must be squeezed with 99326 (south)
> So that first pair stand in first room, and second pair in second to the right

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: the 2026-11-15 redo (spec tools/place_by_hand/hand_20261109_tharbad_eregion.json, no drift) has 11897 north / 99327 south in the first cell (254,-168) and 11898 north / 99326 south in the second (255,-168), each half a cell deep, as the user wrote. No edit. Undo: nothing. Visual acceptance: pending.
