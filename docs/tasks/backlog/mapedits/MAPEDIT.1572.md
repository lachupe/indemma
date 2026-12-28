---
id: "MAPEDIT.1572"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "998aef6378185f5d4a21ecccf2d7d817"
requested_at: "2026-12-27T00:27:32Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "headless rule tests for the changed rule"
deep_check: "quick_gate landing on the tip; pictures of the room after the bake"
landed: "1b2e69bb1b65 2026-12-28"
implementers: ["Bugfixing", "Homestead mapedits", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "d0b81525-ae09-41a5-8f2f-9af3ea661568"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1572 — ingrove is actually 1s of me

## Request and captured context

```json
{
  "context": {
    "current_room": "9545",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9545"
  },
  "created_at": "2026-12-27T00:27:32Z",
  "description": "ingrove is actually 1s of me",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 191440,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        7565,
        83.68,
        695.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "998aef6378185f5d4a21ecccf2d7d817",
  "rooms": [
    {
      "authored": {
        "centre": [
          499,
          -74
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
          499,
          -74,
          2.11022424697876
        ]
      },
      "key": "mume:3229767",
      "map_id": "9545",
      "mmapper_cell": [
        499,
        -74,
        0
      ],
      "name": "Outside the Village Walls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:27:38.851Z"
  }
}
```

## What the picture shows

**View**
The camera stands south of the walled village, looking north (heading 0) and tilted down about 46 degrees. It is high above the ground, about 84 units up. The viewed room is "Outside the Village Walls" (map id 9545), which is also the current room. The player is not inside any other captured room.

**What is drawn**
- **Ground:** Green grass covers most of the view. A pale dirt road enters from the top centre, curves down the middle and bends left toward the lower-left corner.
- **Walls:** The viewed room's brush wall of vines on mature elms is the south side, so it lies toward the bottom of the picture. Its exact outline is hard to read. A dark, curved edge runs along the lower-left, which may be part of it (guess).
- **Buildings:** A wooden house with an orange-brown roof sits right of centre, above the middle. A square enclosure with a tan floor and small grey-brown props sits in the lower centre, south of the road (guess: a yard or building).
- **Props and scenery:** Scattered trees and bushes, including large elms, plus a small wooden frame or stand at lower-left. A few small figures or stones appear near the trees.
- **Labels and overlay:** The room-title panel shows exits north, east and west. The minimap in the upper right shows a "Small village" label. No room named "Ingrove" is visible anywhere in the picture.

**What looks wrong against the request**
The request says "ingrove is actually 1s of me", meaning Ingrove should lie one room south. The viewed room's exits are north, east and west only, and the south side is drawn as the brush wall. So the south link to Ingrove appears to be missing or blocked. This is only a guess; the picture cannot show the intended room.

Also seen: the lower-centre enclosure has no visible connection to the viewed room, and the road and wall edges do not meet clearly.

**Likely target**
Room 9545 "Outside the Village Walls" is the most likely piece the request points at, since it is the only captured room and its south side is the wall. Confidence is moderate (about 60%). Ingrove itself is not captured, so its id is unknown.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Ingrove stands directly next to room 9545 on its south side: its outer wall on or right behind 9545's south edge, with no strip of grass between (the user's answer of 2026-12-27). The miniature stays within its cell (499,-75) and is not scaled up.
- The way in east from 104493 keeps working with its gate in place, and the rooms touching the village are checked.
- One picture from the request camera on the rebuilt model, before and after, with the measured gap.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1572.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Homestead work 2026-12-27

Nothing built for this ticket yet. 9545 is at cell (499,-74); the Ingrove miniature already stands one cell south at (499,-75) (data/overlays/gems_hand.json gem.vale-ingrove), as the homestead-road entrance does. The request picture shows the old flat miniature (v0.4.2); the rebuilt one (57c0067ee4) is in origin/integration/rivendell-finish-1227, not released. Open question to the user: (a, recommended) the box should simply read as Ingrove, which the rebuilt model covers; (b) walls and village should start right at 9545's south edge; (c) something else. Before/after of the builder people per room, from FIX.1994's rule (same branch): | before | after | area | rooms (map id) | |---|---|---|---| | mannish | beorning | - | 9706, 9708, 17287, 103153 | | mannish | beorning | the Northern Anduin Vale | 9547, 9549, 9550, 9551, 9552, 9554, 9555, 9558, 9560, 9563, 9568, 9570, 9573, 9697, 9699, 9700, 9702, 9703, 9705, 17284, 17286, 17290, 17291, 103304, 115029 | | mannish | rohan | Fangorn | 18573, 18766, 18822 | | mannish | rohan | Rohan | 18806, 18807, 18808, 18810, 18811, 18812, 18813, 18814, 18815, 18817, 18818, 18819, 18820 |

## The user's answer 2026-12-27

Relayed by the session "Mapedit tickets from Cloudflare": "Something is off there with position of ingrove icon. Check the screenshot. I stand in a room and ingove is south of me, must be in direct vicinity, but on the screen it was like 1 full room away". Ingrove does not move to another cell; it must begin at 9545's south edge.

## Ingrove fix 2026-12-27

Cause: gem.vale-ingrove is told to fill 15 x 15 of the 16-wide cell at scale 1, but `tools/house_lab/vale_small.py` built the bed and palisade for a width of 10.7. The wall stood 3.35 beyond 9545's south edge, and 9545's own wall on that side is left out because the gem replaces the sides of its neighbours. The model is centred; no sideways offset was found.

Change (d14466ddfd): the bed and palisade take the whole frame. Houses, lanes and the west gate keep their size and place. `tests/test_vale_small_landmarks.py` now requires the wall to reach the frame the gem takes.

Evidence: the request camera on the rented machine, before at af5d8bb0da and after at 3ea040bed0 (same files as d14466ddfd). The wall's distance beyond 9545's south edge went from 3.35 to 0.62 (model geometry; the pictures agree within about half a unit). The west gate is open and the village is centred on the player's column. The sister miniatures of Bree, Fornost, Lórien, Harlond and Forlond have the same fit fault; they were not changed (House kit, message a16004c1088f: other owners).

Left: the houses stay in the middle, so there is now an empty yard between them and the wall. Nothing baked, nothing seen in the game.

## Ingrove fix after House kit's new model 2026-12-27

Main brought House kit's newer Ingrove (FEAT.633: log houses, a living thorn hedge), still built 10.7 wide with no gate. The merge e90dc8398a carries the same fit over: bed and hedge take the whole 15-wide frame; the hedge keeps its bush count and each bush is longer. cd01d76e09 holds the new stand-in rows. This replaces the palisade text above where they differ.

Evidence: the request camera on the rented machine at e90dc8398a's files (probe with main's packs list). The hedge's outer edge is 0.5 past 9545's south edge by model geometry, was 3.35.

Left: the houses stay small in the middle of a bare yard (the user looks at the picture before the hand-over); House kit's hedge has no gate; not seen from ground level.

## Independent review 2026-12-27 · d14466ddfd · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: d14466ddfd
- verdict: land
- check: test_vale_small_landmarks.py
- remaining: View Ingrove and the rooms around it in game after the bake; the yard between houses and wall is empty
- source: subagent review report of 79b03fa24b..d14466ddfd, 2026-12-27
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Independent review 2026-12-27 · cd01d76e09 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: cd01d76e09
- verdict: land
- check: test_vale_small_landmarks.py
- remaining: View Ingrove and the rooms around it in game after the bake, also from the ground; the user's look at the small houses in a bare yard; House kit's hedge model has no gate, the acceptance says gate in place
- source: subagent review report of MAPEDIT.1572 at cd01d76e09, 2026-12-27
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## The user's yard decision 2026-12-27

Relayed by the session "Mapedit tickets from Cloudflare"; the user's choice: "Spread the houses / Houses move out to fill the yard; House kit agrees first, since the model is theirs". Houses move, not scaled; each keeps its side of the crossing; paths extend; hedge and place unchanged; a hedge opening only if House kit agrees.

## Note 2026-12-28

In bake nb5-1228 (claude/mapedit-homestead-ingrove-1227 is in it). LEFT after it lands: House kit takes the picture from 9545 looking south and measures the gap between Ingrove and the room's south edge; the user's report was that it looked 'like 1 full room away'. The insides of the log houses are FIX.2167. (note from the session 'Mapedit tickets from Cloudflare', which the user archives today; no session follows this up)

## Verification 2026-12-28: failed

The landing a3dc2e22eecb names it in a `Fixes:` trailer, but its rooms (9545) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1572): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

28 Dec, Bugfixing: the change IS in 0.5.1; the check that reopened this ticket does not see it (FIX.2214). Pictures of the release are ordered (probe/homestead-1228) and decide.

## Decisions and evidence

28 Dec, Bugfixing: 9545 looking south in 0.5.1 (storage/topics/bugfixing-1224b/1572-1574-sheet.png): the hedge of Ingrove begins a short stretch of meadow in front of the viewer, houses spread over the yard. The user's look decides.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
