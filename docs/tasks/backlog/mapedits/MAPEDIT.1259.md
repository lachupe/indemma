---
id: "MAPEDIT.1259"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c94bf83719291c4e718b767eda33ba31"
requested_at: "2026-11-28T00:25:01Z"
stage: "user"
branch: "mapedit/troll-caves-1129@f8cf87f2d"
stage_note: "verified by shots 2026-11-30: Troll Home 118892 is less drawn out to the north and joins the cavern around it."
---

# MAPEDIT.1259 — this room does not have to be that expanded to the north. could be just a normal room

## Request and captured context

```json
{
  "context": {
    "current_room": "118892",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118892"
  },
  "created_at": "2026-11-28T00:25:01Z",
  "description": "this room does not have to be that expanded to the north. could be just a normal room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "c94bf83719291c4e718b767eda33ba31",
  "rooms": [
    {
      "authored": {
        "centre": [
          386,
          -120
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          386,
          -120,
          -1
        ]
      },
      "key": "mume:1304440",
      "map_id": "118892",
      "mmapper_cell": [
        385,
        -121,
        0
      ],
      "name": "Troll Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:25:09.179Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/mapedit_1129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. Troll Home 118892 one cell south, (386,-120) to (386,-121), a normal room right against Expansive Cavern 118889 (its door south); no cell of cave between them. Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/mapedit_1129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.
