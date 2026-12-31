---
id: "MAPEDIT.1825"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "a1b11b0ac9b42ae0ed2ec6d1a35628af"
requested_at: "2026-12-30T21:52:55Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
review: {"reviewer": "independent reviewer of the Lorien branches", "model": "opus", "day": "2026-12-31", "sha": "25ef9db198ff", "verdict": "land", "check": ["test_lorien_rooms.py", "test_side_compose.py"], "remaining": "the look at the baked world", "source": "<storage>/topics/lorien-1230/REVIEW-3.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
stage: "handed-over"
branch: "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617"
worktree: "mume3d-me-rvground"
stage_note: "ready for coordinator; one joined bake branch"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-rvground", "branch": "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617", "started": "2026-12-31T03:34:32Z"}
---

# MAPEDIT.1825 — Are we using stupid city wall kit here as well? Why can't I see the roof, when i am in this building

## Request and captured context

```json
{
  "context": {
    "current_room": "21957",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21957"
  },
  "created_at": "2026-12-30T21:52:55Z",
  "description": "Are we using stupid city wall kit here as well? Why can't I see the roof, when i am in this building in FPS mode?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 242820,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 61.9,
      "looking_down_degrees": -20.2,
      "position": [
        6352,
        1.55,
        1777.7
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a1b11b0ac9b42ae0ed2ec6d1a35628af",
  "rooms": [
    {
      "authored": {
        "centre": [
          423,
          -146
        ],
        "frame": "space:peleryn-of-the-guards",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          423,
          -146,
          0
        ]
      },
      "key": "mume:10019152",
      "map_id": "21957",
      "mmapper_cell": [
        423,
        -146,
        0
      ],
      "name": "Peleryn of the Guards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:53:01.598Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at about eye height (y ≈ 1.5) and looks northeast (heading ≈ 62°, between north and east), tilted about 20° downward. The viewed room is Peleryn of the Guards (map id 21957), which is also the current room. Its exits are west and up.

**2. What is drawn:**
- **Foreground, centre:** a very large pale grey-white tree trunk with a smooth, wood-grain texture. It rises from the ground and its crown of yellow-gold leaves fills the upper left. A second, smaller tree stands further back on the left.
- **Sky:** clear blue, visible across the upper middle and right of the picture.
- **Wall, ahead and to the right:** a tall fence-like wall of grey, weathered vertical planks with a pale stone or grey capping along its top edge. It runs across the picture from left to right.
- **Openings in the wall:** two framed window-like openings. The larger one is right of centre and shows trees through it. A smaller one sits left of centre. Both have pale frames.
- **Props:** a dark wooden signboard on a post at lower right, and a white stone bench in the lower foreground.
- **Ground:** grey-brown paving at the bottom edge.
- **Labels:** a "Tree" tooltip hovers over the wall near the top centre. A bug-report box at lower centre contains the text "the roof, when i am in this building in FPS mode?"

**3. What looks wrong against the request:**
- **Roof:** there is no roof in the picture. Above the wall top there is only sky. The room's "up" exit suggests a roofed or upper part should exist, so the roof is most likely missing or not rendered from this viewpoint. The wall top is also low, so the roof may simply sit above the camera's view.
- **Wall kit:** the wall looks like a plank fence with a pale cap, which may be the "city wall kit" the request asks about. I cannot confirm from the picture whether it is that kit or a different one.
- **Also seen:** the large tree trunk occupies much of the foreground and may block the view of the building.

**4. Likely target:** Peleryn of the Guards, map id 21957. Confidence is high for the room, moderate for the roof and wall-kit issue, because the roof is absent from the picture rather than visibly broken.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Peleryn of the Guards 21957 has no city wall kit, and its cover is seen from inside in first person.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1825.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_lorien_rooms.py, test_side_compose.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
