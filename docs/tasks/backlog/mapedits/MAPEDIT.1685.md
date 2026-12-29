---
id: "MAPEDIT.1685"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5662c612b32b3956b56995309fd3a37c"
requested_at: "2026-12-29T00:11:36Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The dome's texture shows without stretched stripes from the reported view"}
topic_plan: "self"
fast_check: "test of the dome's texture mapping"
deep_check: "picture of the reported view"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "357e9b1aebe9 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["dome_ceiling_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-map.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "357e9b1aebe9 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1685 — the texture is still quite distorted. Can we have a shader, which applies it properly, with proper d

## Request and captured context

```json
{
  "context": {
    "current_room": "119746",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119746"
  },
  "created_at": "2026-12-29T00:11:36Z",
  "description": "the texture is still quite distorted. Can we have a shader, which applies it properly, with proper distortion to align for the dome shape?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 140672,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 81.6,
      "looking_down_degrees": -52.6,
      "position": [
        4864,
        1.55,
        499
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5662c612b32b3956b56995309fd3a37c",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -66
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -66,
          0
        ]
      },
      "key": "mume:10014878",
      "map_id": "119746",
      "mmapper_cell": [
        330,
        -66,
        0
      ],
      "name": "By the Dark Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:11:42.068Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly east (heading 81.6°, near 90°) and tilts about 53° downward, with a 72° field of view. It is inside the room "By the Dark Altar" (map id 119746), which is both the current and the viewed room. The surface filling most of the frame is the domed ceiling seen from below.

**2. What is drawn:**
- **Dome:** Large curved stone surface in warm brown-grey, with pale vertical ribs or arches running down its upper-left area. Its shading suggests a hemispherical roof.
- **Carved surface:** Grooves and raised bands across the stone. Near the centre-right, a radial, sun-like carved motif is visible, and lower in the frame a circular pattern.
- **Lower right:** A dark carved block or pedestal edge, likely a wall or floor piece (guess).
- **Lower left and centre:** Further carved stone and a faint circular pattern, shown at a steep angle.
- **Overlays:** A bug-report text box in the centre-lower area, a chat log at lower left, and a minimap at upper right showing "Black Altar" and "The Last Bridge Fortress". The room text describes a louver in the dome, a black altar in the centre, an arch in the south wall, and exits north and south.

**3. What looks wrong against the request:**
- The dome texture is stretched and smeared. The carved rings and radial lines do not curve with the dome; they look projected flat, so the pattern runs across the curvature rather than following it. This matches the request's complaint about distortion. The request asks for a shader that applies the texture with proper distortion to fit the dome shape.
- Also seen: a visible seam or abrupt change in the texture where the ribbed area meets the plain stone (not certain).

**4. Likely target:** Room "By the Dark Altar" (map id 119746), high confidence. The problem is the dome/ceiling texture mapping in this room, not a specific exit or other room. The domed roof with the louver is the object to fix.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The dome's texture shows without stretched or smeared stripes from the reported view

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1685.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: dome_ceiling_smoke
- remaining: none
- source: storage/tmp/hardening/review-map.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
