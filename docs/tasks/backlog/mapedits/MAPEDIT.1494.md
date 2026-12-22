---
id: "MAPEDIT.1494"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b86884611a9deb4bdfe8083baf815185"
requested_at: "2026-12-19T23:43:12Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Trace the visible model to its owner independently of the town socket and verify both directions."
deep_check: "Revisit 117063 at the reported camera and from adjacent rooms after exit and return. The road east of Bree has no unexplained hut obstructing it. Identify its source first and retain any real entrance at the correct location."
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "3695962465 2026-12-21"
visual_proof: {"landed": "3695962465 2026-12-21", "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1494/99f7dabdeb982544d9859d8803d9cacff74d7eb4b2973430da60966b9cba369e-2026-12-21-117063-player.png", "<keep>/finds/after-pictures/MAPEDIT.1494/ada1b1dbdda89a1471d8bfcd869a1e852b8816b5ff9b4b308b427bc840f20de6-2026-12-21-117063-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1494/555f0abbdc486d1df31e0d385b386c07ef5068a55ec55133672c0d66eab7152c-2026-12-21-117063-overview.png"], "scope": "27882a3963e74e789853bd67b8baeaadc58b23ea9b5782f40f85e37919d4f3ff", "condition": "Check every requested change in the reported room and inspect the whole room", "head": "982c0ce6798b76891ff43dcb8c4f2e98066778dc", "reason": "yes: 117063-player shows the wagon ruts continuing east from Bree through the exact spot occupied by the thatched hut in the request. Side-east and overview show the open road continuing between the bank and trees."}
review: {"reviewer": "01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504", "model": "GPT-6", "day": "2026-12-21", "scope": "5382197522d0cb31fd0bad4149c23985ddfcbc353718f34c153a09e0db9c49cb", "topic": {"topic-1": "Inspect the final placed building across entry, cutaway, exit and return. Every occupied wall interval has one owner. The visible faces keep their own scale and materials. A retaining face cannot cover the inhabited side.", "topic-2": "Terrain supports the full footprint and meets thresholds in the active instance. Bridge ends meet their roads while the span stays clear. Check real slopes and intentional level changes.", "topic-3": "Preserve the Fornost entrance, existing routes, non-house structures and all unproved miniature sites. Keep the original representation until a whole replacement fits. The December 20 hold below scoped the first review. The user later authorised the release fixes merged at a6577f6e0f. The newer grade, miniature and family changes still await their own proof. The earlier hold and lab sequence remain historical context.", "topic-4": "Establish a single floor datum for terrain, door, building and roof. Check placed vertices at street level on flat and rising plots, including adjacent rooms at different heights. The West Gate view must show the ground storey.", "topic-5": "Each occupied wall stretch owns one structure, both finishes and the same real openings (ADRs 0234, 0402 and 0403). On entry only visibility changes. The jamb, leaf, sill, foundation and ground stay put. Closed, open, secret and shared ways keep their interaction and clearance. Leave squeezed plots, walkable roofs and special models intact.", "topic-6": "Treat the interior finish separately from terrain overlap. Check material scale and filtering from the doorway and in cutaway, then move the camera and re-enter from cache. No doubled surfaces or flashes.", "topic-7": "One town representation occupies its accepted socket. Verify each approach, land contact, visibility and return before retiring the prior representation. A second icon on the road fails even if the new houses look correct.", "topic-8": "Keep the five reports below independently verifiable. Evidence comes from the affected prototype and the corrected build at matched cameras. A pass on main without the prototype cannot clear them. ### Bree triage order, 2026-12-20 1. MAPEDIT.1478, buried West Gate buildings. Trace the floor through export, layout and rendering first. 2. MAPEDIT.1480, moving interior walls, and MAPEDIT.1481, street flicker. Isolate geometry owners before changing texture work. 3. MAPEDIT.1479, pixelated interior finish. Compare like materials on the two faces after placement is stable. 4. MAPEDIT.1477, duplicate town. Use the existing special-place socket, with the old composition removed in the same change. The automatic single-house fixture also needs an opening audit before release. At 5e6605efd0 the Bree export includes 28 automatic singles. Of these, 16 have their only cardinal exit to an open room on a different side from the fixed south door, six have a south exit and six need separate investigation. Check offsets even when the direction matches. ### Prototype boundary, 2026-12-20 Historical request. See the later release boundary under [topic acceptance](#topic-acceptance). The user in the House Kit chat asked to fix Bree in this order, \u201cFirst the sinking houses, then the walls and doors. Keep it all on the prototype branch until I have checked it again.\u201d The user also said \u201cI am actually almost happy with how fornost looks from the outside, i.e with the entrance. May be do not change that\u201d. Preserve the current Fornost outside view and entrance. Check that shared code leaves that path unchanged. No city rollout or landing."}, "checks": {"ticket-1": ["pass", "117063-player and side-east show both ruts continuing where the thatch blocked them. found.json:2614 assigns the hut to 118007 north of 118003."], "topic-1": ["pass", "bree-joins1/hut.png shows one intact thatched exterior. LidPlacement moves the whole model. Interior wall ownership remains with FEAT.633."], "topic-2": ["pass", "bree-joins1/hut.png shows the doorway at the clearing. lid_transform retains Placement.building_base height. Slopes and bridge checks remain with the terrain track."], "topic-3": ["pass", "a66c64e80e keeps named assets and the active-frame guard. The original model remains at its real entrance. Fornost and other replacement trials stay open."], "topic-4": ["pass", "lid_placement.gd applies a horizontal offset after building_base and scales uniformly. West Gate street heights belong to MAPEDIT.1478."], "topic-5": ["pass", "found.json:2614 retains the north portal. No opening or interaction is added on the road. Shared wall checks stay with MAPEDIT.1480."], "topic-6": ["pass", "bree-joins1/hut.png retains the thatch and timber. Interior finish and movement still require MAPEDIT.1479 and MAPEDIT.1481."], "topic-7": ["pass", "117063-overview shows a single Bree icon and clear road. This resolves the separate hut only. Both town approaches still require MAPEDIT.1477."], "topic-8": ["pass", "Compared the original oversized hut to bree-joins1/road.png and the landed player view. MAPEDIT.1477 through 1481 retain separate prototype comparisons."], "fast_check": ["pass", "data/overlays/readings_instances.json:17355 pairs 118003 north with 118007 south. found.json:1399 gives the 0.4375 plot. Bree owns a separate socket."], "deep_check": ["pass", "MAPEDIT.1494 processing records the offline trip and return. bree-joins1/road.png and hut.png show both sites. The later landed 117063 pose remains clear."], "visual": ["pass", "Compared request to all three six-landed030/MAPEDIT.1494 images. Clear road past the bank and trees, town still visible to the west."], "regression": ["pass", "a66c64e80e feeds window_roofs and local_space_root through lid_transform. named_house_lid_smoke checks a moved fractional centre and uniform scale, catching the old cell placement."]}}
closed: "2026-12-21"
---

# MAPEDIT.1494 — Where the hell this hut to the east comes from??

## Request and captured context

```json
{
  "context": {
    "current_room": "117063",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117063"
  },
  "created_at": "2026-12-19T23:43:12Z",
  "description": "Where the hell this hut to the east comes from??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 244458,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.9,
      "looking_down_degrees": 43.4,
      "position": [
        3007.53,
        32.88,
        716.54
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "b86884611a9deb4bdfe8083baf815185",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -78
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
          214,
          -78,
          1.08228600025177
        ]
      },
      "key": "mume:15286448",
      "map_id": "117063",
      "mmapper_cell": [
        214,
        -78,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:43:18.671Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 6.9°), tilted about 43° down, at a height of about 33 units. The viewed and current room is Old East Road (map id 117063). The player stands on the dirt road in the middle of the picture, where a cyan ring marks the figure's spot. The camera position (3007, 716) does not match the room's display position (214, -78), so the frames may differ and I cannot place the view precisely.

**What is drawn:**
- **Ground:** Mostly green-brown grass with a pale dirt track running east-west across the lower middle. A wider grey-brown dirt area lies to the north-east.
- **Hut (east, right of view):** A thatched log building with a stone chimney, a sagging thatch roof, log walls, a wooden door and window openings, and a dark shadowed interior. It is a full 3D model and sits east of the road, not on a map wall.
- **Stone wall:** A low grey stone wall runs east from behind the hut toward the right edge.
- **Bree (west, left of view):** Several timber-and-thatch buildings with a "Bree" label on the left.
- **North (far):** Small fenced plots, a wooden gate frame on the path, bushes and trees, and a small hut far north-west.
- **South (near):** Bushes and trees, a short wooden fence or gate, a dark round pit, and grey rocks.
- **Figure:** A dark cloaked figure stands on the road in the centre.

**What looks wrong against the request:** The request asks where the hut to the east comes from. The hut appears as a standalone model east of the road, with no matching wall or room boundary in the captured data. Nothing in the picture shows the room's own walls or exits.

**Also seen:** The grey stone wall ends abruptly at the right edge. Small wooden gate frames stand on the road and in the north fields, possibly floating over the ground. A dark circular pit lies south-east of the road.

**Likely target:** The only captured room is Old East Road (117063). The hut most likely belongs to a neighbouring area outside this room, not to 117063 itself. I am moderately confident about this, since only one room was captured and the hut lies outside the road's footprint. I cannot identify the source room from the data given.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The road east of Bree has no unexplained hut obstructing it. Identify its source first and retain any real entrance at the correct location.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The model belongs to the lumberjack’s hut 118007 through 118003 north. a66c64e80e moves its centre from (3024, 688) to the room at (3056, 699.5) and applies uniform scale 0.4375. Verified on the road, at the hut and on return. Visual check pending.

2026-12-20 local prototype. See storage/bree-joins1/road.png and hut.png. The old road is clear and the hut stands on the smaller moved plot. An offline visit and return reached the hut.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1494.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype a66c64e80e binds the model to its realised room. Inspect the east road and original site. Keep individual visual acceptance pending.

## Verification 2026-12-21: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1494/99f7dabdeb982544d9859d8803d9cacff74d7eb4b2973430da60966b9cba369e-2026-12-21-117063-player.png
- <keep>/finds/after-pictures/MAPEDIT.1494/ada1b1dbdda89a1471d8bfcd869a1e852b8816b5ff9b4b308b427bc840f20de6-2026-12-21-117063-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1494/555f0abbdc486d1df31e0d385b386c07ef5068a55ec55133672c0d66eab7152c-2026-12-21-117063-overview.png

## Independent review 2026-12-21 · 3695962465 2026-12-21 · GPT-6 · 01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504

- ticket-1 pass · 117063-player and side-east show both ruts continuing where the thatch blocked them. found.json:2614 assigns the hut to 118007 north of 118003.
- topic-1 pass · bree-joins1/hut.png shows one intact thatched exterior. LidPlacement moves the whole model. Interior wall ownership remains with FEAT.633.
- topic-2 pass · bree-joins1/hut.png shows the doorway at the clearing. lid_transform retains Placement.building_base height. Slopes and bridge checks remain with the terrain track.
- topic-3 pass · a66c64e80e keeps named assets and the active-frame guard. The original model remains at its real entrance. Fornost and other replacement trials stay open.
- topic-4 pass · lid_placement.gd applies a horizontal offset after building_base and scales uniformly. West Gate street heights belong to MAPEDIT.1478.
- topic-5 pass · found.json:2614 retains the north portal. No opening or interaction is added on the road. Shared wall checks stay with MAPEDIT.1480.
- topic-6 pass · bree-joins1/hut.png retains the thatch and timber. Interior finish and movement still require MAPEDIT.1479 and MAPEDIT.1481.
- topic-7 pass · 117063-overview shows a single Bree icon and clear road. This resolves the separate hut only. Both town approaches still require MAPEDIT.1477.
- topic-8 pass · Compared the original oversized hut to bree-joins1/road.png and the landed player view. MAPEDIT.1477 through 1481 retain separate prototype comparisons.
- fast_check pass · data/overlays/readings_instances.json:17355 pairs 118003 north with 118007 south. found.json:1399 gives the 0.4375 plot. Bree owns a separate socket.
- deep_check pass · MAPEDIT.1494 processing records the offline trip and return. bree-joins1/road.png and hut.png show both sites. The later landed 117063 pose remains clear.
- visual pass · Compared request to all three six-landed030/MAPEDIT.1494 images. Clear road past the bank and trees, town still visible to the west.
- regression pass · a66c64e80e feeds window_roofs and local_space_root through lid_transform. named_house_lid_smoke checks a moved fractional centre and uniform scale, catching the old cell placement.

## Acceptance 2026-12-21: done

The user's words (tools/accept.py, accepted-visuals.json):

> Do the same for all tickets you visually confirmed fixed
