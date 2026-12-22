---
id: "MAPEDIT.248"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "12bbce9699a79c46a59b4995883c0beb"
requested_at: "2026-10-31T22:56:32Z"
superseded_by: "MAPEDIT.247"
closed: "2026-12-21"
---

# MAPEDIT.248 — same with the second entrance to the west here - it could also take one full room

## Request and captured context

```json
{
  "context": {
    "current_room": "1358",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1358"
  },
  "created_at": "2026-10-31T22:56:32Z",
  "description": "same with the second entrance to the west here - it could also take one full room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "12bbce9699a79c46a59b4995883c0beb",
  "rooms": [
    {
      "authored": {
        "centre": [
          64.0,
          -81.0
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
          64.0,
          -81.0,
          0.94429349899292
        ]
      },
      "key": "mume:8784039",
      "map_id": "1358",
      "mmapper_cell": [
        64,
        -81,
        0
      ],
      "name": "An Open Courtyard"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): the same house as MAPEDIT.247: the courtyard's west door (1358 west) opens on the house, now [62.5,-81] size 2 x 1 cells (the free cell west of 1358 and the full room west of it), taking one full room more than before. Undo: as MAPEDIT.247. Visual acceptance: pending.

## Batch 2026-11-01

Left out, needs a design call. The house (space:entranceway-inside-a-farmhouse, portal at 63,-81 size 1x1) already holds the one free cell west of An Open Courtyard 1358; the cells west of it (x=62, y -82..-79) all hold world rooms (Overgrown Quarry 108325, A Shack 108324, Apple-Tree 108323, Sand Pit 108299), so no whole free room exists to the west. Which room(s) may the house take over, or may it grow north/south? Nothing written. (Same house as MAPEDIT.247, entered west from 1358.)

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Superseded 2026-12-21 by MAPEDIT.247

The same farmhouse; this is its west door. Audit 2026-12-21, reviewed by Fable.
