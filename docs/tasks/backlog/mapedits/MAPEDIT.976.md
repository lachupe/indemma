---
id: "MAPEDIT.976"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "043c3c43035831c3ab9958754d0c010d"
requested_at: "2026-11-17T22:20:49Z"
stage: "user"
stage_note: "verified by shots 2026-11-28: palisade fence now stands on the west, south and east sides, matching the camp fence, with the wattle fence and gate north (14147-close.png, 14147-overview.png)"
---

# MAPEDIT.976 — also missing walls

## Request and captured context

```json
{
  "context": {
    "current_room": "14147",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14147"
  },
  "created_at": "2026-11-17T22:20:49Z",
  "description": "also missing walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "043c3c43035831c3ab9958754d0c010d",
  "rooms": [
    {
      "authored": {
        "centre": [
          310,
          -211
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
          310,
          -211,
          0
        ]
      },
      "key": "mume:7793483",
      "map_id": "14147",
      "mmapper_cell": [
        310,
        -211,
        0
      ],
      "name": "In a Paddock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:20:55.022Z"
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

## Research 2026-11-18 (green-banks-546 session, read-only; no picture)

14147 "In a Paddock" (FIELD, space:in-a-small-encampment, display portal) is not held by any model (not MAPEDIT.953's cause nor the
huts'): the bake lays kit walls on its three closed sides (east, south, west; tools/place_walls_census.py: bucket "kit", gaps 1.5 east
and west). Its words name a paddock with troughs and stored trunks, no wall. Why the user sees no walls cannot be told without a picture
(the kit walls may stand drawn, faded, or a paddock may want a fence rather than a building's wall). Skipped until a picture: the
coordinator's brief, 2026-11-18.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: the Paddock 14147 is closed by a fence and the camp's palisade (o14147). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: the Paddock is closed by a fence and the camp's palisade (walls worker look 2026-11-22, o14147); no new edit.
Capture rooms: 14147

## Acceptance 2026-11-28: broken

The user's words (tools/accept.py, 2026-11-28-1321.json):

> This one still has no walls W, S, E. The room itself needs the same fence as northern exit, or something. 
> SOmething in the game logic just does not cope with this
