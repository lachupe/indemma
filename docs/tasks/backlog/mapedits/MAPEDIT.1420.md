---
id: "MAPEDIT.1420"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eb5d5309eb604035a00d5e11cb0e864e"
requested_at: "2026-12-09T23:25:47Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "ce3cac435d9fa2ac0cccbc363ee87319e9fce57d9e870390a3057aa8bd0cdc89", "cameras": ["985|733.06:17.57:562.06:297.4:23.2"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-player.png", "<keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the way west from Plains 985 into Old Ruins 1020 is open: the ruin's east wall facing 985 is broken into two parts with a wide gap between them, and the ground beyond shows through it (985-close, 985-side-west, 985-play-west); the request picture's doorway frame filled with stone is gone"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1420 — also no exit west

## Request and captured context

```json
{
  "context": {
    "current_room": "985",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "985"
  },
  "created_at": "2026-12-09T23:25:47Z",
  "description": "also no exit west",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 126230,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 297.4,
      "looking_down_degrees": 23.2,
      "position": [
        733.06,
        17.57,
        562.06
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "eb5d5309eb604035a00d5e11cb0e864e",
  "rooms": [
    {
      "authored": {
        "centre": [
          70,
          -69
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
          70,
          -69,
          0.61502206325531
        ]
      },
      "key": "mume:10311124",
      "map_id": "985",
      "mmapper_cell": [
        70,
        -69,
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
    "received_at": "2026-12-09T23:25:54.242Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly west-northwest (heading 297.4°) and down about 23°, from a height of about 17.6. The player's cyan ring and figure stand in the foreground, slightly left of centre. The captured room 985 (Plains) is not clearly identifiable in the picture. Its position is about 900 units from the camera position in the context, so the picture may not match the given camera position exactly.

**What is drawn:**
- **Ground:** Dry, sandy-tan earth with scattered grey stones, dark green tufts, and dry yellow grass.
- **Ruin (ahead, centre-left):** A broken dry-stone building with a ruined roof of wooden beams, set against a grassy mound. The front wall has a doorway-like opening with a lintel. Rubble lies at its base.
- **Walls (right, middle distance):** Low dry-stone walls run across the scene, one ending in a gap near the ruin's right side.
- **Left of the ruin:** A short wall fragment stops short of the mound, leaving an open gap.
- **Background:** A river or pond with a wooden footbridge, a fence line, dense trees (upper right), and shrubs.
- **Boulders:** Pale and dark rocks sit at the ruin's right foot.
- **Labels:** None visible.

**What looks wrong against the request ("also no exit west"):**
- The request says the room should have no west exit. In the picture, the ground to the view's left of the ruin is open, with a wall fragment that stops short. If that side is west, the open gap may be a west exit that should be removed.
- **Also seen:** The wall fragment on the left ends abruptly, and the mound is cut off at its edge. No exit arrows or markers are visible.

**Likely target:** Room 985 (Plains, map id 985). Confidence is low to moderate (about 50%): it is the only captured room, and the picture does not clearly show which side is west.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1420.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Outcome 2026-12-21 (batch 1221)

No edit needed: ALREADY MET in the current data, picture not yet checked. The exits are real: 1021 north and 985 west both lead to Old Ruins 1020 (exits south, east, west). The building was Ruined_Stone_Cottage, which has one measured doorway, so it sealed the other sides. Who installed it: no hand line and no choice of the user. The FEAT.271 house census rule (tools/house_waves.py type_of) chose it for 1020; the line is in data/overlays/house_census.json (moved there from the hand layer by 92310e9d4a, 2026-12-03). ADR 0259 (2026-12-05) let ruins stand their chosen model. The first choice predates the 2026-12-01 history import (aed458f614), so its commit is not known here. Cause fixed by ba8abb325c (2026-12-09): a census model stands only if it has a doorway on every exit side. No installed model of its family fits 1020, so it is built of the dwarven_ruined kit. In this checkout (bake bf67bc4ef6) edges.json.gz has no model for 1020, and 1020:south|1021:north and 985:west|1020:east are kind open, each with a dwarven gate opening 1.5 wide and 3.05 high. FIX.1193 (open, nothing implemented) names MAPEDIT.1419 and owns the general rule that every exit opens at least the width of its way; it is not the cause of this sealed model. No spec, nothing to undo. Visual acceptance: pending (look at 1020 from 1021 north and from 985 west). Left open.

## Pictures 2026-12-21

`<storage>/mapedit-batch/1221/plains-ruin/` (7 views, main f8f05de054). The request itself is met: 1020 is open from 1021 and from 985. Not ready to close: a whole flat roof hangs over the ruin with no wall under it. The words say the roof has fallen in, so the map-edit package of 2026-12-21 sets 1020 open to the sky (package rows_ruin.py; undo in the row). The cause in code is FIX.1396. Take new pictures after that bake.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-player.png
- <keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1420/2026-12-24-985-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
