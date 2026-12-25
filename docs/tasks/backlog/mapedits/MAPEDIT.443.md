---
id: "MAPEDIT.443"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4c5861a8960417d960afdfb74d915ad5"
requested_at: "2026-11-07T01:52:13Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.443 — should be instance and one exit d

## Request and captured context

```json
{
  "context": {
    "current_room": "12495",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12495"
  },
  "created_at": "2026-11-07T01:52:13Z",
  "description": "should be instance and one exit d",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4c5861a8960417d960afdfb74d915ad5",
  "rooms": [
    {
      "authored": {
        "centre": [
          271,
          -177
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
          271,
          -177,
          0.72414231300354
        ]
      },
      "key": "mume:8673328",
      "map_id": "12495",
      "mmapper_cell": [
        271,
        -177,
        0
      ],
      "name": "Hollow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:53:20.719Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Lair of the Termite an instance down from the Hollow (nested in the rule's hollow space). Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Not sure. RIght now this room left empty space outside

## Round 2 2026-11-15 (worker me1115a): left open. Capture of the Hollow 12495 (preview bake of this branch): the tree interior is drawn as a plank-walled pen with a 'tree' door standing alone on open ground, no tree around it, so the outside reads empty. The fix is a model of the huge hollow tree as the Hollow's outside (and the Lair below it as its instance), not a data edit; waits for the tree model (FEAT.170, building:silvan-talan-flet).

Capture rooms: 12495

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_greyflood.json

## Status 2026-12-23

Checked in the baked data of today: it looks met. 12495+12536 one instance space:lair-of-the-termite, model Tree_Trunk_Giant in the Hollow cell, only outward exit 12495 north to 12400. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (picture trunk:12495:orbit:30:0.4:26).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
