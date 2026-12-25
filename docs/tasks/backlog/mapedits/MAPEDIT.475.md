---
id: "MAPEDIT.475"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b0f0c94d63110ccc49a7e44f15871b27"
requested_at: "2026-11-07T17:13:53Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.475 — this and thje whole like n, 2n, s somehow drowned in gray padding for the zone or something

## Request and captured context

```json
{
  "context": {
    "current_room": "11511",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11511"
  },
  "created_at": "2026-11-07T17:13:53Z",
  "description": "this and thje whole like n, 2n, s somehow drowned in gray padding for the zone or something",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b0f0c94d63110ccc49a7e44f15871b27",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -195.25
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210.0,
          -195.0,
          0.0
        ]
      },
      "key": "mume:15847432",
      "map_id": "11511",
      "mmapper_cell": [
        210,
        -196,
        0
      ],
      "name": "Shadows' Street"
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

Triage 2026-11-14 (arch): needs a look before any edit, put back open. The grey padding is not visible in the data: Shadows' Street 11518/11511 (and Main Street 11517/11512) are squeezed half cells by MAPEDIT.419's own ask, and the 11-07 triage (E6) proposed unsqueezing them, which would undo 419. Off-screen captures show the data collection dialog over the room (FIX.514), so no picture today; after FIX.514 a capture of 11511 decides between unsqueezing and a renderer FIX for what the half cells leave.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. Not decidable. Suspect: 11511 east side lays 55 grey "block" pieces about 0.6 high (rgb ~95,90,80), the likely grey padding if it still shows. Gate tower work of 12-22/23 is nearby. guard: none Owed: a picture after the next bake (MAPEDIT_475:11511:orbit:0:0.8:50; if grey, FIX for the ruined-wall block course along instance sides).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
