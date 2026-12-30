---
id: "MAPEDIT.1800"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c42cba5991d78c06741d16bb45b14a95"
requested_at: "2026-12-30T00:45:44Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
track: "Hardening"
---

# MAPEDIT.1800 — and this one

## Request and captured context

```json
{
  "context": {
    "current_room": "104099",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104099"
  },
  "created_at": "2026-12-30T00:45:44Z",
  "description": "and this one",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 131440,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.5,
      "looking_down_degrees": 26.4,
      "position": [
        5861.5,
        24.8,
        -194.67
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c42cba5991d78c06741d16bb45b14a95",
  "rooms": [
    {
      "authored": {
        "centre": [
          392,
          -20
        ],
        "frame": "space:crazy-wizard-s-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:crazy-wizard-s-hut",
        "position": [
          392,
          -20,
          0
        ]
      },
      "key": "mume:3096349",
      "map_id": "104099",
      "mmapper_cell": [
        392,
        -20,
        0
      ],
      "name": "Crazy Wizard's Hut"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:45:51.058Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 353.5°, almost due north) and down at about 26°, from well above and to the south of the hut. The viewed room is Crazy Wizard's Hut (map id 104099), which is also the current room. The HUD lists its only exit as north.

**What is drawn:**
- **Floor:** Wooden planks in warm brown, covering the whole room. The planks end at a front edge to the south.
- **North wall:** Pale stone with a tall pointed-arch doorway in the centre, flanked by two arched windows with dark frames. The doorway is the only visible exit, matching the "north" exit.
- **West wall (left):** Light stone with a brown wooden panel section.
- **East wall (right):** Light stone with a tall stone pillar at the far corner.
- **South side (near, bottom of picture):** The wall is low and semi-transparent, with a dark panel showing through below the floor line.
- **Props:** A dark wooden bench or chair against the north-west corner, a small green plant near the left wall, and a dark wooden cabinet or chest against the east wall.
- **Figure:** A small player figure stands near the centre of the room, facing the camera.
- **Label:** The text "Steep Path through the Vineyards" floats above the north wall, outside the room.
- **Outside:** Flat, dry brown-green grassland.

**What looks wrong against the request:** The request ("and this one") gives no specific complaint, so I cannot name a mismatch with its words. Possible issues:
- The south wall looks transparent or missing, and the room seems open at the front. Its intended form is unknown.

**Also seen:**
- The floating room label sits outside the walls above the north doorway.
- The bottom front wall may be sunken or cut off.

**Likely target:** Crazy Wizard's Hut (map id 104099), the viewed and current room. I am fairly sure about the room identity (about 90%), since the HUD and context both name it. I am unsure what the complaint is, so the south-wall appearance is only a guess.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1800.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

Both rooms are legend homes in Rivendell's vineyards; delete means what, asked the user 30 Dec (hide until entered, recommended, or never draw).

## Note 2026-12-30

The user, 2026-12-30, answering for 1799 and 1800: "I want the keys North and south in this place to be ignored. This up and down connection does not fit the terrain. Probably i am overreacting. Keep the stupid legendhomes. Add an actual exit up, with an actual stair leading up. With some way to also draw the exit south there, like a hut or something. or delete the U S legendhome, indeed. Keep the lower one. Just override the information about the exit S there, leading into the legendhome. And keep the lane n with the room landing 1n" Then: "And 1n, draw also as exit down!" Then: "I mean. Do exit up with staid then long lane, then one more drawn exit up next to the last room, and then the player lands in the room 1n. Actually, sort of this fake roads, so that every room represents the exits properly." Rooms: lower Vineyards 8020 (up leads to 101335), upper Steep Path 101335 (down leads to 8020), upper legend home 104099 (goes from outside), lower legend home 95144 (stays).
