---
id: "MAPEDIT.672"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "766a9607297fdf753cb298bc333a21df"
requested_at: "2026-11-13T21:06:06Z"
---

# MAPEDIT.672 — this should be ruins of a citadel.

## Request and captured context

```json
{
  "context": {
    "current_room": "4574",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4574"
  },
  "created_at": "2026-11-13T21:06:06Z",
  "description": "this should be ruins of a citadel.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "766a9607297fdf753cb298bc333a21df",
  "rooms": [
    {
      "authored": {
        "centre": [
          234.0,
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
          234.0,
          -81.0,
          2.05927300453186
        ]
      },
      "key": "mume:13768167",
      "map_id": "4574",
      "mmapper_cell": [
        234,
        -81,
        0
      ],
      "name": "Ruins of a Citadel"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Partly done: the cellar below is a ruined Dunedain stair-head site (instances_hand, MAPEDIT.671). The ruined citadel itself above (fallen moss-grown stone blocks in a circle round a 30-yard pit) has no model: it waits on the row `building:numenorean-fort-ruined` (raised to P2, this ticket added) or `module:numenorean-wall-ruined-run`, both briefed, not made. Visual acceptance: pending.

See also (ticket cleanup 2026-12-01): MAPEDIT.726 (better entrances; ruins of a citadel asked again) and MAPEDIT.932 (still, no ruins? Citadel?, a later re-report). Same room, related ask: the verifier judges them together.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user
