---
id: "MAPEDIT.413"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "90e355ed3ab0c53390a7d78e4b0220de"
requested_at: "2026-11-07T01:17:17Z"
closed: "2026-12-12"
---

# MAPEDIT.413 — the bridge is annoyingly flickering, it is drawn twice or something

## Request and captured context

```json
{
  "context": {
    "current_room": "116166",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116166"
  },
  "created_at": "2026-11-07T01:17:17Z",
  "description": "the bridge is annoyingly flickering, it is drawn twice or something",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "90e355ed3ab0c53390a7d78e4b0220de",
  "rooms": [
    {
      "authored": {
        "centre": [
          237,
          -166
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
          237,
          -166,
          0.644521713256836
        ]
      },
      "key": "mume:15153584",
      "map_id": "116166",
      "mmapper_cell": [
        237,
        -166,
        0
      ],
      "name": "On the Mighty Tree Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:36:13.780Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.378.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.378 (open); stays open until that fix lands.

FIX.525, 2026-11-20 (branch fix/525-bridge-flicker): the cause (the trunk stand-in's bark and walk at one height) removed for every deck
look; see FIX.378. Should close it once landed; needs the user's look.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Done on main: FIX.525 (2927e64a5, "a deck has one walking surface") removed the cause: the trunk stand-in's bark top and walk at one height (176 faces of two materials). Staged shots for the user's live look (flicker shows only in motion); FIX.525 notes a way's head from 11372 meeting the deck's east end (2-4 faces) as its remainder.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, see the worker note 2026-12-01

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
