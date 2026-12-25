---
id: "MAPEDIT.1000"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "426e15251987c904893ab5d24bf8e7e7"
requested_at: "2026-11-18T22:28:08Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 a0dddf66cd01abaf the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1000 — countless bones and skills, moaaar!

## Request and captured context

```json
{
  "context": {
    "current_room": "115709",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115709"
  },
  "created_at": "2026-11-18T22:28:08Z",
  "description": "countless bones and skills, moaaar!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "426e15251987c904893ab5d24bf8e7e7",
  "rooms": [
    {
      "authored": {
        "centre": [
          506,
          -184
        ],
        "frame": "space:dol-guldur",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dol-guldur",
        "position": [
          506,
          -184,
          0
        ]
      },
      "key": "mume:5939077",
      "map_id": "115709",
      "mmapper_cell": [
        507,
        -184,
        0
      ],
      "name": "Sinister Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:28:13.465Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> I couldn't find any at all

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): all four pictures are nearly black (mean brightness 3-6 of 255), so the room's contents cannot be judged in the dark; whether countless bones and skills are present cannot be seen
Missing view: room 115709 (Sinister Burrow), the burrow interior/floor at eye height, brightly lit so the bones and skills are visible

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
