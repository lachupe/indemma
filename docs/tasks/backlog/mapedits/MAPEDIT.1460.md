---
id: "MAPEDIT.1460"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "4d6ce1f63087d4016c50ae310e469c54"
requested_at: "2026-12-17T21:21:21Z"
follows: "MAPEDIT.1409"
verification: {"visual": "Pier at 110713 moved south and room down squeezed north"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["273c594b-97fc-5638-8515-4529bff7ca6e", "House kit", "agy-ca702afd", "c6c9811a-82aa-45a9-bad3-5069b77dd55f"]
stage: "in-progress"
branch: "mapedit/1222-pier-cavern-1222@1bf6154ddd"
worktree: "mume3d-me1221pkg"
stage_note: "the user assigned it to House kit, lands with its work"
assignment: {"session": "273c594b-97fc-5638-8515-4529bff7ca6e", "name": "House kit", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1222-pier-cavern-1222@1bf6154ddd", "started": "2026-12-23T11:07:42Z"}
---

# MAPEDIT.1460 — move the pier more to the south, to the ground (almost) and room down shall be squeezed in with it t

## Request and captured context

```json
{
  "context": {
    "current_room": "110713",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110713"
  },
  "created_at": "2026-12-17T21:21:21Z",
  "description": "move the pier more to the south, to the ground (almost) and room down shall be squeezed in with it to the north",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 55198,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.6,
      "looking_down_degrees": 57.4,
      "position": [
        398.59,
        35.66,
        863.55
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "4d6ce1f63087d4016c50ae310e469c54",
  "rooms": [
    {
      "authored": {
        "centre": [
          51,
          -87
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          51,
          -87,
          0.797173917293549
        ]
      },
      "key": "mume:12784833",
      "map_id": "110713",
      "mmapper_cell": [
        49,
        -94,
        0
      ],
      "name": "Narrow Pier"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:21:26.942Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost straight north (heading 0.6°) and tilts 57.4° down, at about 36 units high. The viewed room is Narrow Pier (map id 110713), which is the current room. The pier is the main subject at upper centre.

**2. What is drawn:**
- **Pier:** A brown, striped plank deck runs roughly east-west across the upper-middle of the view, above water. Its deck is raised on round wooden posts, with the posts standing in the water.
- **Figure:** A dark figure stands near the centre of the deck, with a cyan ring under it.
- **Water:** Blue water surrounds the pier to the north, west and east.
- **Ground:** Pale sand lies south of the pier and along the south and east edges of the view. The shoreline runs under the pier's south side.
- **Props:** Dark barrels or rocks sit at the pier's south-west corner and on the east side. Wooden crates lie under the west end. A grey stone slab floats on the water to the north-west.
- **Other buildings:** Low stone walls and small white-roofed pavilions are on the sand to the south-east. A boat sits on the sand at bottom-left, and another shape lies at bottom-centre.
- **Outline:** Thin yellow lines form a triangle at the pier's east end, over the water.

**3. What looks wrong against the request:**
- The request asks for the pier to move south onto the ground. Currently the pier's southern posts stand in the water at the shoreline, so the deck is still over water and not resting on land.
- The request asks for the room "down" to be squeezed in to the north. No room labelled "down" is captured or visible, so the picture cannot confirm this.

Also seen:
- The yellow triangle outline at the east end appears to be a marker, not pier geometry.
- The grey stone slab north-west of the pier seems detached and floating.

**4. Likely target:** The request most likely points at Narrow Pier (110713). I am fairly sure of this, since it is the only captured room. The "room down" that should be squeezed in is not in the context, so I cannot give its name or id.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Pier at 110713 moved south toward ground and room down squeezed in to the north via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1460.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Question for the user

- Moving Narrow Pier 110713 to storey 0 ([51,-87.25], size [1,0.5]) and squeezing Shallow Shoreline 110704 to [51,-86.75] places 110713 between 110704 and Sandy Beach 110563 (51,-88,0), which hand_exits_meet refuses (separating 110563 <-> 110704 north). Should we keep 110713 on storey 1, or re-lay out 110563/110704/110713 together?

## Carried over from MAPEDIT.568 (2026-12-21)

The user: "make the pier smaller, make it take like 0.5 southern part of the room", beside the later "move the pier more to the south". Capture rooms 110704, 110637, 110713. MAPEDIT.568 also covered Broad Pier 110637, already held but never looked at: include it in the picture.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1353 (A dry room over a water room in the same cell counts as two rooms in one cell), and this ticket waits for it.

## Written, not proved, 2026-12-22

Branch mapedit/1222-pier-cavern-1222 @ b6b6333509 (Refs, one commit): 110713 at [51,-87.25,0], size [1,0.5], and HS.1065 (deck 0.5, author the map-edit package). Rehearsal, exits guard and Python hand-data tests pass. NOT done: the land solve (steps 3, 3r, 5; the trial takes the bake lock, so run it when no bake is near), verify --stage=land, tools/found_refresh.sh (found.json is stale with it and the bake refuses), a review, a gate. Not fully what the user asked: 110704 keeps its whole cell and runs on under the pier, it is not squeezed into the north half; that needs the user's look or another layout. Not in the next bake. Files: <storage>/mapedit-batch/1221/pier/ (trial2.sh, check.sh, cmp.py, cavern-1335/).

## Written, not proved, 2026-12-22

Correction: the branch now stands on main 89cca6448a, mapedit/1222-pier-cavern-1222 @ 1bf6154dddf74501ab8858059d3994aa77a6c176 (it replaces b6b6333509; the four files are unchanged).

## Assigned to House kit, 2026-12-23

The user, 2026-12-23: "Assign this to House kit session, to make sure it fits and also make sure it lands together with his stuff". Branch mapedit/1222-pier-cavern-1222 @ 1bf6154dddf74501ab8858059d3994aa77a6c176, worktree mume3d-me1221pkg on the test machine. Merge check 2026-12-23: clean with main be9342e04f at the text level; one conflict, data/overlays/heights_hand.json (its row HS.1065), with each of feat/havens-rivendell-1223, mapedit/elven-hand-rows-1223 and mapedit/havens-heights-1223. Still to do: make it fit (Shallow Shoreline 110704 keeps its whole cell under the pier; the user asked for it squeezed in to the north), steps 3, 3r and 5, verify --stage=land, found refresh, review, landing gate, picture with Broad Pier 110637.
