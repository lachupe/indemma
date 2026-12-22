---
id: "MAPEDIT.344"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e13fd35244c83285dd1fc65083a3789"
requested_at: "2026-11-07T00:17:37Z"
closed: "2026-12-12"
---

# MAPEDIT.344 — in this rooms there are circles of stones marking exits down. Replace the entrance to the exit d

## Request and captured context

```json
{
  "context": {
    "current_room": "17445",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17445"
  },
  "created_at": "2026-11-07T00:17:37Z",
  "description": "in this rooms there are circles of stones marking exits down. Replace the entrance to the exit d",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9e13fd35244c83285dd1fc65083a3789",
  "rooms": [
    {
      "authored": {
        "centre": [
          183,
          -120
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
          183,
          -120,
          1.59561824798584
        ]
      },
      "key": "mume:1519437",
      "map_id": "17445",
      "mmapper_cell": [
        183,
        -120,
        0
      ],
      "name": "On the Top of a Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:17:42.628Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): waits for a model: no stone-circle model exists (model request row); the tombs keep their stair for now. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): another track's: model request FEAT.178.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
