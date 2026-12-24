---
id: "MAPEDIT.1419"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "febc9b87dcc72e76dd62840b2a0ab7a8"
requested_at: "2026-12-09T23:25:36Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "1074882dbd37fb3d0effda90d5ce9367dd01ede6870a1628273a8b96f3b4cc4c", "cameras": ["1021|692.86:27.67:582.73:349.3:42.7"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-player.png", "<keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: Old Ruins 1020 north of Plains 1021 now has a tall open doorway in the wall facing 1021, with the ground and sky seen through it, and the ruin is open, not the sealed cottage of the request picture (1021-side-north, 1021-close, 1021-player)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1419 — no exit north. its fully sealed. Who intalled who model

## Request and captured context

```json
{
  "context": {
    "current_room": "1021",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1021"
  },
  "created_at": "2026-12-09T23:25:36Z",
  "description": "no exit north. its fully sealed. Who intalled who model",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 109372,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.3,
      "looking_down_degrees": 42.7,
      "position": [
        692.86,
        27.67,
        582.73
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "febc9b87dcc72e76dd62840b2a0ab7a8",
  "rooms": [
    {
      "authored": {
        "centre": [
          69,
          -70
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
          69,
          -70,
          0.617357313632965
        ]
      },
      "key": "mume:10937690",
      "map_id": "1021",
      "mmapper_cell": [
        69,
        -70,
        0
      ],
      "name": "Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-09T23:25:42.944Z"
  }
}
```

## What the picture shows

**View:** The camera is high and tilted about 43° down, looking north (heading 349°, slightly west of north). The top of the picture is north. The player's avatar stands near the bottom centre, with a cyan ring under it, in room 1021 "Plains", which is the only captured room and the viewed room.

**What is drawn:**
- **North (ahead, slightly right):** A large stone structure of rubble masonry, about two storeys tall. Its south face is solid stone with no visible door or opening. Dark wooden beams run across its top as a roof or lintel frame, and some of the stones look partly collapsed or mossy. It sits on the ground at the centre-right of the view.
- **West / north-west (left):** A dry-stone wall runs diagonally from the structure's left side down toward the centre-left. Beyond it, a grey-brown hillside rises with grass and pale rock outcrops. Its base has a dark slab or grate near the lower left.
- **Ground:** Sandy tan earth with scattered pebbles and small tufts of grass. Several bushes sit at the far left and bottom left.
- **Far north-east:** A small stone pillar and a shrub at the top right edge.
- **No water, stairs, or visible labels** in the view.

**What looks wrong against the request:** The request says the north exit is fully sealed. The picture shows the stone structure directly north of the player, with a solid south face and no door. This matches the sealing. The request does not say what the opening should be, so I cannot say what it should become. The dry-stone wall to the west also looks like a boundary rather than an exit.

**Also seen:** The wooden beams on top look like they may be floating or sitting awkwardly on the stone walls. The dark slab at the lower left looks like a separate prop or grate.

**Likely target:** Room 1021 "Plains" (map id 1021). I am fairly sure about the room because it is the only one captured. I am less sure which piece is the sealing model: most likely the stone structure north of the player, but this is a guess from the picture alone. I cannot tell from the image who installed the model.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1419.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Outcome 2026-12-21 (batch 1221)

No edit needed: ALREADY MET in the current data, picture not yet checked. The exits are real: 1021 north and 985 west both lead to Old Ruins 1020 (exits south, east, west). The building was Ruined_Stone_Cottage, which has one measured doorway, so it sealed the other sides. Who installed it: no hand line and no choice of the user. The FEAT.271 house census rule (tools/house_waves.py type_of) chose it for 1020; the line is in data/overlays/house_census.json (moved there from the hand layer by 92310e9d4a, 2026-12-03). ADR 0259 (2026-12-05) let ruins stand their chosen model. The first choice predates the 2026-12-01 history import (aed458f614), so its commit is not known here. Cause fixed by ba8abb325c (2026-12-09): a census model stands only if it has a doorway on every exit side. No installed model of its family fits 1020, so it is built of the dwarven_ruined kit. In this checkout (bake bf67bc4ef6) edges.json.gz has no model for 1020, and 1020:south|1021:north and 985:west|1020:east are kind open, each with a dwarven gate opening 1.5 wide and 3.05 high. FIX.1193 (open, nothing implemented) names MAPEDIT.1419 and owns the general rule that every exit opens at least the width of its way; it is not the cause of this sealed model. No spec, nothing to undo. Visual acceptance: pending (look at 1020 from 1021 north and from 985 west). Left open.

## Pictures 2026-12-21

`<storage>/mapedit-batch/1221/plains-ruin/` (7 views, main f8f05de054). The request itself is met: 1020 is open from 1021 and from 985. Not ready to close: a whole flat roof hangs over the ruin with no wall under it. The words say the roof has fallen in, so the map-edit package of 2026-12-21 sets 1020 open to the sky (package rows_ruin.py; undo in the row). The cause in code is FIX.1396. Take new pictures after that bake.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-player.png
- <keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1419/2026-12-24-1021-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
