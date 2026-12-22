---
id: "MAPEDIT.709"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "af26396748f5d3e87e68cb54fdc8954e"
requested_at: "2026-11-13T21:59:35Z"
closed: "2026-12-16"
---

# MAPEDIT.709 — why is the archway west inserted without walls?

## Request and captured context

```json
{
  "context": {
    "current_room": "34062",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "34062"
  },
  "created_at": "2026-11-13T21:59:35Z",
  "description": "why is the archway west inserted without walls?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "af26396748f5d3e87e68cb54fdc8954e",
  "rooms": [
    {
      "authored": {
        "centre": [
          137.0,
          -207.0
        ],
        "frame": "space:moria",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:moria",
        "position": [
          137.0,
          -207.0,
          1.0
        ]
      },
      "key": "mume:4264416",
      "map_id": "34062",
      "mmapper_cell": [
        137,
        -207,
        0
      ],
      "name": "First Hall of Moria"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): the free-standing archway on the open side between First Hall of Moria 34062 (west) and 34063 is gone: it came from 34063's words "the roof soars high above, supported by lofty arches", arches that hold the roof, not a doorway; the kind archway is suppressed in 34063 (spec tools/place_by_hand/hand_20261114_moria_hall.json). Decided by Fable, 2026-11-14: take the archway out; walls round it would close the hall's passage west. Undo: drop the spec's line. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> May be solved. west there is no archway now. However the exit east is broken, the archway is sinking in terrain.
> Why do this halls have this terrain at all?

Capture rooms: 34062

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_moria_hall.json; BUT stage_note: acceptance 2026-11-14: broken, see the record

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.
