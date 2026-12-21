---
id: "MAPEDIT.937"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "3af16f8af35b77648d264a52785974f6"
requested_at: "2026-11-17T15:16:30Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:20Z"}
---

# MAPEDIT.937 — the entrance north is not great. almost unrecognizable

## Request and captured context

```json
{
  "context": {
    "current_room": "8301",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8301"
  },
  "created_at": "2026-11-17T15:16:30Z",
  "description": "the entrance north is not great. almost unrecognizable",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3af16f8af35b77648d264a52785974f6",
  "rooms": [
    {
      "authored": {
        "centre": [
          464,
          -58
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          464,
          -58,
          4.88960599899292
        ]
      },
      "key": "mume:543206",
      "map_id": "8301",
      "mmapper_cell": [
        464,
        -58,
        0
      ],
      "name": "Road through the Lower Pass"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:16:36.305Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:hidden-valley-2's way in from Road through the Lower Pass 8301 north is a small cave mouth (icon cave, 0.375 a side) against the road's north side ("a small tunnel behind a rock"), not a door mark. Spec tools/place_by_hand/hand_20261119_lower_pass.json (applied --force over the layout batch's entry). Undo: drop the space entry, apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Nope, totally unrecognisable and nothing opens on open exit

Capture rooms: 8301

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261119_lower_pass.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119

## Map-edit package 2026-12-21

One part belongs to FIX.1193; see its note of 2026-12-21.
