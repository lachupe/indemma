---
id: "MAPEDIT.1367"
kind: "mapedit"
status: "blocked"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "e7346fae8624b35b653607ba2a50653f"
requested_at: "2026-12-05T01:25:10Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Reserved by House kit (agreed with Mapedits and Stabilize, 2026-12-24); work starts after the cities package has landed"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-23T23:56:27Z"}
---

# MAPEDIT.1367 — hanging rivendell bridge and huge cliffs around. The city is quite invisile from the outside. May be

## Request and captured context

```json
{
  "context": {
    "current_room": "7491",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7491"
  },
  "created_at": "2026-12-05T01:25:10Z",
  "description": "hanging rivendell bridge and huge cliffs around. The city is quite invisile from the outside. May be the river does not have to be that low?",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 293926,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 83.3,
      "looking_down_degrees": 17.3,
      "position": [
        5713.75,
        21.83,
        664.84
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "e7346fae8624b35b653607ba2a50653f",
  "rooms": [
    {
      "authored": {
        "centre": [
          387,
          -78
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
          387,
          -78,
          5.8695650100708
        ]
      },
      "key": "mume:7711490",
      "map_id": "7491",
      "mmapper_cell": [
        387,
        -78,
        0
      ],
      "name": "High Moors"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:25:18.448Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly east (heading 83.3°, i.e. north is up on the map and the view points almost due east), tilted down about 17° from a height of about 22 units. The captured room is High Moors (map id 7491), but the camera position (5713, 22, 665) does not match that room's display position (387, -78), so I cannot confirm which room the player stands in or looks at. The camera is likely far from 7491.

**2. What is drawn:**
- **Centre:** a stone arch bridge with pale, mortared blocks, spanning a deep gap from the left cliff to the middle distance. At its left end is a grey wooden or timber structure (a tower or scaffold) fixed to the cliff face.
- **Left and right:** near-vertical grey rock walls, very steep and tall. The left wall has pale, feathery plants and tan rock outcrops at the top.
- **Far centre:** a grey, translucent, flat slab or mist plane below and behind the bridge, with a faint "Rivendell" label on it.
- **Water:** greenish-brown water in two pools at different heights. The far pool sits at mid-height behind the bridge; a larger near pool lies in the lower third of the picture, with white foam streaks.
- **Foreground:** a flat grey ledge with tan and brown boulders, pebbles and small plants at bottom left and bottom centre.
- **Figure:** a tiny red figure stands on the far pool's edge, near the top centre.
- **Labels:** "Mirkwood" floats at the top right; "Rivendell" is faint at mid-centre.

**3. What looks wrong against the request:**
- The request says the city is hard to see from outside. The area behind the bridge is a flat grey plane and fog, with no buildings or city structures visible. This is the main mismatch.
- The request asks whether the river is too low. The near water sits far below the bridge, roughly 60% of the picture height down, while the far pool is at a different level. The river looks deep and possibly stepped.
- **Also seen:** the grey translucent plane behind the bridge looks like a placeholder or fog panel; the bridge's left support appears to hang on the cliff with no visible ground under it; foam streaks float over the water edge.

**4. Likely target:** Rivendell (named in the picture, not a captured room id) is most likely the subject. The only captured room is High Moors, 7491, which is probably not the viewed area. Confidence in that link is low; I have no room ids for Rivendell or Mirkwood.

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1367.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Exterior reference, 2026-12-15

See the [Rivendell brief](../../../plan/rivendell-art.md) for the user's separate valley reference, the room descriptions and the changed height differences around the original house shelf. Check the bridge contacts and the view into the bowl west of the falls before changing river levels. This is design evidence only. The original request and its visual acceptance remain open.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: raise the river a bit. Direction: the Bruinen sits higher in Rivendell's gorge so the city and its bridge read from outside; start with a hand height line near 7491 and judge it on a picture.

## Note 2026-12-22

2026-12-22, the user: the valley is too deep and a huge cliff; the whole placement of the miniature is now FEAT.733, the first part of Rivendell. Judge bake1300's raised river as its starting point.

## Status 2026-12-23

Looked into today; it waits on FEAT.733 (the valley of Rivendell). river raised (6969 8.49 ... 6303 4.40)

## Aligned with House kit 2026-12-24

House kit takes this (board b7f5e1fe8dc4); nobody else starts it.

## Note 2026-12-25: a softer, wider valley

2026-12-25, the user: "We wanted to improve the way the valley looks. Right now its one full cliff sides drop. It should be something softer. I guess the highmoors as well as rivendell as soft of on a plateu. So the drop from high moors to the valley shouldn't be as dramatic as now. Then the valley should be a bit widers, so that we can place noticable houses and the bridge etc. It has to somehow work with a room of almost full side dropping water, then our miniature with the river flowing, then rapids afterwards." This replaces the raised rims of 2026-11-30; the falls stay high. Plan: storage/topics/feat-633/review-43/claude-1221/valley-plan-1225.md. Asked: move the southern moor one cell south, or slopes only.

## Decision 2026-12-25: a third of a room on each side

2026-12-25, the user's decision: "One square is one full room size? I'd prefer to extend north and south at the same time and at best 1/3 of the room size". Read as: 119699 (north) and 7487 (south) give up about a third of their depth to the valley, no room moves a cell; the valley at the miniature goes from 16 to about 27 units.
