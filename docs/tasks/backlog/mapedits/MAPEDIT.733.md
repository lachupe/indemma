---
id: "MAPEDIT.733"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a99a3c71c842b27683a3f3d100a9d2a8"
requested_at: "2026-11-14T16:09:34Z"
closed: "2026-12-12"
---

# MAPEDIT.733 — north is FOR SURE not secret exit. Research, why we have walls covering exits

## Request and captured context

```json
{
  "context": {
    "current_room": "5098",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5098"
  },
  "created_at": "2026-11-14T16:09:34Z",
  "description": "north is FOR SURE not secret exit. Research, why we have walls covering exits",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a99a3c71c842b27683a3f3d100a9d2a8",
  "rooms": [
    {
      "authored": {
        "centre": [
          266,
          -86
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          266,
          -86,
          0
        ]
      },
      "key": "mume:10195447",
      "map_id": "5098",
      "mmapper_cell": [
        266,
        -86,
        0
      ],
      "name": "The Kitchen and Stores"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:09:39.942Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Done already on main by the rule: FIX.512 (366df23ff, decided by Fable 2026-11-14, naming MAPEDIT.732-734) draws a nameless door in a built wall, HIDDEN or not, as the kit's door, no flush slab. 5098 north (End of Hallway 5092, "a small broken door to the south") is such a door; the map flags it HIDDEN, so it shows once found or with Discovery off. Staged shots, as MAPEDIT.732.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done already on main (see the record's 2026-12-01 note)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
