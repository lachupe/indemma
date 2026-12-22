---
id: "MAPEDIT.732"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3596b7ee1f5d3b83f99a950680a23479"
requested_at: "2026-11-14T16:04:59Z"
closed: "2026-12-12"
---

# MAPEDIT.732 — I am quite sure again, east is a normal door, not a secret. Double check!

## Request and captured context

```json
{
  "context": {
    "current_room": "5096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5096"
  },
  "created_at": "2026-11-14T16:04:59Z",
  "description": "I am quite sure again, east is a normal door, not a secret. Double check!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3596b7ee1f5d3b83f99a950680a23479",
  "rooms": [
    {
      "authored": {
        "centre": [
          267,
          -84
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          267,
          -84,
          -1
        ]
      },
      "key": "mume:2215798",
      "map_id": "5096",
      "mmapper_cell": [
        267,
        -85,
        0
      ],
      "name": "The Dungeon"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:05:04.506Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main by the rule: FIX.512 (366df23ff, decided by Fable 2026-11-14, naming MAPEDIT.732-734) draws a nameless door in a built wall as the kit's door, no flush slab; 5096 east is such a door; no hand line.
Capture rooms: 5096 5097

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per 366df23ff (FIX.512, names MAPEDIT.732); pictures to confirm

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
