---
id: "MAPEDIT.1536"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d380753752cdc67be90b6606c44613e3"
requested_at: "2026-12-25T00:43:02Z"
verification: {"visual": "Every requested change seen in the reported room, whole room looked at"}
topic_plan: "self"
fast_check: "tests/test_specs_apply.py"
deep_check: "capture of the room after a bake"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "945cc9a8-eb81-5f35-9327-70f9596533ec", "Mapedits 1226", "Open mapedit tickets"]
review: {"reviewer": "leaves-reviewer-1227", "model": "opus", "day": "2026-12-27", "sha": "04e9d0018d", "verdict": "hold", "check": ["tree_deck_set_smoke"], "remaining": "the leaves saved as wood in the oak model itself; the runtime rule goes", "source": "<storage>/topics/mapedits-1226/review-1536-leaves.md", "landed": "f76642c91171 2026-12-26", "holders": ["landed-reviewer-1227", "leaves-reviewer-1227"], "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe"}
landed: "a72ea947f455 2026-12-27"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1536 — We should replace this platforms, still. This is kind of lousy square pice

## Request and captured context

```json
{
  "context": {
    "current_room": "118067",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118067"
  },
  "created_at": "2026-12-25T00:43:02Z",
  "description": "We should replace this platforms, still. This is kind of lousy square pice",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 153492,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.9,
      "looking_down_degrees": 37.8,
      "position": [
        2899.2,
        39.38,
        721.01
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d380753752cdc67be90b6606c44613e3",
  "rooms": [
    {
      "authored": {
        "centre": [
          207,
          -78
        ],
        "frame": "space:at-a-large-mighty-oak",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          207,
          -78,
          2.54721736907959
        ]
      },
      "key": "mume:11422820",
      "map_id": "118067",
      "mmapper_cell": [
        205,
        -78,
        1
      ],
      "name": "Tree Top"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-25T00:43:09.729Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above and north-west of the scene, looking almost straight north (heading about 357°) and tilted about 38° down. It is aimed at room Tree Top (map id 118067), which the player is in. The room is the current room and the only viewed room.

**What is drawn:**
- **Floor:** A large square wooden platform of brown planks fills the centre and lower middle of the picture. Its edges are hard and square, and it sits above the surrounding ground.
- **Surroundings:** Green grass and pale dirt paths with white dashed lines lie to the north and around the sides. Fences, grey boulders, and bushes line the north and west. Dense, dark-green foliage presses against the platform's east and south edges.
- **Props:** A leafy tree or shrub grows from the middle of the platform. A dark round nest (the "disrupted nest of birds") lies on the west side. A small wooden block or stump stands at the north-east edge.
- **Openings:** A dark gap or doorway-like opening is at the north-east, near the stump.
- **Exit marker:** A small arrow in the middle of the platform points down, marking the only exit (down).

**What looks wrong against the request:**
- The request says the "platforms" should be replaced and calls them "lousy square pieces." The wooden platform floor is the square piece in question. It has hard square edges and a flat plank texture that do not fit the tree setting. The request does not say what it should become, so a replacement shape is unspecified.
- Also seen: the platform appears to hover above the grass, with its edges and underside visible. The arrow marker for the down exit sits on the platform surface. Foliage overlaps the platform edges in several places.

**Likely target:** Tree Top (map id 118067). I am fairly confident (about 85%) it is this room, since it is the viewed room and the only one captured. The "platforms" piece is most likely the square wooden floor tile of this room. I am less sure whether the nest, the stump, or the opening is part of the complaint (about 40%).

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Tree Top (118067) is drawn on a platform that reads as built into a tree, not as a plain square plank tile.
- Its one exit (down) keeps working and leads to the same room.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1536.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Question for the user (answered 2026-12-25)

- The square at Tree Top 118067 is the plank deck the code draws inside every room up a tree. No installed model is a round deck at room size (16 m): the woodsman lookout deck is 4.5 m across and 3.2 m tall, the elven talan is Lorien style, and the Eriador tree platform has a square deck too. Should the deck be redrawn in code as an irregular round platform of planks around a trunk, or should a new room-size platform model be made?

## User decision 2026-12-25

The user: "Make the platform not fully square, just look for better representation. Get inspiration in images ask tripo session for images"

## User decision 2026-12-25 (2)

The user: "Align with house kit session, may be it had something for the platform. I think we only need the base of the platform etc. The tree needs to be added separately. This is sort of a kit". Pictures: <storage>/readings/platform-1536/sheet.jpg (40 Tripo credits).

## User decision 2026-12-25 (3)

On the four idea pictures the user said: "But looks good to me". No single picture was named.

## User 2026-12-26

On the pictures of the deck with trunk and four boughs: "The platform - i do not really like this side \"antennas\", lets stick to just one central branch?"

## User 2026-12-26, which branch stays

Asked where the one that stays should stand: "I mean the main branch or main piece of the tree in the middle of the room, that one stays and may be bigger fuller and be the ceiling fir the room, if needed - tree goes futher up and covers the sky etc"

## Status 2026-12-26

Fixed on mapedit/1536-deck-1226 @ 2b746d9736, waits for the second review, landing and the bake. The deck has one central tree; trunk and boughs are one whole piece that never opens, the leaves do (user: 'Keep it whole'; 'the trunk of the tree is split in pieces. Fixable?'). Captures of 118067, 109989 and 1379 looked at. Gate: only named_trees_smoke red, on main f1f09e6ed2 too. Open: the tree is squashed on one axis in half-size rooms 2734, 2735, 17171, 17175, 22618, 110296.

## Independent review 2026-12-26 · 2b746d973612 · deck-reviewer-1226

- reviewer: deck-reviewer-1226
- model: opus
- day: 2026-12-26
- sha: 2b746d973612
- verdict: land
- check: tree_deck_set_smoke
- remaining: bake; mallorn trunk still opens 6.4 over the boards in Lorien (runtime follow-up); boughs look
- source: <storage>/topics/mapedits-1226/review-1536-second.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Follow-up 2026-12-26

The deck branch f76642c911 (replaces 2b746d9736, one lint line) is in bake nb1226. The follow-up mapedit/1536-mallorn-1226 @ 48eea8ff58 is handed over to land after it, no bake of its own: the mallorn trunks of Lorien no longer open 6.4 over the boards and no inner wood shows through the bark. Reviewed (land), gated, pictures of 22494, 22498 and 118067 looked at.

## Picture 2026-12-27

Seen on main 7f21d64c93, rented run main-1226-235323-2308803, pictures <storage>/ticket-shots/mapedits-1227/: deck-in.png, deck-low.png (118067), lonely-in.png (22494), talan-in.png (22498): ragged railed deck with one whole tree through it; in Lorien whole pale trunks through eight-sided boards, no split trunk. Left: a few large loose leaf cards hang by the trunk of 118067 seen from inside; bush leaves poke through the boards of 118067 and 22494.

## Independent review 2026-12-27 · 48eea8ff58 · landed-reviewer-1227

- reviewer: landed-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: 48eea8ff58
- verdict: hold
- check: tree_deck_set_smoke
- remaining: leaf-coloured triangles stay on the trunk piece when the crown opens (118067 from above)
- source: <storage>/topics/mapedits-1226/review-landed-1227.md
- holders: landed-reviewer-1227
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Leaves 2026-12-27

mapedit/1536-leaves-1227 @ 04e9d0018d: the trunk piece keeps wood only (oak 4419 to 4105 triangles, mallorn 4083 to 4065); 7 smokes green, in review. Then a picture of 118067, 22494, 22498 (views ready: arch storage/tmp-mapedit-shots1536.sh). To look at: whether the bare twigs left read as the antennas the user disliked.

## Independent review 2026-12-27 · 04e9d0018d · leaves-reviewer-1227

- reviewer: leaves-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: 04e9d0018d
- verdict: hold
- check: tree_deck_set_smoke
- remaining: the leaves saved as wood in the oak model itself; the runtime rule goes
- source: <storage>/topics/mapedits-1226/review-1536-leaves.md
- holders: landed-reviewer-1227, leaves-reviewer-1227
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Oak corrected 2026-12-27

mapedit/1536-leaves-1227 @ a72ea947f4: 345 leaf faces moved from the oak's wood to its leaf surface in the model itself; the runtime rule is gone; 10 of 10 tests green with the new file; <storage>/mapedit-1536-oak/pics/compare.png: no sheets hang, trunk whole, closed crown as before. MUST NOT land before the store push of <storage>/mapedit-1536-oak/ (Tree_Broad_Oak.res, inputs.zip), which waits for FEAT.776's store record (bake/nb2-all-1226) on main. Other crowns with sheets in their wood are listed in the worker's report; none is a platform tree. For the user to judge: the thin bare twigs of the open crown.

## Review of the oak 2026-12-27

Model files cleared for upload (<storage>/topics/mapedits-1226/review-1536-oak.md): only the oak differs, 345 faces moved, none lost, original recoverable. Before PLEASE LAND: store push, leaf_crowns.py record, data/store.json and data/asset-provenance.json on the branch, smokes and gate on that tip.

## Landing 2026-12-27

Store push done (store 3325c512; now 4d955a6a with the orc palisade). It lands with feat/orc-palisade-776-1227, which contains cee171a32c, in the second bake. Its own landing gate was refused (packs not on the rented machine), so it counts as not run.

## Forest pictures 2026-12-27

@ cee171a32c, storage/ticket-shots/mapedits-1536-forest-1227/. From the ground (2989 low) the oaks look right. From above, pale leaf-shaped gaps with the ground's colour in the crowns: cause open, compared with main next. On the deck 118067 a few dark leaf pieces of the crown below come through the boards: also to compare.

## Deck compared 2026-12-27

118067 deck-in, main 7f21d64c93 against cee171a32c: the pale plates round the open trunk are gone. The dark leaf pieces through the boards at the south edge are on both, so not from the oak: the crown under the deck reaches through it; still to mend. The forest gaps may be palette_canopy_body.gdshaderinc's leaves_out() opening over the player; main's picture decides.

## Oak cleared 2026-12-27

2989 from above, main @ 27155dae67 (old oak, its plates still seen at 118067) against cee171a32c: the same gaps in the crowns, so they are the crown opening over the player, not the oak. storage/ticket-shots/mapedits-1536-forest-main-1227/. Left: the dark leaf pieces through the deck's south edge (older than this change).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
