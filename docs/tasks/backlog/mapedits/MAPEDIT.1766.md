---
id: "MAPEDIT.1766"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "763eca1606cd692c9c4f739bd22adc25"
requested_at: "2026-12-29T16:19:07Z"
track: "Hardening"
verification: {"visual": "A resting character now sits cross-legged on the ground"}
topic_plan: "self"
fast_check: "animation_smoke"
deep_check: "none"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["animation_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-all-1229@130edb33313638832d51e178a79125eb2a2732b9"
worktree: "mume3d-hs-map"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-map", "branch": "fix/reports-all-1229@130edb33313638832d51e178a79125eb2a2732b9", "started": "2026-12-29T19:27:51Z"}
---

# MAPEDIT.1766 — resting pose is not the best, would be better sitting somehow

## Request and captured context

```json
{
  "context": {
    "current_room": "1675",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1675"
  },
  "created_at": "2026-12-29T16:19:07Z",
  "description": "resting pose is not the best, would be better sitting somehow",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 145548,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 269.4,
      "looking_down_degrees": 12.6,
      "position": [
        210.79,
        6.15,
        829.29
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "763eca1606cd692c9c4f739bd22adc25",
  "rooms": [
    {
      "authored": {
        "centre": [
          39,
          -87
        ],
        "frame": "space:seagull-inn-2",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          39,
          -87,
          1
        ]
      },
      "key": "mume:6457160",
      "map_id": "1675",
      "mmapper_cell": [
        38,
        -87,
        0
      ],
      "name": "Seagull Reception"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "",
    "client_version": "",
    "world_key": "",
    "received_at": ""
  }
}
```

## Acceptance

- A resting character now sits cross-legged on the ground.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Validation

`animation_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: animation_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: animation_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
