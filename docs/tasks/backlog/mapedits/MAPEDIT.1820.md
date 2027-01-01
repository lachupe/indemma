---
id: "MAPEDIT.1820"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9dcc1ccf28ed6baffaba105bb7a531df"
requested_at: "2026-12-30T21:50:22Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "7a2dbbc04934 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "a4eacf8ef167927ff", "model": "opus", "day": "2027-01-01", "sha": "7905a77fa829", "verdict": "land", "check": ["test_lorien_rooms.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed.md", "landed": "7a2dbbc04934 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
visual_proof: {"landed": "7a2dbbc04934 2026-12-31", "scope": "09ceb33771fcc3f84d15bf4a4bf765e9e202e52e8f11bed684b2291b8d84f0e4", "cameras": ["21958|6371:1.55:1776:262.7:33.5"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1820/752fc7a0e6a644843d1ac5648c0d84e61b66ed3921804a816eefdc628e615b7b-2027-01-01-21958-player.png", "<keep>/finds/after-pictures/MAPEDIT.1820/017de2170e93ba7ce15837f37981f07f52d8155586857d102ada9b11f3aeb3d2-2027-01-01-21958-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "7905a77fa82959a10b1dc2a5e556a89c298800b7", "reason": "both asks: a modelled garden stands in place of the basic one"}
closed: "2027-01-01"
---

# MAPEDIT.1820 — Very, very basic model. THis needs an uplift

## Request and captured context

```json
{
  "context": {
    "current_room": "21958",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21958"
  },
  "created_at": "2026-12-30T21:50:22Z",
  "description": "Very, very basic model. THis needs an uplift",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 140728,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 262.7,
      "looking_down_degrees": 33.5,
      "position": [
        6371,
        1.55,
        1776
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "9dcc1ccf28ed6baffaba105bb7a531df",
  "rooms": [
    {
      "authored": {
        "centre": [
          424,
          -146
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          424,
          -146,
          0
        ]
      },
      "key": "mume:6532217",
      "map_id": "21958",
      "mmapper_cell": [
        424,
        -146,
        0
      ],
      "name": "Galadriel's Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:50:28.846Z"
  }
}
```

## What the picture shows

1. **View:** The camera stands at about (6371, 1.55, 1776) in the space:lorien frame, low to the ground. It looks west (heading 262.7°, slightly south of west) and tilts down 33.5°, with a 72° field of view. The player is in Galadriel's Garden (map id 21958), the current and viewed room. The HUD shows exits north and east.

2. **What is drawn:**
   - **Ground:** Brown, earth-coloured flat terrain forms concentric ring paths. The rings are slightly raised or darker-edged, and they curve around a central circular dais in the middle of the view.
   - **Centre:** A large round platform of the same brown, with a small dark circular depression near its top-centre (far side).
   - **Props:** Low, faceted green-grey mounds and bushes sit between the rings, many scattered with orange and cream low-poly leaves or rocks. Orange clusters also appear in the lower right, near the viewer.
   - **Background:** A grey vertical plank wall with two windows showing green outside, and a tall conifer on the left. A rocky cliff or bank fills the left edge.
   - **Labels:** No 3D labels. The room name is only in the HUD, top left.
   - **Figures, water, stairs:** None visible.

3. **What looks wrong against the request:** The request says "very, very basic model, needs an uplift." The picture agrees. The ground is flat geometric rings, the mounds are simple low-poly shapes, and the dais has no detail.
   - Also seen: a sharp dark wedge-shaped gap cuts into the central dais near the bottom centre, around the lower middle of the view. It looks like a sunken or overlapping piece.
   - Also seen: the scattered mounds seem to float above the ring paths with no clear base.

4. **Likely target:** Galadriel's Garden, map id 21958. I'm confident about the room, since the HUD name and viewed room agree. The request is about the room model in general rather than a specific piece, so I can't name a single exit or wall it points at. I'm less sure whether the wedge gap is part of the complaint.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Galadriel's Garden 21958 has a modelled garden in place of the basic one.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1820.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_lorien_rooms.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21958 and 21965 on 731735053e: white curved paths with planted beds. Right. (storage/topics/town-reports-1231/pics-main/garden-21958.png, garden-21965.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_lorien_rooms.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1820/752fc7a0e6a644843d1ac5648c0d84e61b66ed3921804a816eefdc628e615b7b-2027-01-01-21958-player.png
- <keep>/finds/after-pictures/MAPEDIT.1820/017de2170e93ba7ce15837f37981f07f52d8155586857d102ada9b11f3aeb3d2-2027-01-01-21958-overview.png
