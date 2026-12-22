---
id: "MAPEDIT.711"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d1249c2f659f1b13f9fcc9e7339e73f7"
requested_at: "2026-11-13T22:04:15Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.711 — scale down the stair and the gate by 30%

## Request and captured context

```json
{
  "context": {
    "current_room": "16350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16350"
  },
  "created_at": "2026-11-13T22:04:15Z",
  "description": "scale down the stair and the gate by 30%",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d1249c2f659f1b13f9fcc9e7339e73f7",
  "rooms": [
    {
      "authored": {
        "centre": [
          389.18798828125,
          -155.0
        ],
        "frame": "space:the-east-gate-of-moria",
        "size": [
          0.625,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          389.0,
          -155.0,
          13.3554782867432
        ]
      },
      "key": "mume:11552335",
      "map_id": "16350",
      "mmapper_cell": [
        389,
        -155,
        0
      ],
      "name": "Threshold of Moria"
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

Triage 2026-11-14 (arch): put back. Decided by Fable, 2026-11-14: the gate 30% smaller now (the Portal's `sized` 11.0 -> 7.7 and `sink` 0.71 -> 0.48, the model's own platform 0.76 at 11 scaled, less 0.05), the stair later. Not done in this batch: the gate's Portal lives in space:moria's `portals` in data/overlays/layout_hand.json, which no spec owns (a spec of space:moria would take over its list of about 160 rooms), and tests/great_gates_smoke.gd pins the size 11; the lead can make that one hand edit. The marble stair is laid between the Threshold's ground and the terrace a storey up and has no scale field: scaling it is code (a way model's scale) or a lower terrace, which moves what the user accepted on 2026-10-21. Status open.

Epic: FEAT.272 (exits down and up), 2026-11-17

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): skipped: needs one hand edit of space:moria's `portals` in data/overlays/layout_hand.json (the gate 11.0 -> 7.7, sink 0.71 -> 0.48, decided by Fable 2026-11-14) which no spec owns, and tests/great_gates_smoke.gd pins size 11; not a place_by_hand spec line.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Superseded 2026-12-11 by FIX.795

The way up or down in room 16350 (stair and gate too big for the room) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
