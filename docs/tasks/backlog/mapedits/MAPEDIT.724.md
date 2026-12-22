---
id: "MAPEDIT.724"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0f71d90711b42fb8a20585288513d51c"
requested_at: "2026-11-14T15:54:03Z"
closed: "2026-12-12"
---

# MAPEDIT.724 — tie western part of the bridge to the northern bit of the room at least a bit.

## Request and captured context

```json
{
  "context": {
    "current_room": "3474",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3474"
  },
  "created_at": "2026-11-14T15:54:03Z",
  "description": "tie western part of the bridge to the northern bit of the room at least a bit.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0f71d90711b42fb8a20585288513d51c",
  "rooms": [
    {
      "authored": {
        "centre": [
          237,
          -67.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          237,
          -67,
          1.55060875415802
        ]
      },
      "key": "mume:12627409",
      "map_id": "3474",
      "mmapper_cell": [
        237,
        -67,
        0
      ],
      "name": "A Rickety Rope Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:54:09.204Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code, not hand data. A Rickety Rope Bridge 3474 (237,-67.25, half a cell deep) and A Path to an Old Rope Bridge 3475 (237,-66.75) are already squeezed into one cell by batch 3 (MAPEDIT.665); the user now wants the bridge's western end tied to the path's room ("the northern bit of the room"), i.e. the bridge deck should meet the bank of the north half. The bridge is a deck on the bridge-ends stage (tools/bridge_ends_probe.gd, settle_surface() deck) whose west end ends at the cell edge rather than reaching the bank of the trail room north of it. Suggested fix: extend the deck's west end to the neighbouring room's bank (bridge tie-in in the bridge ends / deck step), not a hand position. Left open.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
