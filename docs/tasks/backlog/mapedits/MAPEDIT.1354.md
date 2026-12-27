---
id: "MAPEDIT.1354"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits 1226"
request_id: "d3410809a37f2027766a7c4de4a70309"
requested_at: "2026-12-02T22:38:35Z"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Mapedits 1226"]
stage: "in-progress"
branch: "mapedit/1536-deck-1226"
worktree: "mume3d-tree-deck-1226"
stage_note: "the tree through the deck (MAPEDIT.1536) is the piece it lacked; decide on its picture"
assignment: {"session": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "name": "Mapedits 1226", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-tree-deck-1226", "branch": "mapedit/1536-deck-1226", "started": "2026-12-26T00:05:01Z"}
---

# MAPEDIT.1354 — no quite on a branch and a cut in half by the platform

## Request and captured context

```json
{
  "context": {
    "current_room": "109989",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109989"
  },
  "created_at": "2026-12-02T22:38:35Z",
  "description": "no quite on a branch and a cut in half by the platform",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 262554,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 340.8,
      "looking_down_degrees": 25.6,
      "position": [
        3588.97,
        12.29,
        2395.27
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "d3410809a37f2027766a7c4de4a70309",
  "rooms": [
    {
      "authored": {
        "centre": [
          250,
          -184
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
          250,
          -184,
          1.1204993724823
        ]
      },
      "key": "mume:1230253",
      "map_id": "109989",
      "mmapper_cell": [
        250,
        -184,
        0
      ],
      "name": "On a Branch"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.561Z"
  }
}
```

## What the picture shows

**View:** The camera stands at height 12.29, looking north-northwest (heading 340.8) and tilted down 25.6°, with a 40° field of view. The viewed room is 109989 "On a Branch", and the player stands in it near the centre of the picture.

**What is drawn:**
- **Ground in the viewed room:** a pale grey-green patch of ground, lit by a glow, where the player stands near the centre. It is roughly at the level of the wooden deck.
- **Platform:** a large brown wooden deck with plank texture fills the middle and right of the view. It extends well beyond the player's patch, toward the far trunk and to the lower right.
- **Tree:** a massive trunk with exposed roots sits north (far, upper centre-right), with a dark hollow at its base.
- **Branch:** a long brown horizontal limb runs across the upper part of the picture, from the left edge past the trunk to the right edge, passing above and behind the platform.
- **Foliage:** dense dark-green leaf clusters frame the left side and the lower-right foreground.
- **Props and exit marker:** grey stone slabs lie on the grass at the lower left of the deck. A small white downward arrow sits on the grass near the bottom centre, toward the camera (probably the south exit, a guess).
- **Figure:** the player is a small dark figure with a red head, with a cyan ring under them.

**What looks wrong against the request** ("no quite on a branch and a cut in half by the platform"):
- The platform is a large, flat wooden deck that spreads across the branch area. It seems to slice the branch's visible span, so the room reads as ground on a deck rather than a spot on the branch.
- The player's own tile is grey-green ground, not branch wood, so the room is not visibly "on a branch".

**Also seen:** grey stone slabs that look like floating or sunken pieces on the grass; foliage that overlaps the trunk and the branch.

**Likely target:** room 109989 "On a Branch" (high confidence, it is the viewed room). The platform piece and the branch are the most likely pieces the request means (moderate confidence; I cannot confirm the exact geometry from the picture alone).

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1354.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1367 (The land rises under a room up a tree, so a branch stands on a hill), and this ticket waits for it.

## Status 2026-12-23

Looked into today; it waits on FIX.1367 (land under a room up a tree). NOT fixed: 109989 floor 5.02, land 4.8-5.7 under it; garden 109990 at -0.02

## Measured 2026-12-26

On the bake of 12-25 the land under 109989 is 0.5-2.5 and the deck's floor 4.7: the hill that cut the room is gone since FIX.1367. What is left is the square platform with no branch, which mapedit/1536-deck-1226 replaces (ragged board deck, trunk and boughs round it while inside).

## Picture 2026-12-26

With mapedit/1536-deck-1226 the platform is a ragged deck with a branch rail and no land cuts it. It still is no branch: the room's own trunk and boughs, tried beside the deck, read as bare horns and were taken out. Needs a tree piece to stand by the deck. <storage>/ticket-shots/mapedits-1226/deck-branch.png

## Status 2026-12-26

NOT fixed yet, partly improved on mapedit/1536-deck-1226 @ 2b746d9736 (MAPEDIT.1536, waits for the bake): the room is a railed deck with one whole tree through its boards and stands clear of the ground, seen in a capture of that branch. Still wrong in the same picture: the deck's back edge cuts into the old hollow trunk north of it, and the ground under the deck (garden 109990) shows as a dark square. Look again after the bake.

## Picture 2026-12-27

Seen on main 7f21d64c93, rented run main-1226-235323-2308803, pictures <storage>/ticket-shots/mapedits-1227/: branch.png: NOT fixed: the garden 109990 under the platform is a flat dark rectangle one room large; cause being looked for (<storage>/topics/mapedits-1226/dark-square-1354.md). The deck itself is whole and the tree stands through it; its back edge still meets the hollow trunk (109988).

## Cause 2026-12-27

The dark square is FIX.1980 (27 rooms up a tree cut a hole in the land under them), being fixed on fix/land-under-tree-rooms-1227, no bake needed. This ticket waits for its picture.

## Picture 2026-12-27 (2)

With FIX.1980 the dark square under the platform is gone (<storage>/ticket-shots/fix1980-1227/branch.png). Left: the deck's back edge meets the old hollow trunk of 109988 (its doorway: FIX.1626, waits for a decision). Look again once FIX.1980 has landed.
