---
id: "MAPEDIT.165"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.165"
owner: "unassigned"
request_id: "d08c84599e17e13ae8849d70ce54c98c"
requested_at: "2026-10-28T22:01:29Z"
closed: "2026-12-16"
---

# MAPEDIT.165 — this room may actually go to its actual below the bridge posiotion below 15549

## Request and captured context

```json
{
  "context": {
    "current_room": "15549",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15549"
  },
  "created_at": "2026-10-28T22:01:29Z",
  "description": "this room may actually go to its actual below the bridge posiotion below 15549",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d08c84599e17e13ae8849d70ce54c98c",
  "rooms": [
    {
      "authored": {
        "centre": [
          374.0,
          -94.0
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
          374.0,
          -94.0,
          2.36413049697876
        ]
      },
      "key": "mume:15102334",
      "map_id": "15549",
      "mmapper_cell": [
        374,
        -94,
        0
      ],
      "name": "An Old Stone Bridge"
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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): Left, not applied. The hand lines are written and trialled as tools/place_by_hand/hand_20261107_e4_redhorn_165.json.held (Below the Bridge 66719 at 374,-94 under the Old Stone Bridge 15549, taken out of space:savage-garden): the capture shows the river running under the deck and found_refresh.sh holds, but a 66719 that leaves the Savage Garden patch makes the rule refit the patch (the Ruins of a Keep become a portal, the Ruined Stable a 0.44-scaled miniature) and brings 2 new arrows (An Overgrown Stone Well 77054 west / Overgrown Castle Yard 77055 east). Not in the batch's spec; the integrator may apply that spec only if it accepts those 2 arrows. Track: Savage Garden patch fit (space rule), then re-apply. Undo: do not apply the spec. Visual acceptance: pending.
Follow-up 2026-11-08: the Savage Garden refit (2 arrows at 77054/77055 when 66719 leaves) is filed as FIX.391.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): spec exists but held (hand_20261107_e4_redhorn_165.json.held): moving 66719 refits the Savage Garden patch (2 new arrows, FIX.391); not simple. Not staged.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.
