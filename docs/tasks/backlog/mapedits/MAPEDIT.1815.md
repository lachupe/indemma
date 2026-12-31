---
id: "MAPEDIT.1815"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "d27a74c8c2dcb20f36bcd8fa9c5fbde0"
requested_at: "2026-12-30T21:46:08Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
review: {"reviewer": "independent reviewer of the Lorien branches", "model": "opus", "day": "2026-12-31", "sha": "25ef9db198ff", "verdict": "land", "check": ["test_roofs_seen_from_below.py"], "remaining": "the look at the baked world", "source": "<storage>/topics/lorien-1230/REVIEW-3.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
stage: "handed-over"
branch: "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617"
worktree: "mume3d-me-rvground"
stage_note: "ready for coordinator; one joined bake branch"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-rvground", "branch": "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617", "started": "2026-12-31T03:33:56Z"}
---

# MAPEDIT.1815 — here the platforms flicker

## Request and captured context

```json
{
  "context": {
    "current_room": "22031",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22031"
  },
  "created_at": "2026-12-30T21:46:08Z",
  "description": "here the platforms flicker",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 250350,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.7,
      "looking_down_degrees": 45.8,
      "position": [
        6385.13,
        103.88,
        1755.55
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d27a74c8c2dcb20f36bcd8fa9c5fbde0",
  "rooms": [
    {
      "authored": {
        "centre": [
          424,
          -139
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          424,
          -139,
          1
        ]
      },
      "key": "mume:854190",
      "map_id": "22031",
      "mmapper_cell": [
        424,
        -136,
        0
      ],
      "name": "A Flet"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:46:15.727Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks north (heading 349.7°, nearly due north) from high above, tilted about 46° down, with a 40° field of view. The player stands in or views room A Flet (map id 22031), a treehouse-like flet on a large grey tree. The exits line reads east, south, west, down.

2. **What is drawn:**
   - **Ground:** Green grass with a pale dirt path curving across the upper half and along the right edge. The bottom centre-right shows a round, dark, patterned area on paved or stone ground, which may be the "Rug" named in the hover label.
   - **Trees:** Many tall grey trunks with yellow and some green foliage. The central trunk rises through the middle of the flet.
   - **Platforms:** Pale wooden plank platforms and walkways sit at several heights around the central trunk, on the left (west) and right (east), and in the lower foreground (south).
   - **Props:** A round stone or wooden dais sits left of centre, near the western platforms. A low fence or railing runs along the upper-left platform edge.
   - **Figures and labels:** No figures are visible. The only label is the "Rug" tooltip, which may not sit on the object it names.

3. **What looks wrong against the request:** The request says the platforms flicker. In the picture, the plank platforms on the south-east and east sides look stacked or overlapping, with edges at slightly different heights, which fits flickering from coplanar or overlapping surfaces. This is an inference from a still image; the flicker itself cannot be seen.
   - **Also seen:** The overlapping plank slabs at lower right, a grey-looking stone patch under the round rug, and the floating-looking platform ends at the upper right.

4. **Likely target:** Room A Flet (map id 22031), with the platforms around the central trunk as the likely pieces. I am fairly confident about the room, since it is the only captured room and the viewed room. I am less sure which platform pieces are involved, because the flicker is not visible in a still picture.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Seen from the request camera at 22031 the flet's platforms do not flicker: no two deck faces lie in one plane.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1815.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_roofs_seen_from_below.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
