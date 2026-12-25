---
id: "MAPEDIT.1365"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f2527a89dc5d12ce82ef55756d1239ae"
requested_at: "2026-12-06T17:40:39Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 daecab2ac103f7b5 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1365 — this shelf or ledge room should be lower, like at the middle below the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "8207",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8207"
  },
  "created_at": "2026-12-06T17:40:39Z",
  "description": "this shelf or ledge room should be lower, like at the middle below the bridge",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 225498,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 332.9,
      "looking_down_degrees": 17,
      "position": [
        6620.44,
        122.84,
        302.14
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f2527a89dc5d12ce82ef55756d1239ae",
  "rooms": [
    {
      "authored": {
        "centre": [
          438.75,
          -52
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          439,
          -52,
          24.1983699798584
        ]
      },
      "key": "mume:12433394",
      "map_id": "8207",
      "mmapper_cell": [
        439,
        -53,
        0
      ],
      "name": "Ledge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-06T17:40:45.733Z"
  }
}
```

## What the picture shows

**View:** The camera stands low on the south side of a gorge and looks north-northwest (heading 333°, slightly west of north), tilted down about 17°. The viewed room is Ledge (map id 8207), which is the only captured room. I think the player is looking at this ledge, but that is a guess.

**What is drawn:**
- **Far (north):** A tall cliff of layered orange-brown rock fills the centre of the view, with grey cliffs on both sides.
- **Centre:** A raised grey stone ledge or plateau sits in the middle distance, with boulders on top. Two small floating arrow glyphs (↓ and ↑) mark it near its top.
- **Below the ledge (south, near):** A dark wooden plank or ramp runs diagonally down the front of the ledge, and a thin wooden ladder-like structure hangs down the cliff face toward the bottom centre.
- **Right (east):** A green-grey water channel curves past the ledge's right side and runs toward the foreground. A sandy, tan terrace sits higher on the far right, with grass tufts and a small pile of brown rocks.
- **Left (west):** Pale boulders and a sandy shelf, with a shallow water strip behind them at mid-left.
- **Foreground:** A grey stone face drops from the ledge down into the water. A brown slab stands at bottom right. No figures are visible.

**What looks wrong against the request:** The request asks for this ledge to be lower, like the middle section below the bridge. The ledge stands well above the water, with a tall grey drop beneath it. I think the "bridge" is the wooden plank or ladder structure, but that is a guess. The ledge's height relative to that structure looks like the thing to change.

**Also seen:** Floating yellow criss-cross lines in the upper left sky, which look like route or exit arrows. A grey, foggy gap at the top-left edge. Loose vertical grass and stick strips standing in front of the cliffs. Cliff textures show seams and overlapping slabs.

**Likely target:** Ledge, map id 8207. Confidence is moderate, about 70%, because only one room was captured and the camera's coordinates don't obviously match the room's display position.

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1365.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Ledge height ready 2026-12-21

SPEC READY, not applied. The complaint still holds on the baked world: the ledge's floor is 110.125, with the bridge deck 8088 at 113.125 (3.0 over it) and the water 8194 at 105.5 (4.6 under it), and the west half of its land blends up to the bank at 112.5. | Room | Cell now and wanted | Exits | Height now | Height expected | |---|---|---|---|---| | 8207 Ledge | (438.75,-52,0), size 0.5 x 1, unchanged | up 8088, down 8194 | 110.125 | 109.3125 | | 8088 bridge | (439,-52,0), unchanged | down 8207 | 113.125 | 113.125 | | 8194 On a River | (439,-53,0), unchanged | up 8207 | 105.5 | 104.6875 | No room moves, so there is no place_by_hand spec. The edit is one new line at the end of `statements` in data/overlays/heights_hand.json (HS.1016, reserved through origin; HS.9 stays as it is): ```json { "id": "HS.1016", "kind": "above", "rooms": ["8088", "8207"], "by_at_least": 3.8, "storey": false, "reason": "The user, 2026-12-06 (MAPEDIT.1365), of 8207 Ledge under the bridge 8088: \"this shelf or ledge room should be lower, like at the middle below the bridge\". The middle is read as about half way between the deck (113.1) and the water (105.5 before this line), about 109.3, so the deck stands 3.8 over the ledge; 3.8 is our number, not the user's. HS.9 (3.0, headroom) still holds. Undo: remove this statement.", "author": "the user", "made": "2026-12-21", "request": "MAPEDIT.1365" } ``` The step down to the water keeps its 4.6, so 8194 is taken down 0.8 with the ledge, and the level stretch 8080, 8079, 8078, 8077 downstream should follow to 104.69; 8076 (101.6) already lies lower. These heights come from the bake's own keep_statements() run on the recorded floors of the last bake, not from a bake. Undo: remove HS.1016. Unproved until a bake: the drawn height, both climbs and the ladder, and whether the west half of the ledge still blends up to the bank. Visual acceptance: pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the ledge's height against the bridge: bridge 8088's deck is in no picture (in 8207-play-south only a small dark slab with a label is at the upper right, and the pale rectangle over the river in 8207-down, 8207-close and 8207-play-north is not readable as a deck), and every view is from high above. The comparison with the request picture uses a different frame size, so 'slightly lower' cannot be read from it
Missing view: room 8207 and bridge 8088 from across the gorge at eye height (or from the river), showing the deck above, the ledge, and the water below, so 'at the middle below the bridge' can be judged

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
