---
id: "MAPEDIT.974"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a7bfa1d0a4cddd45058bea9a711012e9"
requested_at: "2026-11-17T22:20:46Z"
---

# MAPEDIT.974 — also missing walls

## Request and captured context

```json
{
  "context": {
    "current_room": "14144",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14144"
  },
  "created_at": "2026-11-17T22:20:46Z",
  "description": "also missing walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a7bfa1d0a4cddd45058bea9a711012e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          311,
          -210
        ],
        "frame": "space:in-a-small-encampment",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:in-a-small-encampment",
        "position": [
          311,
          -210,
          0
        ]
      },
      "key": "mume:16182162",
      "map_id": "14144",
      "mmapper_cell": [
        311,
        -210,
        0
      ],
      "name": "Inside the Chief's Hut"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:20:49.014Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

Likely the same cause as the red flag MAPEDIT.953 (rooms drawn small behind a way-in look that no builder stands, so no walls; fix/outpost-walls-953, package m1118a). Check this room after that lands; if walls are still missing, it is a second cause.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the encampment's hut rooms walled from inside (7793f3940). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: the encampment's hut rooms walled from inside (7793f3940); no new edit.
Capture rooms: 14144

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per 7793f3940; pictures to confirm

## Status 2026-12-23

Checked in the baked data of today: it looks met. N/E/S closed stone mannish kit, W hidden door in kit wall; house_model frame 'krrr' Owed: a picture after the next bake (guard tests/test_side_small.py, tests/side_draw_smoke.gd).
