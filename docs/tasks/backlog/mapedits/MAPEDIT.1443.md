---
id: "MAPEDIT.1443"
kind: "mapedit"
status: "blocked"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "6928fd24ea0324775a3d7314e8264f82"
requested_at: "2026-12-11T12:22:35Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "ae5f7405-44c0-444e-b28c-6fa769a59d32", "mapedit-1443"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24: 'assign them to yourself'); not started unless a branch is named"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T21:47:57Z"}
---

# MAPEDIT.1443 — also, this whole look is wrong. Houses? Roofs? river right to the west?

## Request and captured context

```json
{
  "context": {
    "current_room": "5622",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5622"
  },
  "created_at": "2026-12-11T12:22:35Z",
  "description": "also, this whole look is wrong. Houses? Roofs? river right to the west?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 23210,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 274.5,
      "looking_down_degrees": 26.9,
      "position": [
        4970.91,
        54.97,
        533.38
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "6928fd24ea0324775a3d7314e8264f82",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -68
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -68,
          0
        ]
      },
      "key": "mume:11107817",
      "map_id": "5622",
      "mmapper_cell": [
        330,
        -68,
        0
      ],
      "name": "Dark Hallway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:10:55.302Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks west (heading 274.5°, so almost due west with a slight tilt toward north), tilted about 27° downward with a 40° field of view. It stands well above the scene. The viewed room is Dark Hallway (map 5622), which the yellow "D" label in the centre probably marks. The camera position (x 4970) is far from the room's display position (x 330), so the camera may be in a different frame or far off.

2. **What is drawn:**
   - **Ground:** Flat olive-green terrain, darker and shadowed toward the upper left. A large black shadow or unlit void covers the middle-left and runs along the right edge.
   - **Centre (viewed area):** A low stone wall with a raised, dim section and a small yellow-lit arch or gap at its left end. The "D" label sits on the wall line.
   - **Buildings:** Grey-brick and stone structures with brown, steeply pitched roofs. Left, a low house with a roof and a small door. Centre-right, two tall roofed blocks. Far right, a lower wall with a cobbled flat top. In front (south), a walled courtyard with a cobbled floor and two dark window or door openings.
   - **Props and terrain:** A grey boulder and a brown earth mound at the upper left. Far back, a walled garden or yard with grey flagstones, low fences and hedges.
   - **Water:** None visible.

3. **What looks wrong against the request:**
   - The request asks about a river to the west. No water appears anywhere. The west (left) side shows only dark ground, a boulder and a mound. The dark patch there could be a shadow or missing ground, but it is not water.
   - The request says "Houses? Roofs?" The roofs look like large brown pitched shapes sitting on wall tops, possibly too large or misaligned for the walls below.
   - Also seen: the black void across the middle and along the right edge (missing ground or unlit tiles); the courtyard and terrace floors look detached from the surrounding ground.

4. **Likely target:** Dark Hallway (5622), the viewed and current room, with the wall and "D" label at its centre. Confidence is moderate for the room and low for the specific roof or river issue, because the picture is dark and the camera position does not clearly match the room.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1443.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 5622, 2026-12-11: "also, this whole look is wrong. Houses? Roofs? river right to the west?" The hand floor of 5622 is lost by FIX.1348, which may be part of the wrong look. The rest needs a picture that names what is drawn. Whether the river belongs there may be a question to the user.

## Session 2026-12-23

Looked west from the temple towards the fort. Houses/roofs: since fixed (24d2ebd8d5, MAPEDIT.1462; today's temple buildings are stone with domes), not seen in a picture. River: still missing; the fort's frame land (frame_land.bin) has no water body although 5567, 5585 and 5636 state the Mitheithel west and below. Needs House kit: a hand-stated river on a frame side in bake/side_pieces/frame_land.py. No commit. Views: 5622 and 5579 looking west.

## Status 2026-12-23

Looked into today; it waits on House kit: the river cut in frame_land.py.
