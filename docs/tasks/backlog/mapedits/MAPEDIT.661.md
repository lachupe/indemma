---
id: "MAPEDIT.661"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6b96e9f2ec81c9e19f884b083cc607bf"
requested_at: "2026-11-13T20:50:44Z"
closed: "2026-12-12"
---

# MAPEDIT.661 — where is the HILL the room name literally states?

## Request and captured context

```json
{
  "context": {
    "current_room": "4925",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4925"
  },
  "created_at": "2026-11-13T20:50:44Z",
  "description": "where is the HILL the room name literally states?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6b96e9f2ec81c9e19f884b083cc607bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          236.0,
          -64.0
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
          236.0,
          -64.0,
          2.31402850151062
        ]
      },
      "key": "mume:2543186",
      "map_id": "4925",
      "mmapper_cell": [
        236,
        -64,
        0
      ],
      "name": "A Large Tree on Top of a Hill"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Partly fixed (heights); the class put back. A Large Tree on Top of a Hill 4925 stood at 10.6, under its north and east neighbours (115023 11.5, 4918 12.5): HS.660-662 make it a top over Trail around the Hills 101323 (at least 2), An Overgrown Trail around the Hills 115023 and In among the Hills 4918 (at least 1 each), and HS.663 keeps Over the Hills 4919 above it ("This hill is much higher than the rest of them ... down toward the south one giant tree"). Left open: a hill the room's name states drawn from the words for any room is FIX.499. Undo: drop HS.660-663 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
