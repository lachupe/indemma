---
id: "MAPEDIT.232"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "55eecd3c6bbd2153fa52dd2bf932e183"
requested_at: "2026-10-31T14:38:47Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:57:39Z"}
---

# MAPEDIT.232 — the exit north there does not look passable at all

## Request and captured context

```json
{
  "context": {
    "current_room": "113179",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113179"
  },
  "created_at": "2026-10-31T14:38:47Z",
  "description": "the exit north there does not look passable at all",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "55eecd3c6bbd2153fa52dd2bf932e183",
  "rooms": [
    {
      "authored": {
        "centre": [
          87.0,
          -66.0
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
          87.0,
          -66.0,
          2.65540075302124
        ]
      },
      "key": "mume:3718556",
      "map_id": "113179",
      "mmapper_cell": [
        87,
        -66,
        0
      ],
      "name": "Sloping Ravine"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): cause found in the layout, not in the heights: the 2026-11-01 clash fix had moved the Sloping Ravine 113179 to (88.75,-66), 1.75 cells east under the squeezed rope bridge, so its north way to Barren Hills 113112 (and its west and south ways) were jumps of 3, drawn as arrows. It is back in its own cell (87,-66), full size (the line edited in tools/place_by_hand/hand_20261031_tower_hills.json); the proofs show those six arrows gone and none new (297 to 291). Whether the slope north then reads as a walk follows from the next bake (113112 was 0.5 above 113179 in the 11-07 bake); no height statement written. Undo: put the old line back (at [88.75,-66], size [0.5,1], commit c5106064f). Visual acceptance: pending.

## Batch 2026-10-31

Sloping Ravine 113179's north is a real exit (to 113112), so no closed side is drawn there; whether its slope reads passable is a height question for the next bake (a guess was 113112 at least 0.5 over 113179, not written). Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/heights_hand.json HS.683: Barren Hills 113112 at least 0.5 over the Sloping Ravine 113179, so its way north climbs out as a slope. Undo: drop HS.683. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still quite steep way up, without any path of ledge suggesting there is a way

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o232): a real exit north out of a ravine; a height and path question (heights_hand HS.683), not a wall. Not in this branch. Pictures: ../storage/tmp/walls/before1..3 (arch).

Capture rooms: 113179

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261031_tower_hills.json; BUT stage_note: acceptance 2026-11-20: broken, see the recor
- the branch field was: mapedit/pack-1119
