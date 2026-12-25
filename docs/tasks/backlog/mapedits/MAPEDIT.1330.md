---
id: "MAPEDIT.1330"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c521d06ecc502a2793e307ff2dcad891"
requested_at: "2026-12-01T20:53:24Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1330 — this room must ne higher and actually above previous, its a tower

## Request and captured context

```json
{
  "context": {
    "current_room": "11450",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11450"
  },
  "created_at": "2026-12-01T20:53:24Z",
  "description": "this room must ne higher and actually above previous, its a tower",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 38082,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 15.7,
      "looking_down_degrees": 18,
      "position": [
        3345.77,
        19.47,
        2241.7
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "c521d06ecc502a2793e307ff2dcad891",
  "rooms": [
    {
      "authored": {
        "centre": [
          236,
          -172
        ],
        "frame": "space:old-guardpost",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:old-guardpost",
        "position": [
          236,
          -172,
          0.434782594442368
        ]
      },
      "key": "mume:3038659",
      "map_id": "11450",
      "mmapper_cell": [
        232,
        -176,
        0
      ],
      "name": "Atop the Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:53:30.697Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northeast (heading 15.7°, with north up on the map) from about 19 units above ground, tilted 18° downward at a 40° field of view. The viewed room is 11450, "Atop the Tower," which the player is probably standing in. Its display position is at ground level (y ≈ 0.43).

**What is drawn:**
- **Left (west) block:** A walled paved room with grey-brown stone tiles. Its walls are low and dark on the west and south sides, and a taller back wall on the north side has an arched wooden door with a stone surround and a small cap on top.
- **Centre-front:** A white down-arrow sits on the paved floor just east of the wall, and a white up-arrow sits on the left paved area near the south wall. These are exit markers, not geometry.
- **Right (east) block:** A second paved area, lit, with a small figure (the player or an NPC) near its middle. Olive bushes border its north, east and south edges.
- **Ground:** Flat olive-green terrain with scattered grass tufts and a grey sky band. Two faint labels ("Fornost" and "Weathertop") appear at the top edge of the view.
- **Heights:** Everything sits on one flat level. Nothing rises above the surrounding ground.

**What looks wrong against the request:**
- The request says this room must be higher than the previous one and is a tower. In the picture, room 11450's floor is flush with the neighbouring ground and the paved areas. There is no raised tower body, no stair or step up, and no extra storey. Its display height is 0.43, essentially the same as ground level. It should sit clearly above the room below it.
- The up-arrow is drawn on the floor, which fits an up exit, but nothing above it shows the tower the exit should lead to.

**Also seen:**
- A dark, slightly shadowed grey patch on the left floor near the south wall.
- Bushes overlap the east paved edge and partly cover the floor boundary.
- The west wall ends abruptly at the top right of the left block.

**Likely target:** Room 11450 "Atop the Tower" (mume:3038659). I am highly confident. It is the only room captured and it is the viewed room. The "higher" problem is most likely its vertical position in the map, not a fault in this picture.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-12-14 (branch `mapedit/1330-atop-the-tower`, neon2):
- **Change:** Added `tools/place_by_hand/hand_mapedit.1330_atop_tower.json` and applied it to `data/overlays/layout_hand.json` (plus `tools/place_by_hand/applied/hand-mapedit.1330-atop-tower.json`). Moves `11450` (`mume:3038659`, `Atop the Tower`) in `space:old-guardpost` from `[236.0, -172.0, 0.0]` (where `MAPEDIT.1298` placed it on ground level beside `Old Guardpost 11451`) to `[235.0, -172.0, 1.0]` directly above `11451` (`[235.0, -172.0, 0.0]`), restoring the vertical `up`/`down` exit between them.
- **Proof:** `place_by_hand.py check` shows `11450` at `[235.0, -172.0, 1]` with zero clashes, zero stale/lost lines, and the `11450 <-> 11451` exit meeting vertically; `check --drift` reports `0 entries`; `tests/test_specs_apply.py` passes. Live `LayoutPipeline.load` diff across all 30,057 rooms and 1,425 spaces confirms exactly 1 room moved (`11450`) and 1 space box changed (`space:old-guardpost`: `low (235,-172,0)..high (236,-172,0)` -> `low (235,-172,0)..high (235,-172,1)`, portal `front_fit` unchanged).
- **Whole-room check:** Position, stacking, and `numenorean`/`worked` masonry match the watchtower; note for visual acceptance after bake that `11450` says `"The top of the tower is not enclosed, but a turretted wall stands on all sides"` (currently baked `sky: roofed`, `kit_roofed: true` from `terrain: INDOORS`, `indoor: false`) and its `down` exit is read as `slope` rather than `11451`'s `"small staircase made of iron"`. Left untouched to keep this a clean 1-room layout edit.
- **Undo:** drop `tools/place_by_hand/hand_mapedit.1330_atop_tower.json` and restore `mume:3038659` in `data/overlays/layout_hand.json` (or re-apply `hand_mapedit.1298_castle_island_east.json`).
- **Visual acceptance:** pending (after bake).

## 2026-12-23: walls and open sky taken out again

The parapet sides and the hand sky for 11450 are not in the package: the accepted place reading says roofed (flag NO_SUNDEATH, readings_places.json), the room's words say 'not enclosed'. The user asked for the height only, which is done. Open: roof or open top?

## 2026-12-23: the readings disagree on the top

The review of 50fbccf649 found a second side: readings_skies.json reads 11450 as open, as the room's words do ('The top of the tower is not enclosed, but a turretted wall stands on all sides'). readings_places.json reads it as roofed, resting only on the game's NO_SUNDEATH flag. Until the user answers it bakes as today: a roof and no walls. If open: put the four parapet sides and sky open back (removed in 50fbccf649) and correct the place reading with them.

## Status 2026-12-23

Waits on the user: a roof or an open top with a turretted wall.

## Question for the user

- Atop the Tower (11450): open top with a battlement wall, as its words say, or keep the roof? Recommended: open top.

## Answer 2026-12-23

The user, 2026-12-23, asked roof or open top at Atop the Tower 11450: "1 keep the roof. i know it's a dark room". The roof stays, as readings_places.json has it (NO_SUNDEATH); readings_skies.json's 'open' stays overruled. No parapet, no open sky: do not put back the lines removed in 50fbccf649. The changelog line of e4c95db287 (parapet, open to the sky) must be dropped at landing. The height is in the package.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 9dbcddf7d1, the tower top's walls; the roof stays as the user said. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
