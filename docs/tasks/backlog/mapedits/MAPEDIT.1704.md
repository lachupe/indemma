---
id: "MAPEDIT.1704"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "182a79c60d5bf727844a3200d64e5c4c"
requested_at: "2026-12-29T00:46:23Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1704 — This is also a bit silly. When entering the nice, massive gate. The actual gate disappears. Feels aw

## Request and captured context

```json
{
  "context": {
    "current_room": "11543",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11543"
  },
  "created_at": "2026-12-29T00:46:23Z",
  "description": "This is also a bit silly. When entering the nice, massive gate. The actual gate disappears. Feels awkward. Lets discuss",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 202256,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.9,
      "looking_down_degrees": 29.2,
      "position": [
        2993.86,
        20.26,
        2466.91
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "182a79c60d5bf727844a3200d64e5c4c",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -187
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -187,
          0
        ]
      },
      "key": "mume:3443327",
      "map_id": "11543",
      "mmapper_cell": [
        213,
        -187,
        0
      ],
      "name": "Inside the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:46:30.077Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost straight north (heading about 357°) from above, tilted down about 29° and raised only moderately (height about 20). The viewed room is 11543, "Inside the North Gate of Tharbad", where the player stands in the foreground. The player's figure is small, in the lower centre, with a cyan ring on the ground beneath it.

**2. What is drawn:**
- **Ground:** Grey-tan cobblestone runs north from the player up to the gate. Beyond the walls, the ground is grassy and brownish-green.
- **Gate (north, far):** A wooden frame with horizontal iron bands sits across the road. A grey metal door panel is set in the centre. Above it rises a tall, thin grille of dark iron spikes, which looks like a separate piece.
- **Walls (east and west, near to mid):** Grey stone walls with crenellations run along both sides of the road. The walls' inner faces are dark. Their ends stop short of the gate.
- **Overhead:** Nothing connects the two wall sections above the gate. The room text mentions a crude ledge overhead, but none is drawn.
- **Props/figures:** Only the player figure. No labels are visible in the 3D view.

**3. What looks wrong against the request:**
- The request says the actual gate disappears when entering the "nice, massive gate". In the picture, the gate is drawn as a wooden frame with a door panel, plus a spiked iron top. The spiked top reads as detached from the wooden base, so the massive gate structure looks incomplete or partly missing.
- The room description says a ledge joins the two wall sections overhead. In the picture that ledge is missing, so the gate has no lintel or arch.

**Also seen:** The spiked iron grille appears to float above the wooden frame, and the wall ends do not meet the gate.

**4. Likely target:** Room 11543, "Inside the North Gate of Tharbad", most likely the gate and overhead ledge pieces in the room. Confidence is high for the room and moderate for the gate-and-ledge diagnosis, since the picture is a single view.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1704.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there

## Note 2026-12-29

Decided by the user 2026-12-29: gates are handled as homes, with a ceiling and a lid that hides while one stands inside. Work goes on in FEAT.902.
