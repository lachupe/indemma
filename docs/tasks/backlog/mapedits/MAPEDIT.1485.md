---
id: "MAPEDIT.1485"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9fb0cabb71f872b3d23496ea29e164be"
requested_at: "2026-12-19T23:35:00Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare roof visibility, window visibility and faded wall state after each arrival."
deep_check: "Revisit 117078 at the reported camera and from adjacent rooms after exit and return. After leaving the Pony south, the same camera shows the same building as arriving from the other three approaches. A clear sight line restores opacity."
user_word: {"quote": "The 5 don't need a review, this was the review, close them", "day": "2026-12-21", "source": "Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# MAPEDIT.1485 — After leaving the house, it is drawn like that. When coming from W S or E it is drawn normally

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-19T23:35:00Z",
  "description": "After leaving the house, it is drawn like that. When coming from W S or E it is drawn normally",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 195416,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 43.3,
      "position": [
        3488.41,
        60.2,
        1257.95
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "9fb0cabb71f872b3d23496ea29e164be",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:35:06.457Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight down (43° below horizontal) with north up, from a high vantage point. The viewed room is Sign of the Prancing Pony Inn (map id 117078), the long blue-walled building in the centre of the picture.

**What is drawn:**
- **Centre:** A two-storey blue-grey building with a long, dark roof and two white dormer gables. Several small windows sit on the south wall, and a stone plinth runs along its base.
- **Overlays:** Two translucent yellow boxes cover the roof. The larger one covers the main block. A second, smaller box extends northward over the courtyard above the building's north side, with a tree visible through it. The east end of the building has a pinkish translucent box over it.
- **East end:** A darker grey wall with a doorway at its south-east corner and a few windows.
- **South:** A cobbled street with a dirt path running north-south and east-west. A well sits in the street at about the middle of the bottom edge. Small dark figures and lamp posts stand near the building's front.
- **North:** Walls and roofs of neighbouring buildings, a courtyard with paving, and a tree.
- **Foreground:** Thatched roofs of nearby buildings.

**What looks wrong against the request:**
- The request says the building is drawn wrongly after leaving the house, though it is drawn normally from W, S or E. The north-extending yellow box appears to be the wrong part: it sticks out past the north wall of 117078 into the courtyard, as if the room's northern geometry is offset or doubled. This is the most likely cause of the "drawn like that" symptom, since it is only seen on the north side.
- The large yellow box also overlaps the roof and the eastern pink box, which looks like overlapping volumes.

**Also seen:** The translucent yellow and pink slabs are drawn over the roof and east end, hiding detail. Their edges float above the building. The east pink slab looks like a separate overlay or a second volume.

**Which pieces the request points at:** Most likely the northern extension of room 117078 (the Prancing Pony Inn), where the smaller yellow box overhangs the courtyard. I am moderately confident. I cannot confirm from the picture alone whether the overhang belongs to 117078 or to a neighbouring room, since no other rooms are in the context.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- After leaving the Pony south, the same camera shows the same building as arriving from the other three approaches. A clear sight line restores opacity.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The loaded Pony visit checks roof visibility, fade and base on return. Compare matched exterior pictures after leaving.

2026-12-20 local prototype. See storage/bree-joins1/pony.png and return.png from the same camera. The exterior returns opaque after leaving. Check other approaches in play.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1485.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Compare all four approach directions with the same camera after leaving the Pony. Keep individual visual acceptance pending.

## Note 2026-12-21

User believes this was already fixed in earlier screenshots. Rechecked evidence under storage/. bree-joins1/pony.png and return.png match from identical poses before and after the visit. Check other arrivals only if the return regresses. Treat as verification only unless concrete contrary evidence emerges. Pending independent review.

## Note 2026-12-21

Accepted by the user, 2026-12-21 16:21 CET, in the Codex House Kit chat: "The 5 don't need a review, this was the review, close them" (1484, 1485, 1487, 1489, 1513). No further review or user look is due; this replaces "Pending independent review" above. The status stays open only because tools/accept.py apply refuses a done status without a review record (task_index.py set_status, ADR 0371).

## Closed by the user, 2026-12-21

> The 5 don't need a review, this was the review, close them

Source: Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
