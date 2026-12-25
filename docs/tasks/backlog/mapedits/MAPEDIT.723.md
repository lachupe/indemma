---
id: "MAPEDIT.723"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7d664d9906937bd10b7dc0979e0a0493"
requested_at: "2026-11-14T15:52:38Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.723 — draw the binding connection to the wesr as this trail connection.

## Request and captured context

```json
{
  "context": {
    "current_room": "4920",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4920"
  },
  "created_at": "2026-11-14T15:52:38Z",
  "description": "draw the binding connection to the wesr as this trail connection.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7d664d9906937bd10b7dc0979e0a0493",
  "rooms": [
    {
      "authored": {
        "centre": [
          237,
          -65.5
        ],
        "frame": "",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          237,
          -66,
          2.07370924949646
        ]
      },
      "key": "mume:14441248",
      "map_id": "4920",
      "mmapper_cell": [
        237,
        -65,
        0
      ],
      "name": "A Trail along the Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:52:43.665Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code, not hand data; the same ask as MAPEDIT.666 (batch 3 put the trail back: "code: a way between rooms that do not meet"). A Trail along the Hills 4920 (237,-65.5) has a west way (ROAD) to A Lost Trail 4921 four cells away; ExitLines.jump() marks it as a way between rooms that do not meet and it is drawn as an arrow. The user wants such a way drawn as a trail connection, a path on the ground between the two rooms' edges. Suggested fix: a drawn trail for a flagged ROAD/trail exit that jumps (a hand `trail` line or a rule for ROAD jumps under a length), then no arrow. Left open.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Status 2026-12-23

Checked in the baked data of today: it looks met. 4920 west road is trail class, 4921 2 cells of land away, under FAR_GAP 3 so trail_rooms.far_pairs() paints it. Rule read, paint not read. tests/test_trail_paint.py (rule) Owed: a picture after the next bake (picture west-trail:4920:orbit:270:0.8:40).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
