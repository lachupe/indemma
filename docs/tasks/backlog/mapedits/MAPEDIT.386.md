---
id: "MAPEDIT.386"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e9ebde62cd4698626843451bb5433d87"
requested_at: "2026-11-07T00:54:02Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.386 — how the heck durins chimney ended up there?

## Request and captured context

```json
{
  "context": {
    "current_room": "119485",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119485"
  },
  "created_at": "2026-11-07T00:54:02Z",
  "description": "how the heck durins chimney ended up there?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e9ebde62cd4698626843451bb5433d87",
  "rooms": [
    {
      "authored": {
        "centre": [
          199,
          -145
        ],
        "frame": "space:mineshaft",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:mineshaft",
        "position": [
          199,
          -145,
          0
        ]
      },
      "key": "fp:1754627df411",
      "map_id": "119485",
      "mmapper_cell": [
        199,
        -145,
        0
      ],
      "name": "Forge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:54:07.299Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.374.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.374 (open); stays open until that fix lands.

## Audit 2026-12-20

Moved misfiled `owner: FIX.374` (status `done`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Status 2026-12-23

Checked in the baked data of today: it looks met. no chimney prop on 119485; chimney_tower limited to region moria. tests/test_props_bake.py test_durins_chimney_stands_only_in_moria Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
