---
id: "MAPEDIT.143"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.143"
owner: "unassigned"
request_id: "01efc2f1e2265791b2fb36cb6d16444c"
requested_at: "2026-10-26T16:31:17Z"
closed: "2026-12-16"
---

# MAPEDIT.143 — this room makes it very hard to recognize that there is no way S and E

## Request and captured context

```json
{
  "context": {
    "current_room": "15177",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15177"
  },
  "created_at": "2026-10-26T16:31:17Z",
  "description": "this room makes it very hard to recognize that there is no way S and E",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "01efc2f1e2265791b2fb36cb6d16444c",
  "rooms": [
    {
      "authored": {
        "centre": [
          371.0,
          -145.0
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
          371.0,
          -145.0,
          21.6032600402832
        ]
      },
      "key": "mume:303809",
      "map_id": "15177",
      "mmapper_cell": [
        371,
        -145,
        0
      ],
      "name": "Misty Mountains"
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

Triage 2026-11-07 (map-edit coordinator): another track's: sides.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o143): south and east are cliff faces with boulders on a mountain; reads closed-ish. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed; a closed side that reads open-looking is the FIX.568 class (one rule for all closed sides, not a hand edit per room).
