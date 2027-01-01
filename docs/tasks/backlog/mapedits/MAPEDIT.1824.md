---
id: "MAPEDIT.1824"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0afbb7b9e0bc708bd393bbf5b0030bda"
requested_at: "2026-12-30T21:52:06Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "ff1344a4c43a 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "a4eacf8ef167927ff", "model": "opus", "day": "2027-01-01", "sha": "7905a77fa829", "verdict": "land", "check": ["test_roofs_seen_from_below.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed.md", "landed": "ff1344a4c43a 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
visual_proof: {"landed": "ff1344a4c43a 2026-12-31", "scope": "51422b1aa636dd65313564c50fb76f4b6faa967e7b8986d7d647079346ea90c8", "cameras": ["21985|6336:1.55:1669.1:356.6:-36.4"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1824/4c30cb482fdc99a117a658ba421a62309262b8ab3343f336a3b7e00b79fef24f-2027-01-01-21985-player.png", "<keep>/finds/after-pictures/MAPEDIT.1824/f504e9f0a82ef8300b5e3754ab5fd2dad848b068a4d8085cccaaa4035d7e1993-2027-01-01-21985-down.png", "<keep>/finds/after-pictures/MAPEDIT.1824/64b77d4ffadd7035b96e106ac392795a28074a9f30ae81b3b46e8926e584306e-2027-01-01-21985-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "7905a77fa82959a10b1dc2a5e556a89c298800b7", "reason": "yes: from below the closed underside of the forge's roof is drawn, no sky through it (21985-player)"}
closed: "2027-01-01"
---

# MAPEDIT.1824 — the roof disappears when looking from below

## Request and captured context

```json
{
  "context": {
    "current_room": "21985",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21985"
  },
  "created_at": "2026-12-30T21:52:06Z",
  "description": "the roof disappears when looking from below",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 214060,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 356.6,
      "looking_down_degrees": -36.4,
      "position": [
        6336,
        1.55,
        1669.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0afbb7b9e0bc708bd393bbf5b0030bda",
  "rooms": [
    {
      "authored": {
        "centre": [
          422,
          -138.975006103516
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1.04999995231628
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          422,
          -139,
          0
        ]
      },
      "key": "mume:1324557",
      "map_id": "21985",
      "mmapper_cell": [
        422,
        -139,
        0
      ],
      "name": "A Small Forge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:52:12.136Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (6336, 1.55, 1669) on the Lorien space, facing roughly north (heading 356.6°), tilted down about 36° by the client's reading. The viewed room is A Small Forge (map id 21985), the current room. Its exits are east, south and up. The picture is taken from low ground level, looking up at a roof.

**What is drawn:**
- **Sky:** Flat blue sky fills the middle and upper frame.
- **Trees:** Yellow-green leafy trees frame the left and right edges. A grey-brown bare trunk with branches sits at the far left.
- **Roof:** A wide, flat beige slab runs left to right across the middle of the frame, with a pale grey top edge. It is seen from below, so it sits above the camera.
- **Supports:** Dark diagonal beams rise from the lower corners to the roof edge, making a V-shaped frame.
- **Ground:** Green grass fills the bottom of the frame. Two pale stone posts with a light lintel stand at bottom centre, forming a doorway or opening.
- **Above the roof:** Many thin, dark-tan chevron lines stack up across the sky in nested V shapes, not attached to the roof.
- **Spire:** A white cone-shaped object sits at centre-top, above the roof.
- **Labels:** The HUD shows "A Small Forge #21985". The minimap shows the position marker in the north-eastern cluster of rooms, with Caras Galadhon labelled to the west.

**What looks wrong against the request:**
- The request says the roof disappears when seen from below. In this frame the roof slab is visible from below, so the disappearance is not clearly shown here. The stacked chevron slats above it look like the part that is missing or detached. This is a guess.
- **Also seen:** The chevron slats float in the sky with no connection to the roof. The white cone may be a stray prop or a mis-placed piece. The bug-report text box is open on screen.

**Likely target:** A Small Forge (21985), roof pieces on its upper level, most likely the stacked slats above the roof. Confidence is moderate, since the picture alone does not show the disappearance itself.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From below, at 21985, the forge's roof is drawn.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1824.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_roofs_seen_from_below.py, lid_seat_smoke
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21985 on 731735053e: the roof is seen from below. Right. (storage/topics/town-reports-1231/pics-main/forge.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_roofs_seen_from_below.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1824/4c30cb482fdc99a117a658ba421a62309262b8ab3343f336a3b7e00b79fef24f-2027-01-01-21985-player.png
- <keep>/finds/after-pictures/MAPEDIT.1824/f504e9f0a82ef8300b5e3754ab5fd2dad848b068a4d8085cccaaa4035d7e1993-2027-01-01-21985-down.png
- <keep>/finds/after-pictures/MAPEDIT.1824/64b77d4ffadd7035b96e106ac392795a28074a9f30ae81b3b46e8926e584306e-2027-01-01-21985-overview.png
