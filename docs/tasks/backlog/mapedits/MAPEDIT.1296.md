---
id: "MAPEDIT.1296"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "33b862eab660ffb3277aab5f8798ae35"
requested_at: "2026-11-28T11:25:41Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1296 — this ladder down, could it be attached on the side of the bridge? WE should do this for all bridges 

## Request and captured context

```json
{
  "context": {
    "current_room": "667",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "667"
  },
  "created_at": "2026-11-28T11:25:41Z",
  "description": "this ladder down, could it be attached on the side of the bridge? WE should do this for all bridges with exit down, really",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 179808,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.4,
      "looking_down_degrees": 31.6,
      "position": [
        341.93,
        41.59,
        243.03
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "33b862eab660ffb3277aab5f8798ae35",
  "rooms": [
    {
      "authored": {
        "centre": [
          47,
          -47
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
          47,
          -47,
          2.01936960220337
        ]
      },
      "key": "mume:8058646",
      "map_id": "667",
      "mmapper_cell": [
        47,
        -47,
        0
      ],
      "name": "On a Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:25:55.103Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high (about 42 units) and looks roughly north (heading 353°), tilted about 32° down. The viewed room is "On a Bridge" (map 667), and the player figure stands on the deck at the centre of the frame.

**2. What is drawn:**
- **Bridge (viewed room 667):** A brown wooden plank deck spans north-south across an east-west river. It runs from the far (north) bank near the dirt road to the near (south) bank in the foreground. Thin dark railing posts line both long edges.
- **Marker:** A white down-pointing arrow sits on the deck just in front of the player figure, toward the south end. It is most likely the down-exit indicator.
- **River:** Dark teal water runs left to right (east-west) across the middle and foreground, passing under the deck on both sides.
- **Banks and rock:** Layered sandstone-like outcrops flank the deck on the left and right where it meets the water. Grey stone and boulders line the near and far banks.
- **Ground:** Green grassland with a dirt track leading north from the far end of the bridge. Trees and a dense dark tree cluster fill the bottom-left corner. A rocky hillside with boulders and pines rises on the right, and a stone wall runs along the upper-left distance.
- **Ladder:** No ladder is visible anywhere in the picture.

**3. What looks wrong against the request:**
- The request asks for a ladder down attached to the side of the bridge. The picture shows only the railing posts and the arrow on the deck. No ladder is drawn on either side, and the arrow sits on the deck surface rather than on a side face.
- Also seen: the bridge deck is flat with no visible connection down to the river bed, so the exit down has no visual drop beyond the arrow.

**4. Likely target:** Room 667, "On a Bridge" (mmapper cell 47, -47, 0). I am highly confident, since it is the viewed and current room and sits at the centre of the frame. The request about bridges with an exit down would apply to this room's bridge geometry, but I cannot tell from the picture whether other bridges share it.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Its half hidden below the bridge and also IN STONE

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1296.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 667 "On a Bridge" (the Lhun Valley, ROAD, data/map/rooms/000.txt): hidden door "plank" down to 764 Under a Bridge.
- docs/adr/0228-a-climbed-way-stands-against-something-a-bridge-s-way-down-is-a-ladder.md quotes this ticket and records the rule for every bridge with a way down (ladder beside the deck on the bank or a pier; through the deck only where the words name a hatch). Tree decks follow the same rule (amended 2026-12-04).
- Implementation: FIX.795 (needs-verification) and FEAT.272 S4 (open); acceptance said the ladder was half hidden under the bridge and in stone, which that rule replaces.
- No new picture checked by me.
