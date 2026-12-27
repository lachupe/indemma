---
id: "FIX.1990"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "House kit Rivendell arrivals"
requests: ["ffba2092f042eb607751c985b801a8b6"]
verification: {"scenario": "Walk both directions along the long axis to the same clear stop. Cross 114373 on the direct line between 8039 and 114372."}
topic_plan: "self"
fast_check: "tests/walk_ground_smoke.gd"
deep_check: "tests/house_door_point_smoke.gd and a two-way crossing of 114373, 101335 and 34361"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell arrivals"]
stage: "handed-over"
branch: "integration/rivendell-finish-1227@af5d8bb0da"
worktree: "mume3d-rivendell-finish-walk-1227"
stage_note: "Included in nb3. Pending combined package checks and visual inspection. Staggered descents joined, 31 town and hill tests passed. See storage/topics/feat-633/rivendell-finish-1227/verification.md."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell arrivals", "machine": "archalpha", "worktree": "mume3d-rivendell-finish-walk-1227", "branch": "integration/rivendell-finish-1227@af5d8bb0da", "started": "2026-12-27T08:19:23Z"}
---

# FIX.1990 — Shared arrivals in long rooms and a direct crossing in Rivendell courtyard 114373

## Goal and scope

Shared arrivals in long rooms and a direct crossing in Rivendell courtyard 114373.

## Covers

### The Courtyard (114373)

> center of this room should be more south. Player should not go like A letter when traversing from west to east

ffba2092f042eb607751c985b801a8b6 · <keep>/finds/request-pictures/ffba2092f042eb607751c985b801a8b6.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "114373",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114373"
  },
  "created_at": "2026-12-27T00:17:47Z",
  "description": "center of this room should be more south. Player should not go like A letter when traversing from west to east",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 216548,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.8,
      "looking_down_degrees": 46.7,
      "position": [
        5841.77,
        27.06,
        -110.56
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ffba2092f042eb607751c985b801a8b6",
  "rooms": [
    {
      "authored": {
        "centre": [
          391.25,
          -26
        ],
        "frame": "space:rivendell-2",
        "size": [
          0.5,
          3
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          391,
          -26,
          -2
        ]
      },
      "key": "mume:15866573",
      "map_id": "114373",
      "mmapper_cell": [
        395,
        -25,
        0
      ],
      "name": "The Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:18:00.765Z"
  }
}
```

## Acceptance

- Verify the direct line both ways and compare the final position after opposite entries.
- Check both directions at 114373. Move the walking point south toward the direct line while keeping it on walkable ground. Also check Rivendell and Moria north–south stretches by entering from opposite ends. Prefer compact rooms with connector roads. Retained long rooms should converge on the same safe standing area along their long axis. Preserve separate door crossings and avoid forcing everyone to the geometric centre.

User in chat, 27 December 2026

> I am not a fan of huge long rooms. Not in moria, not in rivendell.
> They are confusing. It is better to use this connector roads.
> Well, we can keep them, but then the person entering from south and from the north should still land in about the same spot. If the room is stretched N to S.

## Decisions and evidence

114373 is half a cell wide and three cells long. Its centre sits one cell north of both 8039 and 114372. Walk both ways, check the approach to the temple and preserve upper supports. Compare arrivals from opposite ends of 101335 and Moria’s Dark Road 34361. See <storage>/topics/feat-633/intake-1227/arrivals.md.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.
