---
id: "MAPEDIT.1515"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1a4a897cbcc03b6f2b57e4447aeddc2"
requested_at: "2026-12-19T23:54:20Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure plot depth and neighbouring wall endpoints."
deep_check: "Revisit 11527 at the reported camera and from adjacent rooms after exit and return. The east frontage fits against a straight city wall with routes clear."
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "3695962465 2026-12-21"
visual_proof: {"landed": "3695962465 2026-12-21", "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1515/742aaa07a9e432c1fbb6f783cdb017a78aae4755b34b0b34cd93d0a80be3b4c0-2026-12-21-11527-player.png", "<keep>/finds/after-pictures/MAPEDIT.1515/f9797a2ff89bd84db8713e427a9cabfb0bd63c51f9d74be59f8b50c1bc4f4d8b-2026-12-21-11527-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1515/00b0f7c262c85fb9a5a812ba04d3809cac8a56f392f42cce4f538186f53f7ac2-2026-12-21-11527-overview.png"], "scope": "6624c4c096cbf1745eebfd1940209e0d65387eed59d0e1ef50644f26b0ee4776", "condition": "Check every requested change in the reported room and inspect the whole room", "head": "982c0ce6798b76891ff43dcb8c4f2e98066778dc", "reason": "yes: 11527-side-east shows a stone gabled house with a window facing the street. Player and overview show its dark roof filling the former recess, the city wall aligned straight behind it from the corner tower past the new house, and the paved approach to the bridge clear."}
review: {"reviewer": "01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504", "model": "GPT-6", "day": "2026-12-21", "scope": "4c1d36c170ef62fa830e6682e21e88dc005ab4f6553b38a47bf2e87c5af5bd60", "topic": {"topic-1": "Inspect the final placed building across entry, cutaway, exit and return. Every occupied wall interval has one owner. The visible faces keep their own scale and materials. A retaining face cannot cover the inhabited side.", "topic-2": "Terrain supports the full footprint and meets thresholds in the active instance. Bridge ends meet their roads while the span stays clear. Check real slopes and intentional level changes.", "topic-3": "Preserve the Fornost entrance, existing routes, non-house structures and all unproved miniature sites. Keep the original representation until a whole replacement fits. The December 20 hold below scoped the first review. The user later authorised the release fixes merged at a6577f6e0f. The newer grade, miniature and family changes still await their own proof. The earlier hold and lab sequence remain historical context.", "topic-4": "Establish a single floor datum for terrain, door, building and roof. Check placed vertices at street level on flat and rising plots, including adjacent rooms at different heights. The West Gate view must show the ground storey.", "topic-5": "Each occupied wall stretch owns one structure, both finishes and the same real openings (ADRs 0234, 0402 and 0403). On entry only visibility changes. The jamb, leaf, sill, foundation and ground stay put. Closed, open, secret and shared ways keep their interaction and clearance. Leave squeezed plots, walkable roofs and special models intact.", "topic-6": "Treat the interior finish separately from terrain overlap. Check material scale and filtering from the doorway and in cutaway, then move the camera and re-enter from cache. No doubled surfaces or flashes.", "topic-7": "One town representation occupies its accepted socket. Verify each approach, land contact, visibility and return before retiring the prior representation. A second icon on the road fails even if the new houses look correct.", "topic-8": "Keep the five reports below independently verifiable. Evidence comes from the affected prototype and the corrected build at matched cameras. A pass on main without the prototype cannot clear them. ### Bree triage order, 2026-12-20 1. MAPEDIT.1478, buried West Gate buildings. Trace the floor through export, layout and rendering first. 2. MAPEDIT.1480, moving interior walls, and MAPEDIT.1481, street flicker. Isolate geometry owners before changing texture work. 3. MAPEDIT.1479, pixelated interior finish. Compare like materials on the two faces after placement is stable. 4. MAPEDIT.1477, duplicate town. Use the existing special-place socket, with the old composition removed in the same change. The automatic single-house fixture also needs an opening audit before release. At 5e6605efd0 the Bree export includes 28 automatic singles. Of these, 16 have their only cardinal exit to an open room on a different side from the fixed south door, six have a south exit and six need separate investigation. Check offsets even when the direction matches. ### Prototype boundary, 2026-12-20 Historical request. See the later release boundary under [topic acceptance](#topic-acceptance). The user in the House Kit chat asked to fix Bree in this order, \u201cFirst the sinking houses, then the walls and doors. Keep it all on the prototype branch until I have checked it again.\u201d The user also said \u201cI am actually almost happy with how fornost looks from the outside, i.e with the entrance. May be do not change that\u201d. Preserve the current Fornost outside view and entrance. Check that shared code leaves that path unchanged. No city rollout or landing."}, "checks": {"ticket-1": ["pass", "11527-player and overview show a dark roof in the east recess and continuous straight battlements. The bridge approach remains open."], "topic-1": ["pass", "kit-verified-east.log reports unchanged RingHouse bounds on return. city_ring.fit_ring_houses removes the redundant turn and retains the adjoining home. No interior in this sealed design."], "topic-2": ["pass", "old-tower-1220.md measures a 4.97 m foundation over ground down to -4.62 m. side_kit_draw.ring_house samples the bed and extends to the wall. Broader bridge proof stays separate."], "topic-3": ["pass", "RING_HOUSES selects only Tharbad. test_city_ring rejects a gate or occupied plot. Fornost and miniature replacement remain separate work."], "topic-4": ["pass", "kit-verified-east.log gives the house base at 0.0 on both visits. The roof and base share the same transform. West Gate still needs MAPEDIT.1478."], "topic-5": ["pass", "test_city_crowns requires no rooms or door parts. 11527-side-east shows the blind window. Real opening interaction remains with the door tickets."], "topic-6": ["pass", "kit-oldtower-shots/quay.png shows a single stone gable. No interior to re-enter. Interior movement and filtering remain with MAPEDIT.1479 and 1481."], "topic-7": ["pass", "city_ring.py changes an existing Tharbad wall edge only. The runtime guards against a second RingHouse. Bree approaches stay with MAPEDIT.1477."], "topic-8": ["pass", "Compared the original recess with kit-oldtower-shots/again.png and the landed 11527 pose. This Tharbad result leaves the five Bree comparisons open."], "fast_check": ["pass", "old-tower-1220.md gives both wall runs at 3482.2 m east. kit-verified-east.log puts the 14.45 m house between 8.775 and 23.225 m inside the 16 m plot."], "deep_check": ["pass", "kit-verified-east.log gives 67 checks without failures across neighbours and return. kit-oldtower-shots/again.png and landed 11527-player show the frontage intact."], "visual": ["pass", "Compared request with all three six-landed030/MAPEDIT.1515 views. New shuttered stone gable, no inward wall bend and clear paving to the crossing."], "regression": ["pass", "d3fd25179e passes the edge design via side_frames and SidePieces to pave_wall. RingHouses tests reject a detached neighbour and occupied plots. The endpoint assertion catches a broken join."]}}
closed: "2026-12-21"
---

# MAPEDIT.1515 — I'd add a house to the east andmake city wall straight

## Request and captured context

```json
{
  "context": {
    "current_room": "11527",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11527"
  },
  "created_at": "2026-12-19T23:54:20Z",
  "description": "I'd add a house to the east andmake city wall straight",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 216814,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 8.1,
      "looking_down_degrees": 45.1,
      "position": [
        3030.9,
        65.81,
        2547.26
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e1a4a897cbcc03b6f2b57e4447aeddc2",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -190
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -190,
          0
        ]
      },
      "key": "mume:11379534",
      "map_id": "11527",
      "mmapper_cell": [
        216,
        -191,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:54:25.844Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 8.1°, slightly east) from high above, tilted about 45° down. The context names room 11527, The Old Tower Street, as the viewed room, but its display position (216, -190) is far from the camera position, so I can't confirm which room is centred.

**What is drawn:**
- **Ground:** Grey-beige cobbled street covers most of the centre. Open olive-grey grass lies beyond the walls to the north and east.
- **Walls:** A crenellated pale stone city wall runs along the top (north) edge and ends in a round tower at the top right. A stone block with a low wall sits mid-right, east of the street.
- **Buildings:** Two dark slate-grey roofs sit upper right, with a small orange-brown roofed shed beside them. Brown hipped roofs appear at left, centre, lower right and bottom centre. The bottom-centre building has an orange wooden deck.
- **Courtyard:** A small walled courtyard in the centre holds a grey stone pillar or well.
- **Water:** Teal water lies at the bottom right and bottom centre, with boulders along the shore.
- **Bridge:** A plank bridge runs south from the centre-bottom over the water.
- **Figures:** Small dark figures at about the centre and near the bottom-centre deck. A pale figure sits at bottom right.

**What looks wrong against the request:**
- The city wall is not straight. The north wall steps and jogs near its left gate and corners, and the stone block on the right juts east out of the line. The request asks for a straight wall.
- The east side is open grass with no house yet. Stepped orange outlines lie on the grass to the east, which look like wireframe terraces or artifacts.

**Also seen:** A dark blue void strip runs across the top-right corner. A dark hole sits in the wall near the bottom centre. Brown outline bands on the right look like unfinished or broken pieces.

**Likely target:** Room 11527 (The Old Tower Street), about 60% sure. The wall and the open ground east of it are the likely pieces the request means.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The east frontage fits against a straight city wall with routes clear.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1515.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype d3fd25179e straightens the ring and fills the dry recess with a sealed house. Check 11527 and the quay after re-entry. Keep individual visual acceptance pending.

## Verification 2026-12-21: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1515/742aaa07a9e432c1fbb6f783cdb017a78aae4755b34b0b34cd93d0a80be3b4c0-2026-12-21-11527-player.png
- <keep>/finds/after-pictures/MAPEDIT.1515/f9797a2ff89bd84db8713e427a9cabfb0bd63c51f9d74be59f8b50c1bc4f4d8b-2026-12-21-11527-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1515/00b0f7c262c85fb9a5a812ba04d3809cac8a56f392f42cce4f538186f53f7ac2-2026-12-21-11527-overview.png

## Independent review 2026-12-21 · 3695962465 2026-12-21 · GPT-6 · 01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504

- ticket-1 pass · 11527-player and overview show a dark roof in the east recess and continuous straight battlements. The bridge approach remains open.
- topic-1 pass · kit-verified-east.log reports unchanged RingHouse bounds on return. city_ring.fit_ring_houses removes the redundant turn and retains the adjoining home. No interior in this sealed design.
- topic-2 pass · old-tower-1220.md measures a 4.97 m foundation over ground down to -4.62 m. side_kit_draw.ring_house samples the bed and extends to the wall. Broader bridge proof stays separate.
- topic-3 pass · RING_HOUSES selects only Tharbad. test_city_ring rejects a gate or occupied plot. Fornost and miniature replacement remain separate work.
- topic-4 pass · kit-verified-east.log gives the house base at 0.0 on both visits. The roof and base share the same transform. West Gate still needs MAPEDIT.1478.
- topic-5 pass · test_city_crowns requires no rooms or door parts. 11527-side-east shows the blind window. Real opening interaction remains with the door tickets.
- topic-6 pass · kit-oldtower-shots/quay.png shows a single stone gable. No interior to re-enter. Interior movement and filtering remain with MAPEDIT.1479 and 1481.
- topic-7 pass · city_ring.py changes an existing Tharbad wall edge only. The runtime guards against a second RingHouse. Bree approaches stay with MAPEDIT.1477.
- topic-8 pass · Compared the original recess with kit-oldtower-shots/again.png and the landed 11527 pose. This Tharbad result leaves the five Bree comparisons open.
- fast_check pass · old-tower-1220.md gives both wall runs at 3482.2 m east. kit-verified-east.log puts the 14.45 m house between 8.775 and 23.225 m inside the 16 m plot.
- deep_check pass · kit-verified-east.log gives 67 checks without failures across neighbours and return. kit-oldtower-shots/again.png and landed 11527-player show the frontage intact.
- visual pass · Compared request with all three six-landed030/MAPEDIT.1515 views. New shuttered stone gable, no inward wall bend and clear paving to the crossing.
- regression pass · d3fd25179e passes the edge design via side_frames and SidePieces to pave_wall. RingHouses tests reject a detached neighbour and occupied plots. The endpoint assertion catches a broken join.

## Acceptance 2026-12-21: done

The user's words (tools/accept.py, accepted-visuals.json):

> Do the same for all tickets you visually confirmed fixed
