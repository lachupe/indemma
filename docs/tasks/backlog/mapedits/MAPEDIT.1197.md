---
id: "MAPEDIT.1197"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "505b619ff335cddfab519cf67f1d766c"
requested_at: "2026-11-25T22:45:06Z"
landed: "982c0ce6798b 2026-12-21"
asked_user: "2026-12-24 982c0ce6798b ea419a82b83e3c3a the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1197 — hmmm, gravel! we missed this floor type

## Request and captured context

```json
{
  "context": {
    "current_room": "5939",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5939"
  },
  "created_at": "2026-11-25T22:45:06Z",
  "description": "hmmm, gravel! we missed this floor type",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "505b619ff335cddfab519cf67f1d766c",
  "rooms": [
    {
      "authored": {
        "centre": [
          343,
          -82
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
          343,
          -82,
          0.525652170181274
        ]
      },
      "key": "mume:5688594",
      "map_id": "5939",
      "mmapper_cell": [
        343,
        -82,
        0
      ],
      "name": "A Gravel-bedded Creek"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:45:12.225Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): block B9 (ground and rock materials from the words: no gravel floor for a creek bed). Not coded here; left open for the Caves session.

## Handoff / resume

Updated: 2026-12-18 CET (Unfinished topics, handed over)
Commit: landed on main 034d6ad8f0 (gravel floors and creek beds from the words), in release bake bake1218b (b8e0ca24d7)
Implemented: gravel and sand beds from the room words; notes <storage>/topics/gravel-notes.md
Validation: the landing gate; review <storage>/reviews/claude/mapedit-1197-gravel.md
Next action: a picture of 5939 "A Gravel-bedded Creek" (gravel bed through the water), then visual acceptance
Blockers / unverified: review nits as follow-ups: the sand/gravel bed pair is decided twice in Python (room_floors.py BEDS, readings_materials.py BED_GROUND), make one owner; mume:5958209 lost its voted flagstones; two sand beds come only from "silt" (mume:3637593, mume:971771)

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 5939-close/-play-north/-play-south show 'A Gravel-bedded Creek' as a small dark, opaque pond in bare dirt; no gravel bed is visible through the water or along its edges, and it reads as a pool, not a creek.

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1197/5939-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1197/5939-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1197/5939-overview.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1197/5939-close.png

## 2026-12-21 gravel visibility

The previous picture failed. The shipped room_floors record already has gravel for 5939. The shared terrain shader faded small grey stones under the water tint and always drew mud at the river bank. Pushed fix/gravel-bed-1197 @ e69e03551b. Wet gravel now has larger stones, varied mineral colours, less tint and a transition onto the bank. The dry road, sand, water margin and wading rules stay unchanged. No room override. Revert this commit to undo the presentation change.

DeepSeek static review prompted coverage of underwater floors and shallow banks. git diff --check clean. The added ground_field_smoke check verifies the creek shape and shader inputs only. General test freeze 970393ee1b5e. After clearance reconcile the shared shader against the package, run ground_field_smoke and room_materials_smoke, check compilation and compare 5939 close and play north/south for a visible gravel run through clear water, wet stones along the bank, unchanged wading and no seam. Compare sand, an unnamed pool and a dry gravel street. Needs fresh review and visual verification before closure.

## 2026-12-21 world water follow-up

Main 64ebbee49b failed the visual check. See <storage>/ticket-shots/gravel1197-1221/MAPEDIT.1197/5939-close.png and the play views there. The room shader has the gravel input but a dark water surface covers the bed. The world reach renderer has its own water mesh and had no floor input. The follow-up reads the same baked floor for surface water and uses the spare second UV channel to carry gravel coverage, leaving marshes and the sea alone. Check the creek through the normal camera before accepting.

## 2026-12-21 follow-up verification

The water shore and ground field checks passed (18 + 40). In <storage>/ticket-shots/gravel2-1221/MAPEDIT.1197/ the close view now shows gravel, too pale and regularly spaced, and play north loses its colour. These intermediate pictures are not acceptance evidence for the final tip. The static check also found that the water stones moved with the map window. fix/visible-gravel-1197 @ 0fa5a4683c anchors them, varies the spacing and retains the bed colour at play distance without double encoding it. Final quick gate and handover check passed. Await visual verification of the final tip after release GPU clearance (6228b7a5a362). Compare the four views and check for seams and swimming texture before acceptance.

## 2026-12-21 matched views

Final 0fa5a4683c captured 4/4 in <storage>/ticket-shots/gravel3-1221/MAPEDIT.1197. Red, brown and gold stones read in 5939-close and both play directions. At overview distance the bed blends into the water. The rectangular ground gap near the building in play-south predates the gravel change and was reported to the coordinator. A static view cannot confirm stability while moving. The coordinator confirmed the post-bake runtime package (8e63c9dc61c0). Verify on main after integration.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
