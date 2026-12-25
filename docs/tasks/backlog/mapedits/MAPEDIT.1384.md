---
id: "MAPEDIT.1384"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cb0271e351758992fd7bda687e597b53"
requested_at: "2026-12-08T21:17:04Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1384 — what is with the ground, house in the eastern room. Why are there city walls, opening in the eastern

## Request and captured context

```json
{
  "context": {
    "current_room": "3028",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3028"
  },
  "created_at": "2026-12-08T21:17:04Z",
  "description": "what is with the ground, house in the eastern room. Why are there city walls, opening in the eastern exit. But just two small pieces.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 247280,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 14.7,
      "looking_down_degrees": 42.1,
      "position": [
        2524.28,
        27.73,
        729.55
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "cb0271e351758992fd7bda687e597b53",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -79
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          184,
          -79,
          0.68380606174469
        ]
      },
      "key": "mume:7944820",
      "map_id": "3028",
      "mmapper_cell": [
        184,
        -79,
        0
      ],
      "name": "In a Huge Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:17:10.346Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 14.7°, slightly east of north) from a high, angled position, tilted about 42° down. The viewed room is 3028 "In a Huge Garden", the only captured room. The picture does not clearly show which room is eastern.

**What is drawn:**
- **Ground:** Grey-green grass with flower speckles and dark dirt patches, mostly in the lower left and centre. A wide dirt road with dark ruts runs across the top from left to right. Water or a shore edge with rounded stones appears at the top left.
- **Right-centre:** A lighter tan dirt patch, and beside it a rectangular, darker grey-green pad lying flat on the ground. A rounded brown mound with stone edging sits on the pad.
- **Buildings and walls:** A cream-roofed wooden house stands at the top of the centre, against a grey stacked-stone wall. The wall runs east, with a grey block set into it, then continues to a wooden fence at the far right.
- **Openings:** Two short stone wall stubs stand near the house, each with a dark opening. The upper one is near the house, the lower one further south.
- **Fences:** Brown plank fences run from the house westward and southward, and along the right toward the lower opening.
- **Props:** A small wooden post with a cyan selection ring sits near the centre.

**What looks wrong against the request:**
- **Ground in the eastern area:** The request asks about "the ground". The tan patch and the flat rectangular pad do not match the surrounding grass, which suggests a terrain or overlay problem.
- **House:** The cream house is set against the wall rather than integrated with it. Its placement is hard to judge from this angle.
- **City walls:** The request asks why there are city walls. The picture shows only two short stone segments, not a full wall. This matches the request's "just two small pieces".
- **Eastern exit opening:** The lower dark opening is the likely eastern exit gap the request means. It is a gap in short wall stubs, not a finished wall.

**Also seen:** The dark wall openings look like missing faces. The brown fences end abruptly at wall edges. The grey block in the wall looks like a loose slab.

**Likely target:** Room 3028 "In a Huge Garden" (sure it is the viewed room; unsure whether the request's "eastern room" is this one, since no other room was captured).

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1384.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Looked into today; it waits on FIX.1600 (an arch in a fence nobody named). 3028 east is still an arch (arch_open, 2.8x2.42) in a fence course: two jambs; neither room's words name an arch

## Outcome 2026-12-24: met

The arch in the fence was FIX.1600. On main since b0bf5cc589 or later (checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
