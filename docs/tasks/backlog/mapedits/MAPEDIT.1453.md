---
id: "MAPEDIT.1453"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "887e5f8528e67a30c183437e08041b69"
requested_at: "2026-12-16T17:04:55Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1453 — Wtf is with this bree addition to the walls everywhere now? This does not work!

## Request and captured context

```json
{
  "context": {
    "current_room": "5584",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5584"
  },
  "created_at": "2026-12-16T17:04:55Z",
  "description": "Wtf is with this bree addition to the walls everywhere now? This does not work!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 117628,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 156.1,
      "looking_down_degrees": 14.3,
      "position": [
        4705.69,
        7.84,
        510.44
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "887e5f8528e67a30c183437e08041b69",
  "rooms": [
    {
      "authored": {
        "centre": [
          321,
          -68.5
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          321,
          -69,
          0
        ]
      },
      "key": "mume:678378",
      "map_id": "5584",
      "mmapper_cell": [
        321,
        -68,
        0
      ],
      "name": "Old Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:05:07.005Z"
  }
}
```

## What the picture shows

**1. View**
The camera is elevated and tilted about 14° down. Its heading is about 156°, so it looks south-southeast across the courtyard. The viewed room is Old Courtyard (map id 5584), the only captured room and the one set as current and viewed. The player's figure stands on the cobbles near the bottom centre, marked by a cyan ring.

**2. What is drawn**
- **Ground:** Beige-grey cobblestone covers the foreground and centre. Dirt tracks run diagonally through it and sweep to the right. Flat green grass lies at the right and far left edges, with a sharp edge where the paving stops.
- **Far wall (north-east of the view, behind the player):** A long grey ruined stone wall with ivy runs across the middle and right. Its top is jagged and broken. On the right an arched doorway with a dark opening and stone frame sits in the wall.
- **Building:** A half-timbered house with dark beams, white panels, a grey slate roof and a stone chimney stands behind the wall, centre-back.
- **Left side:** A wooden post-and-rail fence, a broken wall stub, yellow-green shrubs, and grey rubble. Orange-brown bushes sit beside the far wall.
- **Right side:** Dark stone pillars or posts stand near the doorway, with rubble at their base.
- **Background:** Dark blue-grey water, with cliffs at the far left and right horizon.
- **Labels:** Faint text along the top reads "The Misty Mountains" and "Fangorn", plus two smaller labels that are hard to read.

**3. What looks wrong against the request**
The request complains about Bree-style additions to the walls. The half-timbered house is the Bree-style piece. It sits directly against the ruined wall and seems to merge into it, so the timber frame and stone wall overlap instead of standing apart. The chimney also seems to hang at the roof edge rather than rising from it.
Also seen: the cobble paving ends in a hard straight edge against the grass, the far wall runs across the house's front, and the building's roof and wall edges overlap.

**4. Likely pieces the request points at**
The request most likely points at the half-timbered house and the ruined wall section that meets it, in Old Courtyard (5584). I'm fairly confident (about 70%), since the house is the one visibly Bree-styled element and the room is the viewed one. I can't tell from the picture whether the "everywhere" walls are the same piece repeated in other rooms, because only this room was captured.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Root cause (2026-12-16)

A drawing fault, not only this place: FIX.793 (one course per stretch: the Bree facade layer drawn over a ruin's wall), FEAT.633.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1453.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
## TownFacades removed (2026-12-16, branch fix/793-no-facade-layer-1216, ADR 0402)

The user on MAPEDIT.1453 (5584): "Wtf is with this bree addition to the walls everywhere now? This does not work!" TownFacades laid a
second course (plinth, plaster, timber, gable, slate, chimney) on 420 sides of 269 rooms map-wide by runtime word tests, never by the
side's owner (cause study <storage>/ticket-analysis-1216/double-walls-causes.md). Deleted with its upper and gable windows in RoomWindows
and its facts row; RoomWindows keeps its ground-floor windows. The Bree upper storey comes back as FEAT.633's finish of the owning wall.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 5584 south is plain mannish_ruined stone; no TownFacades code left (ADR 0402) Owed: a picture after the next bake (guard: none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
