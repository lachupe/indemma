---
id: "MAPEDIT.857"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fb712fea7a14c525a8e979fee544df78"
requested_at: "2026-11-16T21:01:09Z"
closed: "2026-12-12"
---

# MAPEDIT.857 — northern wall is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "96845",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "96845"
  },
  "created_at": "2026-11-16T21:01:09Z",
  "description": "northern wall is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fb712fea7a14c525a8e979fee544df78",
  "rooms": [
    {
      "authored": {
        "centre": [
          392,
          -26
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          392,
          -26,
          -2
        ]
      },
      "key": "mume:1647928",
      "map_id": "96845",
      "mmapper_cell": [
        392,
        -24,
        0
      ],
      "name": "Warrior Training Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:01:14.711Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Not fixed on mapedit/batch-854: the Warrior Training Yard 96845 moved 2 west (MAPEDIT.859); its north side is the door of the legend home 96846 in an open outdoor side, so no wall stands beside the door. A wall along a side with a way is door/wall code (not a hand side kind: side_kinds lines take only closed sides); left for the doors/walls owners. Check after the landing.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 96845's north side is a white wall with its door (o857). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

## Triage 2026-11-30

Verdict a (fixed by another branch): The record's own look 2026-11-22 (walls worker, main 52f6d13ec, off-screen): '96845's north side is a white wall with its door', fixed by earlier landings; no commit named, no later verification. Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-11-30: The record's own look 2026-11-22 (walls worker, main 52f6d13ec, off-screen): '96845's north side is a white wall with its door', fixed by earlier land

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
