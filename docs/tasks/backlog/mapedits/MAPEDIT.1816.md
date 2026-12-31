---
id: "MAPEDIT.1816"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "27cd7b5afe0127d87d62374ffd30adb2"
requested_at: "2026-12-30T21:47:34Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
stage: "handed-over"
branch: "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617"
worktree: "mume3d-me-rvfront"
stage_note: "ready for coordinator; one joined bake branch"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-rvfront", "branch": "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617", "started": "2026-12-31T03:33:59Z"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "independent reviewer of the Lorien branches", "model": "opus", "day": "2026-12-31", "sha": "f87690a67edf", "verdict": "land", "check": ["test_house_parts_winding.py", "test_lorien_rooms.py", "texture_stream_smoke"], "remaining": "the look at the baked world", "source": "<storage>/topics/lorien-1230/REVIEW-3.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
---

# MAPEDIT.1816 — not the best model, what is also strange, it changes from plasticy look to a bit refined and then ba

## Request and captured context

```json
{
  "context": {
    "current_room": "21999",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21999"
  },
  "created_at": "2026-12-30T21:47:34Z",
  "description": "not the best model, what is also strange, it changes from plasticy look to a bit refined and then back. All the time",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 215812,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 265.6,
      "looking_down_degrees": 14.3,
      "position": [
        6387,
        1.55,
        1680
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "27cd7b5afe0127d87d62374ffd30adb2",
  "rooms": [
    {
      "authored": {
        "centre": [
          425,
          -140
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          425,
          -140,
          0
        ]
      },
      "key": "mume:15278304",
      "map_id": "21999",
      "mmapper_cell": [
        425,
        -140,
        0
      ],
      "name": "Clearing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:47:40.966Z"
  }
}
```

## What the picture shows

**View:** The camera stands in the Clearing (map id 21999), the viewed and current room, looking west (heading 265.6°, almost due west with a slight tilt south). It is about 1.5 units up and tilts down about 14°, so the ground and the campfire fill the lower half of the picture.

**What is drawn:**
- **Ground:** A large circular flagstone pavement of tan/olive slabs with pale mortar gaps. The slabs form concentric rings around the centre. Olive-green grass and scattered tufts sit beyond the stones.
- **Centre, near:** A campfire on the paving. It has a dark grey-brown stone or log base, several logs leaning on it, and an orange flame at the back. A tooltip labelled "Campfire" floats over it.
- **Far, left:** A black iron lamppost with a lantern.
- **Background:** Tall pale grey-trunked trees with golden-yellow foliage, and a blue sky at the top. A faint dark figure stands among the trees, left of centre; it is unclear whether it is a figure or a shadow.
- **Overlays:** The top-left panel shows the room name "Clearing" and exits north, east, south and west. The top-right minimap shows the surrounding map with the current room marked. A bug-report text box is open at the bottom centre.

**What looks wrong against the request:**
- The campfire model, especially the logs and the base stone, reads as smooth, plasticky and low-detail. The request says it is "not the best model".
- The request says its look keeps changing between plasticky, refined, and back again. Nothing in one still frame shows this, so the swapping is a guess from the request's words. It would most likely come from a level-of-detail or material switch. The fix would be one stable, refined version.

**Also seen:** The paving slabs appear unevenly raised at their edges, and the lamppost seems to stand on the ground without any visible base. Both are minor and may be intended.

**Likely target:** The Campfire prop in Clearing (21999). I am fairly confident (about 80%) about the campfire. The flicker is inferred from the text, not visible in the picture.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The model named by the request at 21999 is made anew in stone, and its look stays the same while it is in view (no change between a plain and a fine picture).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1816.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: texture_stream_smoke
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · f87690a67edf · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: f87690a67edf
- verdict: land
- check: test_house_parts_winding.py, test_lorien_rooms.py, texture_stream_smoke
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
