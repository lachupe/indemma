---
id: "MAPEDIT.1187"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "77ffd837f579f31b0ea8f166ed1ad9af"
requested_at: "2026-11-25T22:35:20Z"
stage: "fixing"
branch: "mapedit/land-300-1201"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1187 — and west exit hier may as well be covered by the chapel side. Chapel should be on a hill! similar to

## Request and captured context

```json
{
  "context": {
    "current_room": "5718",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5718"
  },
  "created_at": "2026-11-25T22:35:20Z",
  "description": "and west exit hier may as well be covered by the chapel side. Chapel should be on a hill! similar to thw one w s, it should be one and the same hill",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "77ffd837f579f31b0ea8f166ed1ad9af",
  "rooms": [
    {
      "authored": {
        "centre": [
          326,
          -74
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          326,
          -74,
          1.26316237449646
        ]
      },
      "key": "mume:2726255",
      "map_id": "5718",
      "mmapper_cell": [
        326,
        -74,
        0
      ],
      "name": "On the Ridge of Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:35:26.260Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): summit LH.67 (data/overlays/land_hand.json): one hill under the temple's front model in the free cell 325,-74, joined with Among the Ruins 5705's (325,-75), 10 high, a cell and a tenth across, so the chapel stands on the hill and its side covers On the Ridge of Hills 5718's closed west side. Rooms keep their floors. Needs a bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Not done, still the same rock. Actually its a building with a tower to the west, not a chapel
