---
id: "MAPEDIT.1366"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c7fd6464a614b680e9bc6a14ae0091b5"
requested_at: "2026-12-06T17:42:51Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "01aa548c1391d2df467815753897f3f2c7097e162d5fea75bed1444f7aae9478", "cameras": ["8343|6977.16:98.55:375.41:356.8:60"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-player.png", "<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-down.png", "<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: both asks - the Animal Pen (thatched hut and stone-walled pen, room 8343) is placed a quarter cell further west/left, farther off the cliff drop on its east side, with flat snowy ground now between the pen and the brink (8343-player, 8343-close, 8343-overview)."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1366 — this small room should be placed a bit more to the west or left. It is almost on the brink of fallin

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-12-06T17:42:51Z",
  "description": "this small room should be placed a bit more to the west or left. It is almost on the brink of falling down otherwise",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 220502,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.8,
      "looking_down_degrees": 60,
      "position": [
        6977.16,
        98.55,
        375.41
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "c7fd6464a614b680e9bc6a14ae0091b5",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -57.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.3899459838867
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-06T17:42:58.139Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 357°) from above, tilted 60° down, at a height of about 98.5. The viewed room is Animal Pen (map id 8343), which is the only captured room. The small thatched hut in the upper-left quarter is the most likely candidate for it (a guess).

**What is drawn:**
- **Hut (centre-left, upper-left of the frame):** a small wooden building with a thatched roof, log corner posts and a plank base. Its east (right) edge sits on the edge of a dark gap and a near-black square. Its base appears to rest on a pale grey ground tile.
- **Ground:** pale grey and beige stony terrain. Patches of lighter grey and dark shadow surround the hut.
- **North-west of hut:** a low dry-stone wall and a fallen log.
- **South and south-west of hut:** dense olive-green bushes and trees.
- **East of the view:** a rocky ravine or cliff face running diagonally from top-centre to bottom-right, with a brown dirt path and boulders.
- **Centre:** a small wooden fence or post and a small figure marker, both near the bottom of the hut's footprint.
- **Overlays:** a thin orange line running from near the hut's east side down toward the bottom edge, and several small arrows (up and down) standing in the terrain on the right side. These read as exit or stair markers.

**What looks wrong against the request:**
- The request says the small room should move a bit west/left. The hut's east edge overhangs the dark gap and appears to sit at the brink of the drop, which matches the complaint. Shifting the hut to the west (left in the view) would take it off that edge.
- The display position (x 462, y -57, z 13.4) differs slightly from the map cell (462, -60, 0). This is a small offset, and it is not clearly the cause.

**Also seen:**
- The dark square beside the hut's east wall and the dark gap beneath it look like a hole or unfilled ground.
- The arrows standing on the terrain are exit markers.

**Likely target:** Animal Pen (8343), with moderate confidence. The hut is the only small structure near the edge of the drop.

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1366.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Spec ready 2026-12-21 (mapedit/1221-animal-pen)

SPEC READY, not applied. Animal Pen 8343, End of the Path 8344 and the hut's way in (space:inside-the-hut) go 0.25 cell west together; the hut blocks the pen alone, and the gate and the hut's door keep meeting (MAPEDIT.91, 793, 876 kept). Sizes and storeys unchanged. Baked land before: floor 61.5 falling to 42.6 at the pen's east edge. Spec: tools/place_by_hand/mapedit_20261221_animal_pen.json, needs --force (takes lines of mapedit91-animal-pen and hand-20261116-hut-rocky-path). Undo: drop its 8343, 8344 and hut lines together. To prove: the floor where 8343/8344 share the hut's cell (461,-57). Visual acceptance: pending.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-player.png
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-down.png
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1366/2026-12-24-8343-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
