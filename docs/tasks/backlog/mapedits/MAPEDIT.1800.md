---
id: "MAPEDIT.1800"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c42cba5991d78c06741d16bb45b14a95"
requested_at: "2026-12-30T00:45:44Z"
reporter: "86c4c606"
track: "House kit track"
verification: {"visual": "Both captured homes retain their exits. The vineyard stairs read as UP and DOWN at opposite ends with a separate lower cottage walk and no upper exterior obstruction."}
topic_plan: "self"
fast_check: "Verify reciprocal stair ends, home exits and applied spec"
deep_check: "Landing gate, baked way continuity and both reported cameras plus approach and return"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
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

- In 101335 a distinct upper flight reads as DOWN to 8020. The south hut 104099 has no street-facing model or door masking the stair. South still enters the furnished interior, north returns. Keep 101335 north, east and west unchanged.
- Two stair flights and the winding, railed lane form one UP/DOWN connection. Add no room, route command or compass exit. Preserve the server graph, both interiors, north/south input and room descriptions.
- Check both approaches and returns, stair support, rail and door clearances, player visibility and the two saved report cameras on the new bake.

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

## Note 2026-12-30

POSTPONED by the user, 2026-12-30: "But dont do it right now, post pone, write this idea into the ticket, post the ticket to house kit session". Goes with MAPEDIT.1799 and 1800 as one edit. The idea (user's exact words in the note above; this is Hardening's reading of them): (1) Vineyards 8020, UP: a real exit up with a real stair; now it only looks like a lane running to 101335. (2) The long lane from the top of that stair to beside Steep Path 101335 stays, as a "fake road": decoration, no room, no compass exit of either room. (3) At the lane's end one more drawn way next to 101335, shown there as its exit DOWN; the player lands in 101335. (4) 101335 S: the exit to the upper legend home 104099 is overridden and not drawn, the home goes from the outside view (first wish: draw it, e.g. as a hut; "or delete ... indeed"). The game still has the exit, so whoever walks south must still land in a drawn inside. (5) Lower home 95144, north of 8020, stays. (6) Keys N and S: the user took that back ("Probably i am overreacting"). Test: every room represents its exits properly, each drawn way being one game exit in its true direction. Places now, space:rivendell-2 (x, y, level): 8020 at 398, -26.75, -2; 101335 at 398, -22, -2. Check the heights: stair, lane and upper way together must climb what the land climbs. See ADR 0497, 0502, 0504, 0506, 0551. Nothing is built.

## Resumed 30 December 2026

The user said “Pick the ticket about rivendell. I had an idea about eastern lane” and “Align with arch house kit how to proceed further.” This lifts the scheduling hold on MAPEDIT.1799 and MAPEDIT.1800 together. The later clarification above governs the two titles. House kit Rivendell coordinates the pair.

## Note 2026-12-30

Paired eastern vineyard job. Rivendell owns the terrain, lower and upper stairs, connecting path and combined handoff. Asked Arch House kit via board 461c7de8446f for the two frontage treatments only. Full instructions and measured baseline at storage/topics/rv-outdoor-28/dec30/vineyard/arch.md. Published way ends use automatic slope arrows on a 3 m shared-edge sample with just 0.34048 m of rise. Measure the full hillside before fitting flights. Keep the two home interiors and all commands.

## House kit check 2026-12-30

Fixes 97ff795b78, c311655ef6, 8b581c4dd8 and f48cc6f3b6 are on main and in tonight's world: the vineyard lane, its stairs and the benches. The saved cameras were not replayed on the new world.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
