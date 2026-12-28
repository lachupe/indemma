---
id: "MAPEDIT.1531"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7e4d59b02923ea94db028c1c083e84b1"
requested_at: "2026-12-24T23:40:36Z"
track: "House kit"
verification: {"visual": "101674, 101675, 101676 read as one orcish underground place with the tower above"}
topic_plan: "self"
fast_check: "python3 tools/place_by_hand.py check on the spec"
deep_check: "shots of 101675 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "270984e678c1 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1531 — This room is part of the instance 1s, why is it drawn this way?

## Request and captured context

```json
{
  "context": {
    "current_room": "101675",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101675"
  },
  "created_at": "2026-12-24T23:40:36Z",
  "description": "This room is part of the instance 1s, why is it drawn this way?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 119408,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 5.3,
      "looking_down_degrees": 45.8,
      "position": [
        7101.43,
        29.09,
        750.45
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7e4d59b02923ea94db028c1c083e84b1",
  "rooms": [
    {
      "authored": {
        "centre": [
          470,
          -80
        ],
        "frame": "space:entering-a-damp-chamber",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entering-a-damp-chamber",
        "position": [
          470,
          -80,
          0
        ]
      },
      "key": "mume:6078405",
      "map_id": "101675",
      "mmapper_cell": [
        470,
        -80,
        0
      ],
      "name": "Filthy Living Quarters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-24T23:40:47.446Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 5°, nearly due north) from above and to the south, tilted about 46° down, at moderate height. It views Filthy Living Quarters (map id 101675), the current and viewed room, from its south side.

**What is drawn:**
- **Ground:** packed brown-grey earth floor filling a square room.
- **Walls:** on all four sides, rough, sloped, earthen walls in sandy brown with dark rocky edges. They look like plain dirt walls, not orcish stonework.
- **Openings:** I can't clearly see a gap in the south wall, which is nearest the camera, where the exit is listed.
- **Props:** several boxy wooden objects: one on the north wall, two on the west side, and one near the south-west corner. There may be more than the single heavy chest in the room text. A dark rounded object sits on the east wall, and two rock columns stand on the north side. A small figure (the player) stands near the centre-south.
- **Outside the room:** a large dark grey slab sits south of the room, below the near wall, detached from it.

**What looks wrong against the request:**
- The request asks why this room is drawn as it is within instance 1s. The walls are generic earth, while the room's "Missing" note lists orcish walls (plain kit), so the walls are the likely mismatch.
- The south exit is not clearly shown as an opening, although "Exits: [south]" is listed.
- Also seen: the grey slab south of the room is detached from it, apparently floating or out of place. There are more box-shaped props than the room text mentions.

**Likely pieces:** Filthy Living Quarters (101675) is almost certainly the subject. I'm fairly sure of this, since it is the viewed room. The wall texture and the missing orcish walls are a likely cause, but that is a guess. The south slab and exit are less certain.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Why the room is drawn so is answered in one sentence in this ticket.
Capture rooms: 101674, 101675, 101676
- All three rooms read as one people (orcish) and one kit.
- 101674 and 101675 are closed over as one underground place: dirt walls, rocky ceiling with stones and debris, no open box and no loose dark block.
- 101676 stands as the tower above them; the way in from 101581 north is unchanged.
- The other mixed instances are listed in a note for the rule ticket; none is changed here.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1531.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## House kit 2026-12-25

Assigned to House kit. In work on fix/fornost-home-911-1225.

## What was wrong and what changed, 2026-12-25 (House kit)

Why it was drawn so: the hovel's three rooms each read their own people (101674 orcish by its own words, 101675 and 101676 mannish from the site), only 101674 was roofed and the cave shell needs every room underground, so the quarters came out as an open dirt box beside a separate dark block. Cured by hand rows (spec hand-20261225-damp-chamber-1531, applied on the rented machine): one people (orcish) for all three rooms and 101674 underground like the quarters it opens into; 101676 stays the tower above; the way in at 101581 north is unchanged. NOT SEEN: the bake must show 101674 and 101675 as one dirt and stone cellar with a rocky ceiling and 101676 above. The rule behind it (134 spaces mix underground INDOORS rooms with roofed or open ones) is listed in storage/topics/feat-633/review-43/claude-1221/mixed-instances-1225.md for the rule ticket; none of them is changed here.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
