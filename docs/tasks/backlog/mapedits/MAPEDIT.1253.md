---
id: "MAPEDIT.1253"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ef3b1a80cf86554ce12dde4945271de1"
requested_at: "2026-11-28T00:10:39Z"
stage: "shots"
branch: "mapedit/place-exits-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1253 — there is not exit down, override, remove

## Request and captured context

```json
{
  "context": {
    "current_room": "15690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15690"
  },
  "created_at": "2026-11-28T00:10:39Z",
  "description": "there is not exit down, override, remove",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "ef3b1a80cf86554ce12dde4945271de1",
  "rooms": [
    {
      "authored": {
        "centre": [
          383,
          -89
        ],
        "frame": "space:hidden-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          374,
          -87,
          1.83947825431824
        ]
      },
      "key": "mume:14056024",
      "map_id": "15690",
      "mmapper_cell": [
        383,
        -89,
        0
      ],
      "name": "Hidden Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:10:46.787Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Changed: hand line `no_exits {"down": ...}` on Hidden Camp 15690 (spec tools/place_by_hand/mapedit_1201_place_exits.json), as MAPEDIT.888, 956 and 1183. The class (a way flagged NO_MATCH with no room at its end, 31 on the map) is filed as FIX.753 for the user's yes.
