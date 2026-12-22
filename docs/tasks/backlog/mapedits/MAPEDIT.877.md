---
id: "MAPEDIT.877"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bc597e927a7e3d8077e9577cd124fd5f"
requested_at: "2026-11-16T21:09:51Z"
landed: "141aade6be2e 2026-12-10"
asked_user: "2026-12-16 141aade6be2e 142f70e730f375f6 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.792"
closed: "2026-12-21"
---

# MAPEDIT.877 — probably double. The room is completelly covered by trees, which do not fade away.

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-11-16T21:09:51Z",
  "description": "probably double. The room is completelly covered by trees, which do not fade away.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bc597e927a7e3d8077e9577cd124fd5f",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -57.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.277853012085
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:10:06.020Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-2237.json):

> Just wrote a follow up ticket as well. Fading works. But why are there trees in the first place?

Capture rooms: 8343

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit 0b3f770de: Acceptance 2026-11-17-2237 applied: 6 done, MAPEDIT.877 broken; BUT stage_note: accepta
- the branch field was: fix/view-fade

## Fixed 2026-12-10 (fix/closer-fade, landed 6791bdf15a)

The forest-edge thicket closes the side, so it is marked CLOSING and fades like a wall in the camera cone instead of
hiding the figure; it is no longer removed (ADR 0311, FIX.314). Test closer_sight_smoke.

## Superseded 2026-12-21 by MAPEDIT.792

The fade landed; MAPEDIT.792 quotes the remaining ask: 'Fading works. But why are there trees in the first place?' Audit 2026-12-21, reviewed by Fable.
