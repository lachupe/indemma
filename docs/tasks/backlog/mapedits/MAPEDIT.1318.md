---
id: "MAPEDIT.1318"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Fornost wall"
request_id: "12661a4a83435e01caee4e79b7986144"
requested_at: "2026-11-29T14:57:04Z"
verification: {"visual": "3907 north at the reported angle and 102579 south show one wall."}
topic_plan: "self"
fast_check: "Compare the stored wall spans and inspect dressing."
deep_check: "Inspect the wall and its reverse on the combined build."
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit Fornost wall", "Mapedits", "db435289-2b2c-4487-84a3-18a69660c81f"]
stage: "in-progress"
branch: "integration/rivendell-routes-1227"
worktree: "mume3d-rivendell-routes-1227"
stage_note: "Verify the one-course wall rule on nb3. Avoid duplicating existing FIX.793 work."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Fornost wall", "machine": "archalpha", "worktree": "mume3d-rivendell-routes-1227", "branch": "integration/rivendell-routes-1227", "started": "2026-12-27T11:20:15Z"}
---

# MAPEDIT.1318 — take a look at the wall to the north. It consists of two walls. souther, this rooms ruined wall and 

## Request and captured context

```json
{
  "context": {
    "current_room": "3907",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3907"
  },
  "created_at": "2026-11-29T14:57:04Z",
  "description": "take a look at the wall to the north. It consists of two walls. souther, this rooms ruined wall and northern intact wall. This happens in most places i think that both walls are rendered",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 68960,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 28.2,
      "position": [
        3043,
        12.76,
        -425.5
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "12661a4a83435e01caee4e79b7986144",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -7
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -7,
          0
        ]
      },
      "key": "mume:10300767",
      "map_id": "3907",
      "mmapper_cell": [
        216,
        -7,
        0
      ],
      "name": "Ruined King's Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-29T14:57:11.071Z"
  }
}
```

## What the picture shows

**View**

The camera stands in the street of the viewed room, Ruined King's Road (map id 3907), at about 12.8 units high. It looks north (heading 0) and tilts down about 28 degrees, with a 40 degree field of view. The player's position is marked by a cyan ring in the centre-bottom of the view, with a warm light glow around it. The room is dim, lit mainly by that light.

**What is drawn**

- **Ground:** grey cobblestone covers the whole street. Faint white dashed lines run diagonally on both sides of the street and horizontally across the far left and bottom edges.
- **North (far, centre):** a low ruined stone wall directly in front of the player, from about left-centre to right-centre. Its left part (around x 620–720) is cracked and broken. Behind it, a taller intact wall rises further north, with a dark gap at its base and a rubble-like top.
- **North-west (left):** a dark-roofed building with a pale wall and small pillars, ending in a corner.
- **East (right):** a large building with a dark slate roof and white walls, with a dark doorway near its lower right.
- **Far north:** a row of buildings and a lit doorway at the top edge, plus scattered bushes.
- **Figures:** an NPC labelled "Old man" stands to the left (west) of the player. The player stands at centre, with no name label.
- **Labels:** one small yellow mark is visible at the top centre, near the far wall. It is unclear whether it is an exit arrow or a label.

**What looks wrong against the request**

- **North wall, centre:** the request says the ruined southern wall and the intact northern wall are both rendered. The picture shows both: the cracked low wall in front, and the intact wall behind it. That matches the report, so the double-wall rendering is visible here.
- **Also seen:** the two walls at the right of the ruined section overlap in the same screen area, and a dark gap sits under the far wall.

**Likely target**

Most likely the viewed room 3907, Ruined King's Road, north wall. Confidence is moderate, since only this one room was captured and the dim lighting hides some detail.

_Read at intake on 2026-11-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1318.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Looked into today; it waits on FIX.793 (one course per closed stretch). north closed numenorean; FIX.793 is open

## Aligned with House kit 2026-12-24

House kit takes this (Fornost 3907). claude/me-793-walls-0939a7 does not change it.

## Acceptance

- From 3907 looking north, one wall course separates the ruined street from the intact room. No parallel wall appears on the street or from 102579 looking back.
