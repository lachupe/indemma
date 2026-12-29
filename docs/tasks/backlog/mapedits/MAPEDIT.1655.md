---
id: "MAPEDIT.1655"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3fa39b40db5b5ecc638ebc475c5bfacc"
requested_at: "2026-12-29T15:36:57Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
track: "Hardening"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1654"
---

# MAPEDIT.1655 — search quick opens room reader??

## Request and captured context

```json
{
  "context": {
    "current_room": "123251",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123251"
  },
  "created_at": "2026-12-29T15:36:57Z",
  "description": "search quick opens room reader??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 95588,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -496,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3fa39b40db5b5ecc638ebc475c5bfacc",
  "rooms": [
    {
      "authored": {
        "centre": [
          -5,
          -112
        ],
        "frame": "space:valinor-4",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:valinor-4",
        "position": [
          -5,
          -112,
          0
        ]
      },
      "key": "mume:10578781",
      "map_id": "123251",
      "mmapper_cell": [
        -5,
        -112,
        0
      ],
      "name": "Halls of Mandos"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:37:03.619Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at about (-496, 26, 1257) and looks north (heading 0), tilted about 46° down, with a 40° field of view. It is at ground-level height and looks down onto the viewed room, Halls of Mandos (map id 123251), which is also the current room.

**2. What is drawn:** Most of the screen is the game UI, not the 3D room. A "Room Reader" window sits centre-right. It shows a list of two entries named "Sign" and, in its body, the text "Are you sure you want to leave retirement? [yes/no]". A "bug report" box at the bottom holds the typed text "search quick opens room reader??". The transcript on the left shows "> search quick" followed by "You cannot do that here.", repeated several times, plus mapedit ticket messages. The 3D view behind is a dim grey-brown stone floor with lighter stone tiles, a grey stone block or pillar at lower right, a raised wall edge at the right edge, and a small warm light at the far right. No labels are drawn in the 3D view. A minimap in the top right shows grey room cells.

**3. What looks wrong against the request:** The request says "search quick" opens the Room Reader. In the transcript, "search quick" is not a game command and returns "You cannot do that here." The Room Reader is open in this capture, but the picture does not show which key or alias opened it. Nothing in the 3D room looks broken; the map geometry is not part of this report.

Also seen: the Room Reader shows a "leave retirement" prompt for a Sign, which is unrelated to the search command. The minimap has no exits drawn for this room ("No mapped exits" in the top-left panel).

**4. Pieces the request points at:** Nothing in the captured rooms. The request concerns the client's command or key binding, not Halls of Mandos's map. I am fairly confident (about 80%) that no map change is needed, and that the report is about a command alias or client binding that opens the Room Reader.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Searching in a room with a sign no longer opens the Room Reader.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1655.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1654

The same event reported twice: Alt+1 is bound to search quick, which opened the Room Reader

## Validation

`wave4_text_core_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.
