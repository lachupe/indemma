---
id: "MAPEDIT.214"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1b00a7c8d8476b5a8b1d52eefb9ba325"
requested_at: "2026-10-31T13:38:52Z"
closed: "2026-12-12"
---

# MAPEDIT.214 — for some reason this bridge is flaking all the time when the camera is moved, or character moves. Lo

## Request and captured context

```json
{
  "context": {
    "current_room": "902",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "902"
  },
  "created_at": "2026-10-31T13:38:52Z",
  "description": "for some reason this bridge is flaking all the time when the camera is moved, or character moves. Looks like there is some ground collision or its drawn twice",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1b00a7c8d8476b5a8b1d52eefb9ba325",
  "rooms": [
    {
      "authored": {
        "centre": [
          66.0,
          -61.0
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
          66.0,
          -61.0,
          0.214000001549721
        ]
      },
      "key": "mume:5623261",
      "map_id": "902",
      "mmapper_cell": [
        66,
        -61,
        0
      ],
      "name": "A Trunk Bridge over the Tributary"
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

## Batch 2026-10-31

Routed to the water track (BAKE.5) with FIX.293: the bridge deck flickering against the ground under it.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.293 (done); stays open until that fix lands.

FIX.525, 2026-11-20 (branch fix/525-bridge-flicker): 902 A Trunk Bridge over the Tributary is drawn as the one-trunk stand-in, whose bark
and worn walk lay at one height (the flaking); fixed for every deck look, and the land at its ends kept under its top. Should close it
once landed; needs the user's look (two angles).

Worker 2026-12-01 (branch mapedit/land-rest-1201): staged shots: FIX.525 (the trunk bridge's bark and walk at one height, 902 named in it) is done on main; judge the bridge from two angles.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: (none)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
