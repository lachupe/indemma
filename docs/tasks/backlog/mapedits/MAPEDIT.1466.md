---
id: "MAPEDIT.1466"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "0ccc4c3e9ce3179c18badec7b2e08609"
requested_at: "2026-12-17T21:45:26Z"
follows: "MAPEDIT.1302"
verification: {"visual": "Verify requested layout/visual fix in reported room after bake"}
topic_plan: "self"
fast_check: "place_by_hand.py check and unit tests"
deep_check: "visual capture of reported room after bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "4f28f4b5-6acd-4b5f-81db-6cff9796a321", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "House kit", "Mapedits", "aacc0cba-5f5b-458b-88db-99450d2a6606", "agy-ca702afd", "mapedit-1466"]
stage: "in-progress"
branch: "feat/house-kit-all-1223"
worktree: "mume3d-fornost-walls-1223"
stage_note: "Assigned to House kit by the user, 2026-12-24; not started; branch and worktree are placeholders for House kit to change"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-fornost-walls-1223", "branch": "feat/house-kit-all-1223", "started": "2026-12-24T19:34:14Z"}
---

# MAPEDIT.1466 — This doesn't really work. This likely has to be an actual full ruined cottage, built using new kit

## Request and captured context

```json
{
  "context": {
    "current_room": "9188",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9188"
  },
  "created_at": "2026-12-17T21:45:26Z",
  "description": "This doesn't really work. This likely has to be an actual full ruined cottage, built using new kit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 266526,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 346.6,
      "looking_down_degrees": 28.7,
      "position": [
        7220.21,
        21.75,
        343.5
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "0ccc4c3e9ce3179c18badec7b2e08609",
  "rooms": [
    {
      "authored": {
        "centre": [
          477,
          -55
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
          477,
          -55,
          2.17900824546814
        ]
      },
      "key": "mume:13285196",
      "map_id": "9188",
      "mmapper_cell": [
        477,
        -55,
        0
      ],
      "name": "Ruined Cottage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:45:34.723Z"
  }
}
```

## What the picture shows

**View:** The camera looks north, slightly west (heading 346.6°), tilted down about 29° from a height of roughly 22 units. The viewed room is 9188 "Ruined Cottage", and the player's figure stands on its near (south-west) edge.

**What is drawn:**
- **Ground:** Pale olive-green grass with dense tufts covers the whole area. Under the ruin the ground is a lighter sandy-beige flat patch.
- **Ruin:** Four upright posts or pillars mark the corners of a rectangular footprint. The left-near and right-near posts are solid grey. The far (north) posts are faint, translucent brown. Semi-transparent brown wall segments run along the north and north-west, and a larger faded brown outline curves further north and east.
- **Floor:** Flat grey slabs lie inside the footprint, near the middle-left.
- **Figure:** A brown hooded figure stands at the near-left corner, with a cyan selection ring at its feet.
- **Props:** A large tan-and-grey boulder and a stacked stone block sit to the far left. A low stone wall fragment and dark dead shrubs lie bottom-left. A mossy rock pile with olive shrubs lies bottom-right.
- **Labels:** None visible.

**What looks wrong against the request:** The request says this "doesn't really work" and should be "an actual full ruined cottage, built using new kit." The room currently reads as a bare set of posts with faded, partial walls, not a cottage. There is no roof, no closed walls on the south and east sides, and no doorway. The walls that exist are ghosted and do not form an enclosed building.

**Also seen:**
- The translucent north walls look like floating or placeholder geometry, and they overlap the posts.
- The grey floor slabs seem to sit loose rather than belonging to a structure.
- The area around the ruin is open grass with no boundary.

**Likely target:** Room 9188 "Ruined Cottage" (map id 9188). I am fairly confident (high), because it is both the current and viewed room and the request names a ruined cottage.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 9188 renders as a proper full ruined cottage using the kit.
- Capture rooms: 9188

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1466.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.683 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Needs House kit; nothing changed, no commit. 9188 draws the Ruined_Stone_Cottage shell (census line; it offers the south doorway, so no kit design is tried). The kit's ruin type fits: design ruin-stone-old-0.0.front builds in memory. Missing: (1) House kit builds data/house_kit/plain/ruin-stone-old-0.0.front.json (tools/house_lab/plain_houses.py, then tools/model_doors.py); (2) a way to ask for it: house_model hand lines refuse kit .json (overlay_check.valid_house_model, overlay_schema.gd). FEAT.683 (burned, doorless ruin) is not needed. View: m1466:9188:orbit:180:0.6:30

## Status 2026-12-23

Looked into today; it waits on House kit: the roofless ruin house.

## Assigned to House kit 2026-12-24

The user, 2026-12-24: 'Ahhh, ssign this one to the house kit'. Nothing was changed or committed. Read in code at 78072aa581, nothing run: (1) design ruin-stone-old-0.0.front is what 9188 needs and its file is not in data/house_kit/plain/ (tools/house_lab/plain_houses.py, then tools/model_doors.py). (2) A house_model hand line refuses a kit .json in bake/layout_py/overlay_check.valid_house_model and src/shared/map/overlay_schema.gd; the census line in data/overlays/house_census.json (Ruined_Stone_Cottage.glb) is what draws today, and a hand line overrides it. (3) Past the validators, door_models.standing_for takes a hand model as given and map_roof draws plans under PLAIN_FOLDER; not tested. (4) tests/test_layout_pieces.py Freshness asks every house_model a layer names to be in the layout step's data. (5) Not checked: the round table and broken north fireplace (the ruin type has no chimney), the footprint against hill and neighbours, the orcish_hewn side kit. Needs a later bake. View m1466:9188:orbit:180:0.6:30
