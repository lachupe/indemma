---
id: "MAPEDIT.1328"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1350e92dc247f7bfcd577faf2e63c8b8"
requested_at: "2026-12-01T20:35:47Z"
landed: "d81a8090bfe0 2026-12-14"
closed: "2026-12-15"
---

# MAPEDIT.1328 — this is top of a burial mound, lets place the room like 1west of this on, some 1U 1W of the lower to

## Request and captured context

```json
{
  "context": {
    "current_room": "3980",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3980"
  },
  "created_at": "2026-12-01T20:35:47Z",
  "description": "this is top of a burial mound, lets place the room like 1west of this on, some 1U 1W of the lower toom",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 101152,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 326.5,
      "looking_down_degrees": 21.1,
      "position": [
        2851.43,
        15.83,
        -381.4
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "1350e92dc247f7bfcd577faf2e63c8b8",
  "rooms": [
    {
      "authored": {
        "centre": [
          203,
          -10
        ],
        "frame": "space:a-space-in-fornost-1",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-space-in-fornost-1",
        "position": [
          203,
          -10,
          1
        ]
      },
      "key": "mume:203061",
      "map_id": "3980",
      "mmapper_cell": [
        203,
        -9,
        0
      ],
      "name": "Top of the Burial Mound"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:35:54.048Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and looks down about 21° toward the north-west (heading 326.5°, roughly north-north-west). The viewed and current room is 3980, "Top of the Burial Mound". The player's figure stands on the raised grassy platform near the centre of the picture, marked by a cyan ring.

**What is drawn:**
- **Centre:** A flat, olive-green mound top with a raised edge. Its right side drops away into a dark recess or shadowed underside. A small yellow down-pointing arrow sits near that drop-off.
- **Behind the platform (north):** A tall dark conifer and a line of round olive bushes along the edge.
- **Left (west):** Large dark-leaved and yellow-green trees, with a pale fog-like haze between them and the platform.
- **Right (east):** A brown earthen bank with stepped, notched edges, running diagonally toward the bottom-right corner. Below it, a grey stacked-stone wall.
- **Foreground (south):** A wooden fence or gate with a lattice panel, and a grey statue-like figure in the bottom-right corner.
- **Distance (upper right):** A rocky outcrop with boulders and trees on a separate green level.

**What looks wrong against the request:** The request asks for a room placed one west of this room and "1U 1W of the lower room". No lower room is captured, so the reference point is missing from the context. The mound top shows no lower room in the picture. The dark cut-away under the platform's east edge and the brown stepped bank look like a slab or cliff face that does not match a plain mound top. Also seen: the brown bank has gaps and notches, a possible floating or misplaced piece, and the grey stone wall and fence look detached from the platform.

**Likely target:** Room 3980 (Top of the Burial Mound, map id 3980) is the room the request points at, with high confidence. The lower room the request mentions is not in the context, so I cannot name it. Guess: it is the room reached by the down arrow at the platform's edge, but that is unconfirmed.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## One-room bake check

On 2026-12-14 the user authorized testing and closing the prepared edit. If a step starts recomputing unrelated parts of the whole map, stop it, fix the cause and resume with the completed work intact.

The saved probes used the same layout layer as the world-stage baseline (Git blob 2ca1778766) and the prepared change (87a85214c3). Comparing all 30,057 rooms and 1,425 spaces shows only the mound top moving. The lower room stays in place and its up exit points to the new cell. Neither room has a clash or a dead exit. The offset up and down exits no longer meet vertically, so the visual check must show both elevations and the way between them.

Outcome 2026-12-14 (branch `mapedit/remeasure-one-room`, single-room remeasure edit):
- **Change:** `tools/place_by_hand/hand_20261214_burial_mound_top.json` applied to `data/overlays/layout_hand.json` (plus `tools/place_by_hand/applied/hand-20261214-burial-mound-top.json`). Moves `3980` (`mume:203061`, Top of the Burial Mound) in `space:a-space-in-fornost-1` from [203, -10, 1] to [202, -10, 1]: one west and one up of The Burial Mound 3979 (203, -10, 0), the room its way down leads to.
- **Proof:** `place_by_hand.py check --drift` (spec only), `apply --dry-run`, `apply`, `check` run: zero clashes, stale or lost lines. `place_by_hand_probe.gd --probe` over all 30057 rooms, layer before and after: only 3980 moved; 3979 differs only in its up-exit record; stale, unbound and warnings equal. The one space that differs is `space:a-space-in-fornost-1`: miniature scale 1/11 to 1/12 (box 11 to 12 cells wide), the expected result of the west move. The probe details are in the scratch folder named `remeasure`, in `EXPECTED.md`.
- **Whole-room check:** the room is a dead end with one way, down. It now stands a cell west of 3979, so the way down is diagonal (down and east) and `check` lists it as an exit that does not meet; the stair drawing for such ways is FIX.791 and FIX.795 work, as with MAPEDIT.1263. The words of the ticket (one west, 1U 1W of the lower room) are met on the layout; the post-bake check follows below.
- **Undo:** drop `tools/place_by_hand/hand_20261214_burial_mound_top.json` and the line `mume:203061` in `data/overlays/layout_hand.json`.
- The user authorized closure after testing on 2026-12-14. “If you can use it to apply a change and close the ticket - go on. test it”

## Published result

Package `mound1328` landed at `6e664f4c3c` with world pack `world-20854779`. Both gates passed and all 26 release checks ran. The baked layout and room rows match the published file hashes. The local cells in the same Fornost frame are [203, -10, 0] for 3979 and [202, -10, 1] for 3980. The expected diagonal offset is the only up/down alignment note for this edit.

The client displays one storey at a time. In the two north-facing views below, the lower clearing has the up arrow on the west (mound.png), the upper clearing the down arrow on the east (east.png). The room prints changed on both ends. They name the same connection, built by 3979, with headings 270 and 90 degrees. The camera looking for a second built way at the upper end had no object to target. The down arrow is visible in the orbit view. No live character was used.

Evidence on the test machine is under `storage/bake-split/mound1328/` in `placement.txt`, `before.json`, `after.json` and `comparison.md`. This is the session's verification under the user's instruction to close after testing.

## Verification 2026-12-14: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-mound.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-east.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-rise.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-up.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-west.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-player.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-up.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1328/2026-12-14-3980-close.png
