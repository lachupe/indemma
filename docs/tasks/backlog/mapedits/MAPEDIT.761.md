---
id: "MAPEDIT.761"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bd8138e5a24f282115e1176d2b3201ac"
requested_at: "2026-11-14T18:20:33Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 f706f184c50af3c5 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.761 — Where is out L generated model for the causeway???

## Request and captured context

```json
{
  "context": {
    "current_room": "12133",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12133"
  },
  "created_at": "2026-11-14T18:20:33Z",
  "description": "Where is out L generated model for the causeway???",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bd8138e5a24f282115e1176d2b3201ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          279,
          -170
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
          279,
          -170,
          0.605891287326813
        ]
      },
      "key": "mume:9889646",
      "map_id": "12133",
      "mmapper_cell": [
        279,
        -170,
        0
      ],
      "name": "On the Great Causeway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:20:41.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Waits on model: building:dwarven-causeway-whole (docs/model-requests.md). The installed corner prop:dwarven-causeway-corner is not used: it does not fit the grid (its arms run 4.35 m off the cell's middle), decided by Fable 2026-11-15 (FEAT.120), so 12133 keeps the built stone L until the whole-causeway model is made (FEAT.255).

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `building:dwarven-causeway-whole`
- Classification: ALREADY-WANTED
- Place: map room 12133 On the Great Causeway (Eregion), with 12139, 12138, 12132 and the rooms under them
- Culture: dwarven (built by the dwarves of Khazad-dum for Eregion, under the elven lords of Ost-in-Edhil)
- Tone: ancient, battered but strong, monumental
- Existing models checked: request list row building:dwarven-causeway-whole; installed pieces prop:dwarven-causeway-span and -corner (they do not fit the grid, FEAT.120); not checked in keep/
- Verdict: Row exists (requested, picture prompt 31 of kits study 2); MAPEDIT.761 added to its ticket cell. 12133 keeps the built stone L until the whole-causeway model is made (FEAT.255). Place study first: it is a landmark gem.
- Importance: P2

## Map-edit package 2026-12-21

It waits for a model. 12133. Row building:dwarven-causeway-whole, owners FEAT.255 and FEAT.120.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
