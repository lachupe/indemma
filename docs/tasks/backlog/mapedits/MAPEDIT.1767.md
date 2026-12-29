---
id: "MAPEDIT.1767"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "a3f28afcff343b29c9dda236289b2bf6"
requested_at: "2026-12-29T16:16:53Z"
track: "Hardening"
verification: {"visual": "When an innkeeper refuses to rent, the inn window now shows what the innkeeper said"}
topic_plan: "self"
fast_check: "trade_windows_smoke"
deep_check: "none"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["trade_windows_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-all-1229@130edb33313638832d51e178a79125eb2a2732b9"
worktree: "mume3d-hs-map"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-map", "branch": "fix/reports-all-1229@130edb33313638832d51e178a79125eb2a2732b9", "started": "2026-12-29T19:27:59Z"}
---

# MAPEDIT.1767 — does not show up in the innkeeper menu, that innkeepr wont let you rent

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
  "created_at": "2026-12-29T16:16:53Z",
  "description": "does not show up in the innkeeper menu, that innkeepr wont let you rent",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161370,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        210.79,
        18.81,
        842.41
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a3f28afcff343b29c9dda236289b2bf6",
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

- When an innkeeper refuses to rent, the inn window now shows what the innkeeper said.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Validation

`trade_windows_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: trade_windows_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: trade_windows_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
