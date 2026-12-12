---
id: "MAPEDIT.1408"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9bffc0ed44756c2d8bc60e4944cae53c"
requested_at: "2026-12-08T21:55:30Z"
stage: "fixing"
stage_note: "verification 2026-12-11: failed, see the record"
---

# MAPEDIT.1408 — the hut to the north has no exit south. We need another model

## Request and captured context

```json
{
  "context": {
    "current_room": "11898",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11898"
  },
  "created_at": "2026-12-08T21:55:30Z",
  "description": "the hut to the north has no exit south. We need another model",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 174764,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.2,
      "looking_down_degrees": 42.2,
      "position": [
        3663,
        45.28,
        2170.61
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "9bffc0ed44756c2d8bc60e4944cae53c",
  "rooms": [
    {
      "authored": {
        "centre": [
          255,
          -167.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          255,
          -168,
          0.234586954116821
        ]
      },
      "key": "mume:12586789",
      "map_id": "11898",
      "mmapper_cell": [
        255,
        -168,
        0
      ],
      "name": "Wet Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:55:41.255Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 1.2°) from high above and in front, tilted down about 42° with a 40° field of view. It is looking at the viewed room, Wet Path (map id 11898), which lies south of the hut. The hut is at the centre of the picture, on the far side of the water.

**What is drawn:**
- **Centre, north of the viewed room:** a thatched hut with a steep, rounded straw roof and a ridge pole. Its south face, the side toward the camera, is a planked wooden wall with horizontal boards and a dark lower band. I see no clear doorway or opening in that face.
- **Ground under the hut:** a pale green-grey grassy island that runs down toward the bottom centre, where it meets the viewed room's ground.
- **Surroundings:** dark, murky water fills most of the picture. Shrubs, bushes and tall grass sit along the shores. A pale grey rock or stone pile lies at the lower right of the island.
- **Lower left:** a wooden plank bridge with railings, running west over the water. A small green arrow sits at its near end.
- **Upper left:** a wooden post-and-rail fence.
- **Label:** "The Hoarwell" floats over the water, left of the hut.

**What looks wrong against the request:**
- The hut's south face is drawn as a closed planked wall, not a door or opening. The request says the hut has no south exit, so the model probably matches the request. The request asks for a new model, so the current hut model is the thing to replace. It should be a model with an opening on the south side where the exit is.
- **Also seen:** dark grey shadow patches on the water look like flat dark slabs. The pale rock pile at lower right looks like a separate prop. Neither clearly breaks the map.

**Likely target:** The hut north of Wet Path (11898). I am fairly confident about the hut, since it is the only building in view. I am less sure which hut room id it is, because only Wet Path is captured and no other room ids appear in the context.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1408.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-11: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: seen from the south the hut's south face is a closed planked wall, no door or opening, same model as before

Look at: room 11898, north side hut, south face

Pictures:
- <storage>/tmp/survey/mapedit/shots/the-swanfleet/b1/MAPEDIT.1408/11898-player.png

## Model plan (2026-12-11)

- Thing: `none (a doorway rule: a model stands only where it offers a doorway on every exit, ba8abb325c)`
- Classification: NOT-A-MODEL
- Place: map room 11898 Wet Path (the Swanfleet), the hut to the north
- Culture: Men of the marsh (Swanfleet fisher hut, thatch)
- Tone: wet, worn, humble
- Existing models checked: ticket evidence: the rule that a house model stands only where it offers a doorway on every exit landed 2026-12-09; 36 houses short before, 1 after
- Verdict: NOT-A-MODEL: a rule that is landed; confirm in a capture that the hut now has a south door, then close. For the coordinator.
- Not a model request: no row; the ticket stays as it is.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: fail (no: seen from the south the hut's south face is a closed planked wall, no door or opening, same model as before)
