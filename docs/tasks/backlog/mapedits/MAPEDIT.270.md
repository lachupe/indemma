---
id: "MAPEDIT.270"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "940315a550a4626a5a3c1be9829d9b54"
requested_at: "2026-10-31T23:23:06Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.270 — exit down is flickering

## Request and captured context

```json
{
  "context": {
    "current_room": "1983",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1983"
  },
  "created_at": "2026-10-31T23:23:06Z",
  "description": "exit down is flickering",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "940315a550a4626a5a3c1be9829d9b54",
  "rooms": [
    {
      "authored": {
        "centre": [
          111.0,
          -83.0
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
          111.0,
          -83.0,
          1.29500675201416
        ]
      },
      "key": "fp:c7f8016b1700",
      "map_id": "1983",
      "mmapper_cell": [
        111,
        -83,
        0
      ],
      "name": "In a Tree House"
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

Not geometry: routed to a flicker bug (exit down in a tree house), for a fix ticket after the batch. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.
Outcome 2026-11-07 (batch e3-shire, branch mapedit/1107-e3-shire): not a geometry edit; no map line written. Pictures of 1983 and 1982 (off screen, noon): 1983 In a Tree House shows only a lone "↓" arrow (SteadyLabel) on its plank floor at the south edge, and no flight; 1982 An Ancient Tree (the way down's lower room, one cell south, floor 3.72 against 1983's 6.00: a 2.3 drop, and 1982 is a pit 1.8 under its south neighbour 1981) shows only an "↑" arrow and no flight toward 1983. The flicker is most likely the arrow's outlined quad z-fighting the plank floor, or the way's pieces missing/overlapping; a still cannot prove it. Filed as FIX.387 with the findings, the two likely causes and the acceptance (no flicker; the one narrow flight in the lower room, or a stated reason). Left: the fix itself (code, FIX.387). Undo: none. Visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Root cause (2026-12-02)

Covered by FIX.795, FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Superseded 2026-12-11 by FIX.795

The way up or down in room 1983 (exit down flickering) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
