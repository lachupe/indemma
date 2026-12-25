---
id: "MAPEDIT.987"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "029ccf2a4907a7dffebcdcd6ef3d62d0"
requested_at: "2026-11-18T21:41:42Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.987 — this bridge has to have north exit too

## Request and captured context

```json
{
  "context": {
    "current_room": "37896",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "37896"
  },
  "created_at": "2026-11-18T21:41:42Z",
  "description": "this bridge has to have north exit too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "029ccf2a4907a7dffebcdcd6ef3d62d0",
  "rooms": [
    {
      "authored": {
        "centre": [
          119,
          -208
        ],
        "frame": "space:moria",
        "size": [
          1,
          1
        ],
        "storey": -6
      },
      "display": {
        "frame": "space:moria",
        "position": [
          119,
          -208,
          -6
        ]
      },
      "key": "mume:4206837",
      "map_id": "37896",
      "mmapper_cell": [
        104,
        -237,
        0
      ],
      "name": "Durin's Chimney"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:41:43.776Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Cause is a rule, filed as FIX.752: a deck room with a way across its span (here north onto the ledge 94997) gets a straight deck with its rail running on (PropSlots.span_slot(), deck_openings() open only for a way down). Left open for FIX.752, with MAPEDIT.988.

## Status 2026-12-23

Checked in the baked data of today: it looks met. FIX.752 (done, in bake): arm and rail opening for a way across the span. Guard tests/bridge_placeholders_smoke.gd, tests/bridge_deck_crowd_smoke.gd Owed: a picture after the next bake (look: 37896:orbit:0:0.6:30).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
