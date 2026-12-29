---
id: "MAPEDIT.1639"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "02c0cbfa55d9a42ded003530d64cf18b"
requested_at: "2026-12-29T14:08:51Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In 117660 the rug does not flicker while the camera turns, and looks the same in a still picture"}
topic_plan: "self"
fast_check: "a test that no two upward sheets of the rug model lie closer than 0.002 of its length, red on today's file"
deep_check: "landing gate"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "House kit Rivendell"]
stage: "in-progress"
branch: "fix/rv-bree-rug-29"
worktree: "mume3d-rv-bree-rug-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-bree-rug-29", "branch": "fix/rv-bree-rug-29", "started": "2026-12-29T18:55:01Z"}
---

# MAPEDIT.1639 — the "teppich" flickers a bit when i move the mouse

## Request and captured context

```json
{
  "context": {
    "current_room": "117660",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117660"
  },
  "created_at": "2026-12-29T14:08:51Z",
  "description": "the \"teppich\" flickers a bit when i move the mouse",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 125842,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 172.8,
      "looking_down_degrees": 16.2,
      "position": [
        3476,
        4.25,
        1213
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "02c0cbfa55d9a42ded003530d64cf18b",
  "rooms": [
    {
      "authored": {
        "centre": [
          243.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          243,
          -111,
          0.58695650100708
        ]
      },
      "key": "mume:7892977",
      "map_id": "117660",
      "mmapper_cell": [
        243,
        -111,
        0
      ],
      "name": "Dainty Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:08:57.750Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside Dainty Home (map id 117660, the viewed and current room) at about 4 units high. It faces roughly south (heading 172.8°, slightly east of south) and tilts down about 16°, with a 72° field of view.

**What is drawn:**
- **Ground:** Warm brown wooden floorboards fill the lower half of the picture and run away from the camera.
- **Rug (the "teppich"):** A square, slightly raised panel with a darker wooden or bevelled border sits on the floor near the bottom-centre, a little ahead of and to the right of the camera. Its inner field has a faint diamond pattern. It is dark brown and grey-brown, not blue and gold.
- **Walls:** Pale tan plastered walls rise on the far side, which is the south side of the room, with dark timber beams and angled roof braces across the upper part.
- **Roof:** Sloped beamed ceiling at the top edge of the picture.
- **Overlays:** A dialog box near the centre reads "bug report: he "teppich" flickers a bit when i move the mouse". The minimap sits top right, and the status and chat panels fill the left and bottom.

**What looks wrong against the request:**
- The rug is the thing the request names. Its colour looks dark brown and grey instead of the rich blue and gold the room description promises for the carpets. It may be missing its texture or be using a fallback material.
- Its edges sit close to the floor plane, so the flicker the player reports is probably z-fighting between the rug and the floor (a guess).

**Also seen:** Nothing else looks broken. The walls and beams look intact, and no floating or sunken pieces are visible.

**Likely target:** Dainty Home, map id 117660. I am fairly sure (about 85%) that the rug object in this room is what the request refers to. The rug's exact object id is not in the context, so the flicker cause is only a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The default rug (`vis612_woven_rug_floor`, Woven_Rug_Floor.glb) has no two upward sheets closer than 0.002 of its length above one another anywhere on its surface; today 69 % of the surface has them under 0.001.
- It looks the same in a still picture: same outline, border and pattern.
- In 117660 the rug does not flicker while the camera turns.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1639.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Cause, measured on the model file: Woven_Rug_Floor.glb is a pile of about 5 sheets. Over 69 % of its surface the two topmost sheets lie less than 0.001 of its length apart (24 % under 0.0002), so the graphics card shows now one, now the other. Single_Carpet_Ornate.glb is clean (1 %). It is the default piece of the kind rug, so every room with a plain rug has the fault. That 117660 carries this model is read from the picture and the default, not yet from the baked room. Cure planned: take the hidden sheets out of the model, look unchanged. Script: storage/tmp/hardening/layers.py.

## Note 2026-12-29

Cure built, not in a branch yet: storage/tmp/hardening/rugbuild.py makes the rug anew as one sheet from the height and colour on top at every point (rugtop.py), 2176 triangles instead of 2988, same outline to 0.003, no point with a second sheet; rug-compare.png shows old above new, the pattern the same. The picture of the player shows this model. Next, after the landing of integration/bake-1229-1300 (it changes the props pack too): worktree mume3d-h1639, branch fix/1639-rug-one-sheet-1229; replace the file by rename (it is hard-linked into other checkouts), the test, import, model_stand_ins, store push of props, provenance --record, review, gate. No bake.
