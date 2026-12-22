---
id: "MAPEDIT.1499"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab7b4ee35d2ce87184fb438fee415364"
requested_at: "2026-12-19T23:47:39Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare hinge and opening coordinates within the hallway frame."
deep_check: "Revisit 102536 at the reported camera and from adjacent rooms after exit and return. The north door fits its opening and clears the way."
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "3695962465 2026-12-21"
visual_proof: {"landed": "3695962465 2026-12-21", "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1499/0074e4c42fec712043ead1b270e6a7576bd4bc62ee264ccec9f0c9c9b10ed6e1-2026-12-21-102536-player.png", "<keep>/finds/after-pictures/MAPEDIT.1499/4c45d1dba13cfd038b3b0d0902e7406d011cf381c1e788468b4093a31221559a-2026-12-21-102536-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1499/ea38ce4bb4d86a6b74c74a79ef02e0de81634e5a44dc56cdc11078995b12be0d-2026-12-21-102536-overview.png"], "scope": "92b8398d2f112ad3bc5d73368b9b0e806ac886a2a8ace98373e8034956ac8801", "condition": "Check every requested change in the reported room and inspect the whole room", "head": "982c0ce6798b76891ff43dcb8c4f2e98066778dc", "reason": "yes: 102536-player and side-north show the wooden door fitted into the left arch of the north wall, level with the floor. The projecting door leaf formerly in front of the central pier is gone. The approach between tables and the other doorways stays clear."}
review: {"reviewer": "01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504", "model": "GPT-6", "day": "2026-12-21", "scope": "0c24147ff6924ccbb52119d412590f20b1e1a1bc0c7fd1d25b948d3ce16e7bc9", "topic": {"topic-1": "Inspect the final placed building across entry, cutaway, exit and return. Every occupied wall interval has one owner. The visible faces keep their own scale and materials. A retaining face cannot cover the inhabited side.", "topic-2": "Terrain supports the full footprint and meets thresholds in the active instance. Bridge ends meet their roads while the span stays clear. Check real slopes and intentional level changes.", "topic-3": "Preserve the Fornost entrance, existing routes, non-house structures and all unproved miniature sites. Keep the original representation until a whole replacement fits. The December 20 hold below scoped the first review. The user later authorised the release fixes merged at a6577f6e0f. The newer grade, miniature and family changes still await their own proof. The earlier hold and lab sequence remain historical context.", "topic-4": "Establish a single floor datum for terrain, door, building and roof. Check placed vertices at street level on flat and rising plots, including adjacent rooms at different heights. The West Gate view must show the ground storey.", "topic-5": "Each occupied wall stretch owns one structure, both finishes and the same real openings (ADRs 0234, 0402 and 0403). On entry only visibility changes. The jamb, leaf, sill, foundation and ground stay put. Closed, open, secret and shared ways keep their interaction and clearance. Leave squeezed plots, walkable roofs and special models intact.", "topic-6": "Treat the interior finish separately from terrain overlap. Check material scale and filtering from the doorway and in cutaway, then move the camera and re-enter from cache. No doubled surfaces or flashes.", "topic-7": "One town representation occupies its accepted socket. Verify each approach, land contact, visibility and return before retiring the prior representation. A second icon on the road fails even if the new houses look correct.", "topic-8": "Keep the five reports below independently verifiable. Evidence comes from the affected prototype and the corrected build at matched cameras. A pass on main without the prototype cannot clear them. ### Bree triage order, 2026-12-20 1. MAPEDIT.1478, buried West Gate buildings. Trace the floor through export, layout and rendering first. 2. MAPEDIT.1480, moving interior walls, and MAPEDIT.1481, street flicker. Isolate geometry owners before changing texture work. 3. MAPEDIT.1479, pixelated interior finish. Compare like materials on the two faces after placement is stable. 4. MAPEDIT.1477, duplicate town. Use the existing special-place socket, with the old composition removed in the same change. The automatic single-house fixture also needs an opening audit before release. At 5e6605efd0 the Bree export includes 28 automatic singles. Of these, 16 have their only cardinal exit to an open room on a different side from the fixed south door, six have a south exit and six need separate investigation. Check offsets even when the direction matches. ### Prototype boundary, 2026-12-20 Historical request. See the later release boundary under [topic acceptance](#topic-acceptance). The user in the House Kit chat asked to fix Bree in this order, \u201cFirst the sinking houses, then the walls and doors. Keep it all on the prototype branch until I have checked it again.\u201d The user also said \u201cI am actually almost happy with how fornost looks from the outside, i.e with the entrance. May be do not change that\u201d. Preserve the current Fornost outside view and entrance. Check that shared code leaves that path unchanged. No city rollout or landing."}, "checks": {"ticket-1": ["pass", "102536-side-north shows one leaf seated inside the left arch. kit-north1499.log measures zero open passage hits."], "topic-1": ["pass", "kit-north1499.log reports one owner and one leaf before and after the crossing. 102536-player shows the arch continuous with the cutaway wall. Wider wall audit remains with FEAT.633."], "topic-2": ["pass", "102536-side-north shows a flush sill on cobbles. d105efdcd4 alters only lateral alignment. Bridge and slope proof remain separate."], "topic-3": ["pass", "way_sides.shared_frontage requires opposed matching frames and storeys and excludes portals. East door control in kit-north1499.log also clears. Exterior miniature trials remain open."], "topic-4": ["pass", "102536-side-north shows the door meeting the floor. shared_frontage changes the along-wall coordinate only. West Gate still needs MAPEDIT.1478."], "topic-5": ["pass", "kit-north1499.log records 39 closed hits, zero open, zero open on return and 39 reclosed with one owner. Secret and special ways remain separate coverage."], "topic-6": ["pass", "102536-player and side-north show continuous stone courses around the jamb. Material motion and cache checks remain with MAPEDIT.1479 and 1481."], "topic-7": ["pass", "kit-north1499.log places both faces in space:a-long-hallway. No town socket involved. MAPEDIT.1477 still needs both approaches."], "topic-8": ["pass", "Compared the projecting leaf in the request with the landed inset leaf and prototype passage probe. No decision on MAPEDIT.1477 through 1481."], "fast_check": ["pass", "615edf25a1 check_gate_fit compares way and hinge to the independent kit opening within 0.03 m. kit-north1499.log identifies a kit leaf and records 361 checks without failure."], "deep_check": ["pass", "kit-north1499.log crosses to 102538 and returns with 13 prop bounds checked on both swings. The landed 102536-player pose shows clear access."], "visual": ["pass", "Compared request and all three six-landed030/MAPEDIT.1499 views. Clear centre between tables, hearth and other doors. No detached leaf at the pier."], "regression": ["pass", "d105efdcd4 centres paired fractional windows consumed by WayObject.window_transform. FractionalDoors tests the shared centre. The probe checks the actual jamb independently so a misplaced leaf and window cannot mask each other."]}}
closed: "2026-12-21"
---

# MAPEDIT.1499 — The door north is sitting at the wrong place

## Request and captured context

```json
{
  "context": {
    "current_room": "102536",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102536"
  },
  "created_at": "2026-12-19T23:47:39Z",
  "description": "The door north is sitting at the wrong place",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 246178,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 8.7,
      "looking_down_degrees": 58.5,
      "position": [
        3005.47,
        28.04,
        -258.46
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "ab7b4ee35d2ce87184fb438fee415364",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -18
        ],
        "frame": "space:a-long-hallway",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-long-hallway",
        "position": [
          214,
          -18,
          0
        ]
      },
      "key": "mume:13148958",
      "map_id": "102536",
      "mmapper_cell": [
        214,
        -18,
        0
      ],
      "name": "A Comfortable Living Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:47:45.596Z"
  }
}
```

## What the picture shows

**View**

The camera sits high (y≈28) over the east side of the map, looking almost straight north (heading 8.7°, slightly east of north) and tilted down about 58.5°. The viewed and current room is 102536, "A Comfortable Living Room," the only captured room. The cyan ring on the floor near the centre-left marks the player's position.

**What is drawn**

- **Floor:** Large tan-grey cobblestone floor filling the centre and lower half, with a warm lamp-lit glow in the middle. A paler sandy floor patch sits in the north-centre area.
- **North side (far, top of view):** A stone wall running roughly east-west, with an arch opening near the centre-left and a second arch further right. A dark grate or pit sits in the room beyond it.
- **North-east (far right):** A lit brazier or chest with an orange glow stands against the north wall. Two dark chests or crates sit beyond the east wall.
- **East side (right):** A stone wall running diagonally toward the bottom right, with an orange wooden door near the lower right. A sack or barrel lies near the south-east corner.
- **West side (left):** A stone wall with an orange door-like frame at the lower left, and a dark arched opening further left.
- **Outside, top right:** Murky green-grey ground with scattered plants, presumably outside the room.

**What looks wrong**

- **North door:** The orange free-standing wooden door near the centre-left (about x 780, y 370–500) stands on the floor a short distance in front of the north wall. It should sit in the north wall line, roughly where the wall meets the arch at the centre. This is the most likely cause of the request.

**Also seen**

- The north wall has a gap and an arch right beside the displaced door, which may be part of the misalignment.
- The south and south-west edges run off the picture, so their state is unknown.

**Likely target**

Room 102536 "A Comfortable Living Room," its north exit door. Confidence: high for the room; high that the displaced door is the north door, since it is the only door standing off a wall.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The north door fits its opening and clears the way.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1499.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype door measurements in kit-north1499 cover five trips and 361 checks. Inspect the actual opening at 102536. Keep individual visual acceptance pending.

## Verification 2026-12-21: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1499/0074e4c42fec712043ead1b270e6a7576bd4bc62ee264ccec9f0c9c9b10ed6e1-2026-12-21-102536-player.png
- <keep>/finds/after-pictures/MAPEDIT.1499/4c45d1dba13cfd038b3b0d0902e7406d011cf381c1e788468b4093a31221559a-2026-12-21-102536-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1499/ea38ce4bb4d86a6b74c74a79ef02e0de81634e5a44dc56cdc11078995b12be0d-2026-12-21-102536-overview.png

## Independent review 2026-12-21 · 3695962465 2026-12-21 · GPT-6 · 01a297f0-bf3b-7bd2-bfce-0ea3f4e3b504

- ticket-1 pass · 102536-side-north shows one leaf seated inside the left arch. kit-north1499.log measures zero open passage hits.
- topic-1 pass · kit-north1499.log reports one owner and one leaf before and after the crossing. 102536-player shows the arch continuous with the cutaway wall. Wider wall audit remains with FEAT.633.
- topic-2 pass · 102536-side-north shows a flush sill on cobbles. d105efdcd4 alters only lateral alignment. Bridge and slope proof remain separate.
- topic-3 pass · way_sides.shared_frontage requires opposed matching frames and storeys and excludes portals. East door control in kit-north1499.log also clears. Exterior miniature trials remain open.
- topic-4 pass · 102536-side-north shows the door meeting the floor. shared_frontage changes the along-wall coordinate only. West Gate still needs MAPEDIT.1478.
- topic-5 pass · kit-north1499.log records 39 closed hits, zero open, zero open on return and 39 reclosed with one owner. Secret and special ways remain separate coverage.
- topic-6 pass · 102536-player and side-north show continuous stone courses around the jamb. Material motion and cache checks remain with MAPEDIT.1479 and 1481.
- topic-7 pass · kit-north1499.log places both faces in space:a-long-hallway. No town socket involved. MAPEDIT.1477 still needs both approaches.
- topic-8 pass · Compared the projecting leaf in the request with the landed inset leaf and prototype passage probe. No decision on MAPEDIT.1477 through 1481.
- fast_check pass · 615edf25a1 check_gate_fit compares way and hinge to the independent kit opening within 0.03 m. kit-north1499.log identifies a kit leaf and records 361 checks without failure.
- deep_check pass · kit-north1499.log crosses to 102538 and returns with 13 prop bounds checked on both swings. The landed 102536-player pose shows clear access.
- visual pass · Compared request and all three six-landed030/MAPEDIT.1499 views. Clear centre between tables, hearth and other doors. No detached leaf at the pier.
- regression pass · d105efdcd4 centres paired fractional windows consumed by WayObject.window_transform. FractionalDoors tests the shared centre. The probe checks the actual jamb independently so a misplaced leaf and window cannot mask each other.

## Acceptance 2026-12-21: done

The user's words (tools/accept.py, accepted-visuals.json):

> Do the same for all tickets you visually confirmed fixed
