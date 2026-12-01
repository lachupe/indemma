---
id: "MAPEDIT.1266"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cf9f35a20e6285f438aaa0a6df96bfc3"
requested_at: "2026-11-28T00:34:36Z"
stage: "user"
branch: "mapedit/troll-caves-1129@f8cf87f2d"
stage_note: "verified by shots 2026-11-30: Crawlspace 118929 and its two rooms now stand 2 south inside one wide cavern."
---

# MAPEDIT.1266 — move this 3 rooms (this, 1n and 1ne) exactly 2s

## Request and captured context

```json
{
  "context": {
    "current_room": "118929",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118929"
  },
  "created_at": "2026-11-28T00:34:36Z",
  "description": "move this 3 rooms (this, 1n and 1ne) exactly 2s",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "cf9f35a20e6285f438aaa0a6df96bfc3",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -128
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
          364,
          -128,
          -1
        ]
      },
      "key": "mume:5259802",
      "map_id": "118929",
      "mmapper_cell": [
        366,
        -127,
        0
      ],
      "name": "Crawlspace"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:34:43.475Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/mapedit_1129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. Crawlspace 118929, Cramped Crawlspace 118928 and Round Grotto 118927 exactly two cells south (to (364,-130), (364,-129), (365,-129)); Crawlspace now meets Wide Cavern 118930. Side effect to look at: Round Grotto's sinkhole down to Tunnel in the Deep Earth 118926 (365,-127, not moved; the cell under the new place is Goblin Kitchens) is no longer stacked and becomes a stair two cells away. Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/mapedit_1129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.
