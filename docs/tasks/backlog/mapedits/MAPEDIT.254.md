---
id: "MAPEDIT.254"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "37b3ace28e98c415c56fbfaa31c92fd5"
requested_at: "2026-10-31T23:03:28Z"
closed: "2026-12-12"
---

# MAPEDIT.254 — south is a village, not a tower. Needs its own icon. This gate icon is also quite silly - it stands 

## Request and captured context

```json
{
  "context": {
    "current_room": "110537",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110537"
  },
  "created_at": "2026-10-31T23:03:28Z",
  "description": "south is a village, not a tower. Needs its own icon. This gate icon is also quite silly - it stands in the middle of the room, which hold the instance (village)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "37b3ace28e98c415c56fbfaa31c92fd5",
  "rooms": [
    {
      "authored": {
        "centre": [
          63.0,
          -90.0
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
          63.0,
          -90.0,
          1.70049250125885
        ]
      },
      "key": "mume:15647029",
      "map_id": "110537",
      "mmapper_cell": [
        63,
        -90,
        0
      ],
      "name": "Flattened Grasses"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.177 (village entrance look and icon). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.177.

Model request: `building:village-entrance-icon` (requested, P2) in docs/model-requests.md (2026-11-15)

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:village-entrance-icon`
- Classification: ALREADY-WANTED
- Place: map room 110537 Flattened Grasses (the Grey Havens), a village to its south
- Culture: Men of Eriador (the Grey Havens hinterland village, Mannish)
- Tone: quiet, rural, muted
- Existing models checked: request list row building:village-entrance-icon (requested, P2); icon:stoor-village-valley and the houses-1123 hamlets are other cultures; not checked in keep/
- Verdict: Row exists with MAPEDIT.254 in its ticket cell. Group with 719.
- Importance: P2

Waits on model: building:village-entrance-icon

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
