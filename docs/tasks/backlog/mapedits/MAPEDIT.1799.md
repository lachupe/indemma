---
id: "MAPEDIT.1799"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f35a7a7e243b62a4efae8e8a70f72a21"
requested_at: "2026-12-30T00:45:30Z"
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

# MAPEDIT.1799 — idea, lets just delete this fucking legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "95144",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "95144"
  },
  "created_at": "2026-12-30T00:45:30Z",
  "description": "idea, lets just delete this fucking legendhome",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 133072,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.5,
      "looking_down_degrees": 26.4,
      "position": [
        6037.5,
        24.8,
        -156.67
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f35a7a7e243b62a4efae8e8a70f72a21",
  "rooms": [
    {
      "authored": {
        "centre": [
          403,
          -22
        ],
        "frame": "space:living-room-4",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:living-room-4",
        "position": [
          403,
          -22,
          0
        ]
      },
      "key": "mume:10213067",
      "map_id": "95144",
      "mmapper_cell": [
        403,
        -22,
        0
      ],
      "name": "Living Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:45:36.343Z"
  }
}
```

## What the picture shows

**View:** The camera is above and behind the building, looking north (heading 353.5°) and tilted down about 26°, with a 40° field of view. The viewed room is the Living Room (#95144), the current room. Its exits are east and south.

**What is drawn:**
- **Ground:** Dry yellow-brown grassland with patches of green, stretching to a hazy horizon. A grey-green paved or stone-looking ground surrounds the building.
- **Living Room (centre):** An open-sided room with a dark brown plank floor. Its north wall is light wooden planking with two arched stone-framed windows in white pillars at the corners. Its west wall is a low grey stone wall with a potted plant. Its south wall is low grey stone with an arched opening. The south exit has a floating label "↓ Vineyards" below it.
- **Player:** A figure stands on the plank floor, near the centre of the room.
- **East (right):** A larger stone wing with a row of four arched windows, under a tall, steep dark slate hip roof that rises above the room. The roof covers the room's east side.
- **Height:** The room has walls at ground level and the roof is above them. The stone wing sits at the same ground level.

**What looks wrong against the request:** The request asks to delete the "legendhome", which is the whole building in the picture. The Living Room is only one room of it. Nothing in the picture is clearly wrong with the building itself.

**Also seen:** A bug report box is open over the lower centre, with the text "idea, lets just delete this fucking legendhome". The map inset (top right) shows many rooms, but only one room is captured in the context.

**Which rooms:** The request most likely points at the Living Room (#95144), the viewed room. I'm fairly confident about this (about 70%), because it is the only captured room. The other rooms of the building are not in the context, so I can't name them or their ids. The building is probably the legendhome, but I can't confirm that from the picture alone.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 8020 the short north walk leads to the vine-covered cottage 95144. UP visibly starts a separate stair, follows the grade and lands in 101335 without another command. The living room, its east exit and south return remain accessible.
- Two stair flights and the winding, railed lane form one UP/DOWN connection. Add no room, route command or compass exit. Preserve the server graph, both interiors, north/south input and room descriptions.
- Check both approaches and returns, stair support, rail and door clearances, player visibility and the two saved report cameras on the new bake.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1799.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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

Fixes 97ff795b78 and c311655ef6 are on main and in tonight's world: nothing is drawn at the way into the legend home, and two stairs with a lane climb the vineyards. The two saved cameras were not replayed on the new world.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
