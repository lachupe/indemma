---
id: "MAPEDIT.1505"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b08697bf6591c1bc58423286ee6c40e1"
requested_at: "2026-12-19T23:50:41Z"
topic_plan: "docs/plan/house-kit-track.md"
verification: {"visual": "From 11603 show west, south and east clear of the extra wall kit, including projecting sections and rubble. Preserve the actual city wall and the east to north bend."}
fast_check: "Identify the owners of the projecting west section and broken south pieces. Preserve 11737 east and 11602 north."
deep_check: "Inspect west, south and east at eye level, then the overview. Walk the causeway in both directions. Do not add exits to match compass sides."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1505 — Get rid of the stupid walls kit around this rooms W, S and E exits. They are useless here. Make the 

## Request and captured context

```json
{
  "context": {
    "current_room": "11603",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11603"
  },
  "created_at": "2026-12-19T23:50:41Z",
  "description": "Get rid of the stupid walls kit around this rooms W, S and E exits. They are useless here. Make the city look stupid",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 213250,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.3,
      "looking_down_degrees": 34.7,
      "position": [
        3560.84,
        32.71,
        2263.18
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b08697bf6591c1bc58423286ee6c40e1",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -174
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
          248,
          -174,
          0.91287362575531
        ]
      },
      "key": "mume:15428556",
      "map_id": "11603",
      "mmapper_cell": [
        248,
        -174,
        0
      ],
      "name": "The North-South Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:50:47.377Z"
  }
}
```

## What the picture shows

**View**

The camera is high and tilted down about 35 degrees, heading roughly north (347.3, so north is up on the picture). It looks over a walled fortress toward the north, with the viewed room, "The North-South Road" (map id 11603), in the open grass courtyard near the bottom centre. The player's figure stands on that grass at about the middle of the picture. The camera position in the context does not match the room's display position, so the room match rests on `viewed_room`.

**What is drawn**

- **Ground:** green grass with sparse tufts in the courtyard. Sandy and brown earth on the left shore. Darker grey-green water fills the far left and far right.
- **West side (left of view):** a tall grey stone wall with crenellations runs from the foreground toward the back-left, with a round tower at its far end.
- **South side (bottom, near camera):** a lower grey wall with merlons, with a stepped stair block at its lower left (about x 600–680, y 740–800). A translucent, ghost-like grey slab overlaps the wall between roughly x 580–1100, y 580–720.
- **East side (right of view):** a tall grey wall with a stepped walkway and merlons, running down to the south-east corner. A dirt road curves past its outside.
- **North side (far, top):** the gatehouse with arched openings, a squared tower, and a round corner tower. A small blue-grey slab sits near the top centre (about x 875, y 240).
- **Labels:** "Tharbad" is drawn on the left, over the water.

**What looks wrong against the request**

- **The W, S and E walls of 11603:** the grey crenellated walls on the left, bottom and right of the courtyard are the wall kit the request wants removed. They stand on the room's west, south and east sides, as the request says.
- **Translucent slab on the south side:** the ghost-like grey slab across the south wall looks like a faded or doubled wall piece and should probably go with the others.

**Also seen:** the stair block at the lower left of the south wall, the blue-grey slab near the north gate, and a small red marker on the grass to the right of the courtyard (about x 1200, y 510). I cannot tell whether that marker is a prop or an exit arrow.

**Likely target**

- **Room 11603, "The North-South Road":** high confidence (about 80%). It is the viewed and current room, and the walls around the courtyard match the W, S and E sides the request names.
- **Wall pieces:** the W, S and E walls are the likely target; the north gatehouse is probably not part of the request (medium confidence).

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The west, south and east road exits stay open without surrounding wall kit pieces.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1505.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Removed the stray defensive ring from 11603. Confirm west, south and east are still open. Keep individual visual acceptance pending.

## Verification 2026-12-21: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 11603-player and overview show the east side open, but a long straight wall still projects south from the fort across the west side of the clearing. Detached masonry and low wall sections remain along the southern edge. The three approaches are not all clear of wall pieces.

Look at: 11603 looking west from the player toward the projecting wall and south along the broken masonry at the road edge.

Pictures:
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1505/11603-player.png
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1505/11603-overview.png

## Note 2026-12-21

Clarification from the original picture and released room data. West, south and east are the three sides to clear of stray kit pieces. The real causeway bends from 11737 east to 11602 north. Preserve those routes, the approved city gate and the miniature defenses. Do not invent west or south routes. Inspect the west spur and low south fragments separately.

## Note 2026-12-21

Prototype 2eabe679ed. Release side_pieces.bin shows 9 wall pieces on 11603 west and 63 blocks on the shared south edge with 11781, separate from the ring. Both sides accepted by the closed-side writer as bramble verges. Verify after bake with north gate and east road.

## Note 2026-12-21

Keep the 2 by 1 exterior at [247..248,-173]. Read the adjacent room descriptions again on 21 December. The northern row is the walled approach 11214 and guard room 93651 (MAPEDIT.474). South is a raised road 11603 with the city wall in the distance, then Small Hill 11781 looking north to town. The hill sees water west and a road east. 11737 and 11845 put that causeway beside the river. Keep both river grilles, the offset land gates and the north approach walls. Offline walked 11603 east and back and north to 11602 and back. Check the actual verges after bake.

## Note 2026-12-21

Follow-up on causeway and water gates. HS.49 holds 11603 at 3.469 vs 11845 at 0.725, but the exterior picture shows no distinct continuous stone embankment. The composed gates are centred on row -173. The actual west portal goes east from 11262 (247,-175), two rows south. The water directly west is Nen Kalthar 11259, not the Greyflood. The east portal starts at 11846 (249,-172), one row north. Preserve navigation and the small footprint. Trace the channels to the original portal rooms before changing gates.

## Note 2026-12-21

Prototype d062fa400a. The southwest cell 247,-174 has no map room. Seat L around 11603, pave both turns through 11737. Connect 11845 to 11262 through the water gates. Initial dry fit accepted, water.bin replay reached both. Remains open for trial bake, exits, navigation, screenshots and review.

## Note 2026-12-21

Prototype cff69b7599 supersedes d062fa400a. The inlet follows 11846 west towards 11591. Outlet faces west from 11599 toward the 11262 pool. Keep 11845 north of the 11603/11737 bend. No mapped south river across the road. Thick stone embankment follows both road arcs. Fit and water-map replay passed. Needs post-release trial and captures.

## Note 2026-12-21

Player correction 2026-12-21. The NE water room 11846 west leads to 11591. The Greyflood pool 11262 east leads to 11599. cff69b7599 joins the water but both grilles miss their exit lines by 14 m. Reject current grille placement. Keep 11214 north approach, 93651 sentry, 11603 causeway and 11781 hill. Require proof from each water room facing the exit. Compare a compact core with extended water gatehouses to a 2 by 3 plan. No river move approved.

## Note 2026-12-21

Prototype e331e40f53d1 aligns both water grilles with room exits and extends quay walls. 141 Python tests plus 1130 Godot checks passed. Await baked pictures and review.

## Note 2026-12-21

Prototype 82d1d9154348. Checked actual generated modules against the 5.2m river and 11603. Quays stay out of the causeway room. Gate and corner abutments retain full depth. 144 tests pass. Next inspect 11603 west, south and east and walk both directions after scoped bake. Evidence storage/topics/feat-633/review-43/fit.png and river-replay.txt.

## Note 2026-12-21

User: “If not yet done - please, don't do this southern additional walls. Keep the entrance as it is then.” 426e28cee4 removes both added southern wall extensions and keeps the entrance, river and causeway. Added check that no quay extends beyond the southern bed edge. 144 tests and local replay passed.

## Note 2026-12-21

Walked east road 11737 to 11603, turned north into 11602 and returned via 11603 to 11737 on existing map. Recheck with the revised miniature after release.

## Note 2026-12-21

Prototype ed272faa163e. Keep the L and the raised causeway in the open SE quarter. Pier reaches pool directly, west gate unchanged. Moving 11262 would lose west and south adjacency. 145 Python tests and 93 Godot checks passed. Replay shows 48 square metres wet under sentry and dry approach. Await shared bake, pictures, walk and review.

## Note 2026-12-21

The lone arch correction landed afb65a4885. This bake rejects Tharbad at final terrain check R6 and draws old icons. Followup fix/tharbad-bed-1221 f371428d87 finds 34 valid dry points where all five centre/quarter probes cross river or notch. 129 tests green. Await coordinator and verify drawn in final surface, then outside captures.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
