---
id: "MAPEDIT.111"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.111"
owner: "unassigned"
request_id: "ba00796d2625f3605791d7ea725f6baa"
requested_at: "2026-10-25T21:23:09Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.111 — In this room exits east and south are blocked, but this is totally invisible. Also the water is sqau

## Request and captured context

```json
{
  "context": {
    "current_room": "7013",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7013"
  },
  "created_at": "2026-10-25T21:23:09Z",
  "description": "In this room exits east and south are blocked, but this is totally invisible. Also the water is sqaure in east and south corners and stands above the earth level.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ba00796d2625f3605791d7ea725f6baa",
  "rooms": [
    {
      "authored": {
        "centre": [
          386.0,
          -70.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          386.0,
          -70.0,
          2.50849986076355
        ]
      },
      "key": "mume:5855115",
      "map_id": "7013",
      "mmapper_cell": [
        386,
        -70,
        0
      ],
      "name": "North Bruinen"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Fixed by the closed-sides fix (FIX.296, landed 2026-10-26, merge 8774452b6): 7013 east 0 -> 19 rock masses, south 0 -> 17. The square water corners above the land are not addressed here (see MAPEDIT.117). Waits for the user's look.

## Status 2026-10-26 late

The square water above the land (east and south) is MAPEDIT.117's cause: closed-side banks in the bake (branch
claude/blank-sides-water-edges-15d9d5, trial ~/mume/storage/tmp/blank-sides/bake/trial-fix). In the trial the water is held off 7013's east
and south sides by a storey-high bank, drawn as a face. NEEDS A RELEASE BAKE. Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. I guess this bridge needs special bridge model. This archway only suggests it

Triage 2026-11-07 (map-edit coordinator): another track's: sides FIX.296/MAPEDIT.117.

Capture rooms: 7013

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Water pools still have square stepped corners at east/south and no visible blocker marking the blocked east/south exits.

Look at: 7013 east and south side views at water level

Pictures:
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-play-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-side-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-side-south.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-up.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-overview.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.111/7013-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Blank sides and banked water edges landed (e513ffc75, d71fbf52c); verified 2026-11-27 failed: pools at 7013 still have square stepped corners E/S and nothing marks the blocked exits. Owner: other: water edges and blocked-exit marks. Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.794, FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit package 2026-12-21

One part belongs to FIX.375; see its note of 2026-12-21.

It waits for a model. 7013. The user, 2026-11-02: "I guess this bridge needs special bridge model. This archway only suggests it". No row was found. The gap of 3.5 on the south side is in the note to FIX.375.

## Status 2026-12-23

Waits on the user: whether to order a bridge model for 7013.

## Question for the user

- Order a bridge model for 7013, whose archway only suggests a bridge? Recommended: yes.

## Answer 2026-12-23

The user, 2026-12-23: "about 4, room 7013 - yes, if needed. And remove the stupid archway in open, i thought we got rid of all of them". The gateway is FIX.1610 (24 such arches in the world). The bridge the words name is the room above, 7014 A Natural Bridge, already drawn as one mass of rock by the client's natural bridge build: no model is ordered now; look at the picture after the bake, order prop:bridge-natural-rock only if it reads badly.

## Outcome 2026-12-23: waits

FIX.1610 takes the gateway away; then a picture of 7013 decides whether 7014's natural bridge needs a model

## Outcome 2026-12-24: met

The gateway was FIX.1610; the picture also decides whether 7014's natural bridge needs a model. On main since b0bf5cc589 or later (checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
