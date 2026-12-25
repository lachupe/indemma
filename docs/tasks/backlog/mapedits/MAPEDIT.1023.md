---
id: "MAPEDIT.1023"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e103c7dd860ab9c12663dea743fb99c"
requested_at: "2026-11-18T23:49:42Z"
landed: "65489570f3c4 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1023 — this is a mill, working one, place the model, entrance west

## Request and captured context

```json
{
  "context": {
    "current_room": "9714",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9714"
  },
  "created_at": "2026-11-18T23:49:42Z",
  "description": "this is a mill, working one, place the model, entrance west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e103c7dd860ab9c12663dea743fb99c",
  "rooms": [
    {
      "authored": {
        "centre": [
          503,
          -59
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
          503,
          -59,
          1.7162024974823
        ]
      },
      "key": "mume:9994115",
      "map_id": "9714",
      "mmapper_cell": [
        503,
        -59,
        0
      ],
      "name": "Inside the Old Hobbit Mill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:49:47.527Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: the Old Hobbit Mill (9714, The Wheel Room 9715) an instance drawn as the town kit's watermill (assets/nature/fantasytown/watermill.glb, the one intact mill model), entered from the west. Unsure: the user called that model "not a mill model" at the Ruined Mill (MAPEDIT.837); if it reads wrong here too, a working hobbit mill is a model request. Undo: drop the line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> How is this wheel a mill?? We have a mill model!

Capture rooms: 9714, 1023

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 9714 is still a walled paved box room with an arched door, no mill model.

Look at: 9714 west entrance with the mill model

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1023/9714-play-west.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1023/9714-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1023/9714-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (9714) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1023): an unchanged room cannot pass, so it is open again.

## Status 2026-12-23

Checked in the baked data of today: it looks met. layout.var space:inside-the-old-hobbit-mill model Old_Mill.glb, front 9686 east. The 12-22 "unchanged" verdict is the same false negative as 206. Guard: none Owed: a picture after the next bake (look: mill:9686:side:east).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
