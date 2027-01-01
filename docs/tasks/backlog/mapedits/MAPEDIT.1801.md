---
id: "MAPEDIT.1801"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "ee4794dea2492bcf341e6d80f74bc21b"
requested_at: "2026-12-30T00:47:11Z"
reporter: "86c4c606"
verification: {"visual": "Room 105229 at the reported camera and up close"}
topic_plan: "self"
fast_check: "bridge_arch_smoke"
deep_check: "landing gate"
track: "House kit"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "House kit Rivendell", "Mapedit and small map fixes"]
stage: "in-progress"
branch: "mapedit/rv-northern-crossing-1230"
worktree: "mume3d-rv-northern-crossing-1230"
stage_note: "Architect owns crossing, High Garden, strip and Winding Building. Study before build. Only the leafy hedge 30c9ad9710 is retained for combined review."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-northern-crossing-1230", "branch": "mapedit/rv-northern-crossing-1230", "started": "2026-12-30T11:20:08Z"}
---

# MAPEDIT.1801 — the bridge needs better models for the balls and tree stuff

## Request and captured context

```json
{
  "context": {
    "current_room": "105229",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105229"
  },
  "created_at": "2026-12-30T00:47:11Z",
  "description": "the bridge needs better models for the balls and tree stuff",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 258884,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348.9,
      "looking_down_degrees": 37.8,
      "position": [
        5881.67,
        23.98,
        -180.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ee4794dea2492bcf341e6d80f74bc21b",
  "rooms": [
    {
      "authored": {
        "centre": [
          397.3125,
          -4.75
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          0.375,
          1.5
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -22,
          1
        ]
      },
      "key": "mume:243347",
      "map_id": "105229",
      "mmapper_cell": [
        398,
        0,
        0
      ],
      "name": "The Curving Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:47:18.057Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-southeast of the scene and looks north-northwest (heading about 349°, north is up on the map). It is raised and tilted down about 38°. The player appears to stand on or beside the curving bridge in The Curving Bridge (map id 105229), which is also the viewed and current room.

**What is drawn:**
- **Ground:** A grey-brown paved plaza fills the lower centre and right. Grass lies on the left and right. A wooden deck runs across the upper area, north of the bridge.
- **Bridge:** A pale stone path curves north-south through the middle. Green hedge edges line both sides, built from many round, flat-shaded green balls.
- **Trees:** Dark, blobby conifer-like clusters stand on the left of the path, at the north end near a dark doorway opening, and in the bottom-centre plaza.
- **Walls and buildings:** Cream arched walls with windows run along the back (north) and left. Stone buildings with arched doors stand on the right and at the upper right.
- **Props and figures:** A low stone well or fountain sits at upper left. A small humanoid figure stands on the path near the lower centre.
- **Labels:** A tooltip reads "Bridge (model:garden_curve), running north-south".

**What looks wrong against the request:**
- The round balls in the hedge edges are coarse, flat green spheres clumped together. The request says they need better models.
- The tree clusters are dark, jagged, blobby shapes. The request says they need better models.
- The bridge's white arched supports on the left look intact.

**Also seen:** The tree blobs at the north end overlap the wall and stair edge. The dark opening near the north wall may be a doorway, but this is a guess.

**Likely target:** The request most likely points at the bridge room, The Curving Bridge (105229), and specifically its garden_curve bridge model with the hedge balls and trees. Confidence is high, because the tooltip names that model.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

The user chose “Slim white stone throughout, carved rails on the stairs and arch, flowering hedges on the curve”. This expands the original hedge request to the entire crossing.

- Before construction, reconcile room descriptions with a measured plan and section. Include the two lower rooms, lawn strip, both stair runs, footprint of each deck, all exits and actual sources of ground, greenery and wall geometry.
- From the High Garden follow 105221 UP to 105228, east to 105229 and DOWN to the Winding Building 105224. Verify the return and ground approaches. Keep the connections and usable landings. Match the white stone at both stair heads and the joint of the narrow arch and curve. Verify support from below.
- Preserve the leafy 30c9ad9710 hedge and white blooms on the curve alone. Verify both faces, seams, late model loading, shader warm-up and bridge_arch_smoke cost. Reject the spiky version. Identify and resolve the adjacent tree clumps against the room descriptions.
- Show a long oval High Garden with white seating and statuary, flower-covered climbing frames and a flowered banister. Retain the real Winding Building facade. Finish garden boundaries and account for the strip between them. No extra dry-bed sheet above an occupied floor, floating house panels, abrupt wall ends or new through-exit.
- Check the original camera, both stair approaches and lower view after the relevant bake. Verify against a dry crossing and a water crossing elsewhere before changing a shared ground rule.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1801.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

The user, 2026-12-30, on the hedge pictures of fix/reports-models-1230 @ c45eb0940f (asked: stay out until fuller and lighter, or land as is): "I guess make it lighter and fit together better"

## Note 2026-12-30

The user, 2026-12-30: "I don't like the spiky bridge, doe snot fir the elven style". Read as House Kit's version fix/rv-bridge-hedge-1230 @ f05caff92c (white spiky wall), which House Kit had already withdrawn: not to be landed. The other version, fix/bridge-hedge-1230 (light leafy hedge with white blossoms), was shown to the user and still waits for a yes. The bushes beside the bridge ("tree stuff") stay open.

## Note 2026-12-30

House Kit's own hedge (fix/rv-bridge-hedge-1230) is withdrawn and never lands; the user, 12-30: "I don't like the spiky bridge, doe snot fir the elven style". The replacement is fix/bridge-hedge-1230.

## Note 2026-12-30

The user on the leafy hedge (fix/bridge-hedge-1230 @ 30c9ad9710, landing gate passed): "The second one is better." Then on the whole crossing: "What is the stone and green bushes below the bridge btw? Seems the normal brdge code kicks in or something and places the obligatory ground?" and "This whole place leaves a fully unfinished look. The bridge hangs in the air, what is below. Why are there two loose walls in the background? The pieces for the bridge do NOT fit together - the stairs are one style, arched bridge second, curved bridge third, thick, massive." The hedge is held and goes in with the rebuilt crossing, not alone. Measured (tools/room_nodes_probe.gd, 105229): - The cobbles: 105228 and 105229 each lay the dry-bed sheet of RoomFloor.ground() (DRY_BRIDGE_DROP) 4.5 m down, 0.1 m over the High Garden's own plank floor (105221), and over the lawn north of it. Game code, no bake. - Below: the High Garden is half a cell deep; an 8 m strip of lawn lies between its north wall (Kit_105221_north) and the Winding Building's south wall (Kit_105224_south): the two loose walls. Layout, needs a bake. - The Curving Bridge has house walls of its own at bridge height (Kit_105229_east, Kit_105229_north), hanging over the lawn. Baked. - The bushes belong to none of the bridge rooms' own pieces; what plants them is not found yet.

## Note 2026-12-30

Handed to the Codex House kit session (House kit Rivendell). The user, 2026-12-30: "There is not much of a garden down there, is there? The garden walls just seem to end abruptly. They also look more like a building wall, not a garden wall. Do we need additional study on what is where below and around in rivendell? I guess, send this ticket to codex house kit session instead all together." The scope is now the whole crossing and the ground round it: 105228, 105229, both stairs, the High Garden 105221, the lawn strip and the Winding Building 105224. First a study of what stands where below and around them, from the room words, then the build. Open with the user, not answered: one style for the whole crossing. Hardening proposed the slim white stone with carved leaf banisters of the arched part (105228: "very narrow", "banisters have been carefully carved"), with the hedges as the banisters of 105229 only. What the words ask of the High Garden: a "long, oval shaped garden", white statues, climb aids overgrown with flowers, white benches, a flowered banister with the ground twenty yards below. Drawn today: a half-cell room with house walls with windows, planks under cobbles, one statue, one bench, a few flowers. Ready to use: fix/bridge-hedge-1230 @ 30c9ad97109f11480ed40e438b4db60b398f3bea, the leafy hedge of 105229; the user: "The second one is better." Landing gate passed on that commit. The first review's two findings are fixed in it (leaves missing when their model loads late; look not declared for the warm-up); the fixes have had no second review. Not landed and not to land alone. Worktree mume3d-hs-models. Pictures: storage/rented/results/fix-bridge-hedge-1230-1230-091623-1656180/after/ (1801-camera, -east, -near, -west); storage/tmp/hardening/bridge-hedge-before-after.png. Probe of every piece drawn round 105229: storage/rented/results/scratch-bridge-under-1230-1230-104632-191237/nodes.txt.

## Note 2026-12-30

User decision, 30 December: “Slim white stone throughout, carved rails on the stairs and arch, flowering hedges on the curve”. Apply to both flights, narrow arch and garden curve. Retain the preferred leafy hedge 30c9ad9710 only as part of this crossing. Study ground, supports, garden and buildings before building.

## Client side ready 2026-12-31

fix/rv-crossing-client-1230 @ 61f9c8fea5: two reviews CLEAR, 9 of 9 tests, four final pictures good. Landing held for the planned garden bake that removes the two old bushes; landing gate still to run then. Notes: storage/topics/rvx-1231/handover.md.

## Note 2027-01-01

1 Jan 2027: not in the shared bake (integration/shared-bake-0101 @ 0f2cf7b322). The old bushes rest:west/105229#0, 105229:south and hanging walls 105229:east come from the bake's side rules, not from hand rows. After that bake lands: one branch on main with their removal and the client part fix/rv-crossing-client-1230 @ 61f9c8fea5 (conflict in bridge_model.gd), review, landing gate, next planned bake.
