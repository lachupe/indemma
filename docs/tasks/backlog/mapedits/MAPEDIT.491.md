---
id: "MAPEDIT.491"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "712e84e8c08f6211093ff960699324e9"
requested_at: "2026-11-07T17:25:47Z"
closed: "2026-12-12"
---

# MAPEDIT.491 — exit west deserves a note where it leads

## Request and captured context

```json
{
  "context": {
    "current_room": "11684",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11684"
  },
  "created_at": "2026-11-07T17:25:47Z",
  "description": "exit west deserves a note where it leads",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "712e84e8c08f6211093ff960699324e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          224.0,
          -188.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          224.0,
          -188.0,
          2.0
        ]
      },
      "key": "mume:6049569",
      "map_id": "11684",
      "mmapper_cell": [
        225,
        -184,
        0
      ],
      "name": "The Intersection"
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

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a small label naming where a way out leads is FEAT.325 (with MAPEDIT.487, 908).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 11684 "The Intersection" (Tharbad, INDOORS): three doors in brick walls (red north, green west, black south), east opens up; the west door (flag DOOR) goes to 11671 "A Dark and Rank Landing".
- Reply: west is the green door to the landing 11671.
- FEAT.325 (open) covers the label for ways out of a place (MAPEDIT.487, 491, 908); nothing more is filed here.
