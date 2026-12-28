---
id: "MAPEDIT.1571"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
request_id: "2f0c6816da3f50d31f73d7c448dd3855"
requested_at: "2026-12-27T00:24:49Z"
verification: {"visual": "Show the entrance and main house, clear sky and both guild doors. Capture rooms: 7994 8035 8007 8006 8047 8048"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare all courtyard and upper floor rectangles and preserve all directed exits"
deep_check: "Inspect approach, overhead cover and stair return on the combined build"
track: "House kit"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "Mapedit tickets from Cloudflare", "d6fe6351-f916-4e1f-be8e-329aebfdbd7a"]
stage: "handed-over"
branch: "integration/rivendell-valley-1228@3b52d68518"
worktree: "mume3d-rivendell-relief-1227"
stage_note: "Current main 57462a6cf2 reconciled incl Havens. 24/24 and 49 Python modules gate passed in 503s, sent to Bake 69a0ac665efd. Fresh world and matched views still pending."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rivendell-relief-1227", "branch": "integration/rivendell-valley-1228@3b52d68518", "started": "2026-12-28T10:11:26Z"}
---

# MAPEDIT.1571 — Are we sure that mage and cleric guild are ABOVE the courtyard?

## Request and captured context

```json
{
  "context": {
    "current_room": "8048",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8048"
  },
  "created_at": "2026-12-27T00:24:49Z",
  "description": "Are we sure that mage and cleric guild are ABOVE the courtyard?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 225202,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 12.6,
      "looking_down_degrees": 54.4,
      "position": [
        5860.54,
        69.6,
        -63.7
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "2f0c6816da3f50d31f73d7c448dd3855",
  "rooms": [
    {
      "authored": {
        "centre": [
          397,
          -14
        ],
        "frame": "space:mage-guild",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -28,
          -1
        ]
      },
      "key": "mume:405728",
      "map_id": "8048",
      "mmapper_cell": [
        397,
        -14,
        0
      ],
      "name": "Mage Guild"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:24:55.718Z"
  }
}
```

## What the picture shows

**View:** The camera is high and steep, looking down about 54° from above, with heading about 12.6° (roughly north, slightly east, north up on the map). The viewed room is Mage Guild (map id 8048). The player's own room is the same, since current_room and viewed_room are both 8048.

**What is drawn:**
- **Roofs:** Large slate-grey pitched roofs cover most of the frame. Pale cream gables and walls show at their edges, especially upper-left and at the centre-top.
- **Courtyard:** A small open courtyard with tan or brown cobbled ground sits at centre-bottom, below the roof edges. A teal-green circular feature (a fountain or planter) is at left-centre, and a few dark figures or props stand on the cobbles.
- **Central building:** A cream stone wall with a tan arched opening faces the courtyard at centre. Its doorway is lit warmly.
- **Labels:** The "Mage Guild" name appears in the room panel, not on the 3D pieces. The minimap shows the Rivendell area.
- **Arrows:** Two small "↑" markers float in the scene: one above the courtyard's right edge near the centre, and one at the top near the stone wall. These are exit arrows, not geometry.

**What looks wrong against the request:**
- The request asks whether the mage and cleric guilds sit above the courtyard. In the picture, the roofs lie over the courtyard from this high angle, so it is hard to judge height order by eye.
- The room text lists "up" as an exit, but the overlay notes "Missing: door->rock up: hatch wood (DISAGREE)", so the up connection is not drawn as a clear hatch.
- **Also seen:** A floating "↑" arrow stands where the up exit should be, and the guild's "kit south: hidden panel wood" is not visible from this view.

**Likely target:** The Mage Guild room (8048), specifically its up exit and the height of its roof relative to the courtyard. I am fairly confident about the room and its up exit. I cannot confirm the cleric guild's position because no cleric guild room is in the captured context, so I cannot name its id or check it.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Establish which rooms and roofs lie over each paved court. Leave the fountain open to the sky.
- Fit the Cleric Guild off the gallery clear of the fountain, keeping its north opening and south and upper doors. Keep the Mage Guild over the east court.
- Identify the main house and the way into it from the valley descent, bridge and courtyard entrance.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1571.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

8007 explicitly describes upper floors above the plaza, leaving the central fountain open. Check the precise footprints of both guilds against the routes. Their exact positions are inferred.

## 27 December · courtyard clearance

User: “What i didn't like were cleric and mage guild being actually directly above the courtyard. This seems to be a mistake, they should either be more north all together (stair leading north up to upper floor too, for exmaple?) or they should be instanced or something else. It seems to me the courtyard has to be completelly free”. Check every court and 8006. 8007 explicitly describes covered edges. Asked which reading holds. First visit proof required from the descent, crossing and courtyard entrance on main.

## 27 December · decision

User: “Ok, my bad! Then of course follow the descriptions. Possibly look for ways to properly fit the cleric guild. Current is not really acceptable.” Keep covered edges including 8048 above the eastern court. Supersedes whole-plaza clearance. Give 8047 a viable interior, preserve the north door and leave 8006 completely free overhead.

## 27 December · measured upper floor

feda507c18. The central 16 m bay is split into two 16 by 8 m rooms. Real full-map layout on the project rental at this SHA shows zero overlapping rooms above 8006 on storeys -1, 0 and 1. North to 8051, south to 97487 and up to 17943 still resolve. See storage/topics/feat-633/rivendell-finish-1227/guild-solved.log, guild-review1.md and guild-review2.md. 45 focused Python tests and 7 Godot smokes passed assertions with old data warnings. Keep visual acceptance open pending the new bake, roof edge, doors and approach.views.

## Note 2026-12-27

The 7y snapshot confirmed the new room sizes. Rebuilt 8 elven roofs and 7 home rows incl retirement of five unsupported home plans. 51/51 tests pass. Lead picked b30bbc7dff as 62499d5349 for nb3. The centre of 8006 is open. Eaves reach 1.33 m south from 8047 and 1.88 m west from 8048. Verify with a ground-level view and final-world ratchet.

## Note 2026-12-27

27 Dec, user on the revised arrival and upstairs plan: “This looks like a great design now”. Keep the north cleric bay, east mage bay and open fountain. Ground-level verification still due. Knowledge 7758ef0.

## Note 2026-12-27

User accepted temple passage on northern plan 27 Dec: “Ok, agreed. move on, i this this looks correct.”

## Audit against git 2026-12-27

Checked against git: af5d8bb0da (integration/rivendell-finish-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with 01a2b484-7cd8-7d62-942e-dcd483625d8a, who can pick it up again for what is left. Its last stage note was: Included in nb3. Pending combined package checks and visual inspection. Staggered descents joined, 31 town and hill tests passed. See storage/topics/feat-633/rivendell-finish-1227/verification.md.

## Picture check 2026-12-28

Pictures of e741f3eda2 (same baked world as main ed06893ce5 but for the manifest), mume3d-knowledge readings/seven-towns-2026-12-27/rivendell/main-e741f3eda2/: inside 8047 and 8048 looks right (panelled rooms, north doorway, Mage Guild ladder up). From 8007 no covered edge and no upper storey is drawn over the courts: the galleries are 81d10b53a2 on feat/rivendell-stone-1227, not on main and not in bake/nb4-final-1228. Open: galleries in a build; in the wood-preview two dark blocks at 8036 and an upper door over the fountain side seen from 8007 that seems to open into the air.

## Causes of the two oddities, 2026-12-28

Door in the air (8007 looking north-east): most likely 8047:south, the Cleric Guild's own exit to the legend home 97487. The home is its own space (space:dome-shaped-passage), so edges.json bakes the side as 'a Portal's way in' with face a, piece door, leaf timber_gate, and the leaf also shows on the outer wall one storey over the open fountain court 8006, with no floor before it. Not confirmed by a trial. A fix is in the bake (outer face of that side), after nb4. What the outside should show is with the user. Dark blocks at 8036: the wood-preview (4eac3ef5ad) lacked f602a27479; complete-preview (505e12c000) has it, and there both pieces have the stepped outline of the flights behind them: solid stairs in dark blue-grey stone seen from their closed side. The well liners are gone; only the dark, blank stair backs are left.

## Own pictures of main, 2026-12-28

Rented run main-1228-005401-1168224 (arch storage/rented/results): sky 8006, north and west 8006, 8047, 8048 written and as in the e741f3eda2 set: open sky over the fountain, no upper storey drawn from the court, so the door over the fountain cannot be judged on main. The sixth view (above 8048, orbit) is missing: Godot 4.7.2 ended with signal 11 right after rooms_ready for 8048, top frame main+4746d59. Seen once; no other of the newest 80 rented runs has it.

## Owner 2026-12-28

The user: 'Leave that ticket to house kit session on codex. Rivendell is its work'. All of it goes there (board 01a2b484-7cd8-7d62-942e-dcd483625d8a), the door over the fountain included; Mapedit tickets from Cloudflare does nothing more on it. Question not answered by the user: what the outer wall shows at 8047 south (plain wall was our suggestion, or a balcony, or the door as it is).

## Note 2026-12-28

User asked for explanation of outer face above fountain. Illustrated courtyard view 05-courtyard from wood-preview, explained private interior exit versus unsupported door from below. No new layout choice made yet.

## Note 2026-12-28

User decision, 2026-12-28: “Legendhome doors should be visible only on the side where they have the exit. This door is in the cleric guild. It should not be visible from the outside. The same applies to all legendhome doors.” Apply globally by room-facing exit, keep both directions of travel.

## Note 2026-12-28

Verified on 887adcc7a7 retained world, rooms 8007, 8006 and 8047. Scaled bays now close over the guild threshold outside and keep its pointed timber door inside. Pictures storage/rented/results/integration-rivendell-valley-1228-1228-040536-273653/views/. New world verification outstanding.
