---
id: "MAPEDIT.1019"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "7c9c9544-631c-59f0-8b4a-404938212f80"
request_id: "acc070f17580a3870d5c908fc4c00aed"
requested_at: "2026-11-18T23:46:05Z"
review: {"reviewer": "Carrock second review", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "a9c86c96a9d3", "verdict": "land", "check": ["arrival_spots_smoke"], "remaining": "bake; pictures; step 2 (flat top, climb, cave mouth, two walks round the rock)", "source": "<storage>/mapedits-1227/ten/review-1019-b.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227", "d168e386-1efa-4b99-888d-e750baee4f8e", "mapedit-1019"]
stage: "handed-over"
branch: "mapedit/1019-carrock-1228@12db41d7c521a49bac181e7482406c151bce97ec"
worktree: "mume3d-mapedit-1019-carrock-1228"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "7c9c9544-631c-59f0-8b4a-404938212f80", "machine": "archalpha", "worktree": "mume3d-mapedit-1019-carrock-1228", "branch": "mapedit/1019-carrock-1228@12db41d7c521a49bac181e7482406c151bce97ec", "started": "2026-12-29T06:19:51Z"}
---

# MAPEDIT.1019 — mmm, landmarks, this needds to be much, much higher and special

## Request and captured context

```json
{
  "context": {
    "current_room": "9606",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9606"
  },
  "created_at": "2026-11-18T23:46:05Z",
  "description": "mmm, landmarks, this needds to be much, much higher and special",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "acc070f17580a3870d5c908fc4c00aed",
  "rooms": [
    {
      "authored": {
        "centre": [
          493,
          -61
        ],
        "frame": "space:a-path-starting-at-the-foot-of-the-carrock",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          493,
          -62,
          2.21807074546814
        ]
      },
      "key": "mume:13024052",
      "map_id": "9606",
      "mmapper_cell": [
        496,
        -58,
        1
      ],
      "name": "Atop the Carrock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:46:10.700Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked: Atop the Carrock 9606 is a storey-1 room squeezed over its foot (space:a-path-starting-at-the-foot-of-the-carrock) at 10.2, about one unit over the land; data/overlays/survey_curated.json already notes "the rock itself wants hand-built terrain". A landmark rock (a model or a hand-built rock with sheer sides, a cave in its base, carved steps), not a bump to remove; not fixed here.

## The user's decision, 2026-11-27
The Carrock, option 1 (one room, 9601 moved beside it) or option 2 (1.5 rooms, 9601's foot and 9606's top both on the model): "Depends on
the model. I don't know. Try option 1 first."

Waits on model: building:carrock-great-rock (docs/model-requests.md: made, not installed; it needs a bed of several cells and `gem_fit.py` stops on its atop room). Worker me-1201d, 2026-12-01: the user's option 1 is placing that model with 9601 beside it, a place-assets job once it is installed; no hand edit here.

## Model plan (2026-12-11)

- Thing: `building:carrock-great-rock`
- Classification: ALREADY-WANTED
- Place: map room 9606 Atop the Carrock and 9601 beside it (the Northern Anduin Vale)
- Culture: Eriador / Anduin vale (a great natural rock, Beorn's landmark)
- Tone: massive, natural, lone, windswept
- Existing models checked: request list row building:carrock-great-rock (made, keep/meshy/places-1/carrock.glb, 19,782 triangles, not installed: 27 x 28 m at the approved 24 m height on a one-cell bed); gem study the-carrock
- Verdict: Row exists (made, place study already done); the user chose option 1 on 2026-11-27. A bed of several cells and a decision are needed: asked in QA-ASK-USER.
- Importance: P1

## Map-edit package 2026-12-21

It waits for a model. 9606. The model is made. `gem_fit.py` stops with a KeyError for 22617 on a bed of several cells, so the bed must be settled before it is installed.

## Session 2026-12-23

Cause (baked data): 9606 stood 1.25 over its foot 9601 (floors 10.16 and 8.91), the plain storey of a miniature's room; the great-rock model is made, not installed (bed of several cells, gem_fit KeyError 22617). Changed: hand top HS.1107 raises 9606 to about 24 over the foot (23.6 over 9600); branch claude/mapedit-1019-a535ba @ b38613dde8, not baked, not pictured. Missing: the 'special' part, which is the model (user's option 1); drop HS.1107 when the model carries the summit. Views: carrock:9606:orbit:45:0.35:40, carrock-east:9601:side:west:east, carrock-top:9606:eyes:90

## Lead 2026-12-23

HS.1107 (claude/mapedit-1019-a535ba @ b38613dde8) is held back, not collected: it lifts a room of half a cell 24 up, which would likely read as a plain pillar, with an unchecked climb. Preferred: install the finished model building:carrock-great-rock (needs a bed of several cells and the gem_fit.py fix).

## Status 2026-12-23

Looked into today; it waits on a model: a special bed of several cells, and the gem_fit fix.

## Session 2026-12-27

Checked with a stand-in piece, nothing changed: the gem_fit KeyError 22617 does not come back on today's main (rows without a plate are refused by R7 first). The made model is 27 x 28 m at 24 m high, its cell is 16 m. A bed of two cells takes in river room 8930 (four cells: also 8931 and the bank 9605); the bed rules forbid water and unnamed rooms under a bed. 9601's text puts the rock west of it, right in the path of the Great Anduin. Notes: <storage>/mapedits-1227/ten/work-1019.md.

## Question for the user

- The Carrock model is 27 m wide and its place is 16 m. Let the great rock stand out into the Anduin at full size, with the river flowing round it (recommended, as the room text says; needs a new rule for a rock standing in water), or keep it on its one place, as high but narrower?

## The user's answer, 2026-12-28

Asked "should the Carrock stand at full size out into the river, or be squeezed into its one room?" (recommended: full size): "I guess stand out?"
So: the great-rock model at full size (27 x 28 m, 24 m high), standing out into the Anduin, the river flowing round it.

## Full size measured, 2026-12-28

At 27 x 28 m no position keeps both river rooms beside the rock: the best one puts 30 % of 8930 and 88 % of 8931 under it, with gaps of
2.5 to 3.5 m; the others cut the river in two. At a footprint of 14 x 14 m both rooms stay about three quarters open. The climb from 9601
faces the right way at every size. Table: <storage>/mapedits-1227/ten/work-1019-full.md. Nothing is built.

Proposed: the same model at its full 24 m height and about 14 m wide (stretched, no credits), standing in the river. Mock from the
picture: <storage>/mapedits-1227/ten/carrock-wide-slim.png.

## The user's choice, 2026-12-28

Asked full height but half as wide, or full width with one river room as a narrow channel: "I cannot tell without looking at it. Do as recommended, i
will say if it fits". So: 24 m high, about 14 m wide, standing in the river. The look is not accepted yet: a picture goes to the user.

## Pictures of both widths, 2026-12-28

The real model stood in today's world without a bake (branch probe/1019-carrock-look-1228, never lands), left 14 m wide, right 27 m, both 24 m over
the foot: <storage>/mapedits-1227/ten/carrock-look.png. Seen: the narrow one reads as a thin needle, the full one as the Carrock; at full width the
river still runs past on the west, but the arm from the north-east is pinched between the rock and the bank.
The climb is not built: 9601 and 9606 are squeezed into one cell by the perch rule (S-9), so standing on the top needs a larger bake change; it waits
for the user's word on the look.

## Question for the user

- On the pictures: the Carrock at full width (recommended now that it can be seen), or half as wide?

## The user's choice, 2026-12-28 (size)

Shown the rock at two thirds of the size on the east bank beside the two earlier trials, the user: "I like the view of the last version the most". Taken as the newest trial: about 22 m long, 13 m thick, 16 m high (model scale 19.9 wide, 21.13 high), joined to the east bank, only its west side in the water. Position in the trial: 5.0 east and 7.0 south of the middle of 8930, foot 1.5 under it (probe/1019-carrock-look-1228 @ 87033a1436, views bank-*). Before, asked about the 27 m one: "Isn't it too big for 27m? Also it stands in the water." To build: the rock as a real place with the steps from 9601, the cave mouth of 22617 and standing on the top at 9606, then a bake and pictures.

## Two steps, 2026-12-28

Measured on the mesh: at the chosen size the footprint is 19.0 x 18.2 m along the map's axes (22 x 13 along the rock's own), its flat top 19.6 m2 lies over river room 8930's cell, 15 m west of 9601's middle. A gem gives an atop room only a height, no spot, so 9606 cannot be put there by the socket. Step 1: the rock alone as a floor socket on 9601, named rooms allowed under it, no land or water change. Step 2: 9606 standing on the top with the climb; needs a place for a room over another room's cell without land under it. Notes: <storage>/mapedits-1227/ten/work-1019-build.md.

## Step 1 built, 2026-12-28

The rock stands as a floor socket on 9601 over 8930, 8931 and a corner of 9605; people in those rooms are kept out of its footprint (eight boxes along the slab). Branch mapedit/1019-carrock-1228. The model is installed but not in the store: its props pack was last pushed by feat/havens-prop-review-1228 and fix/2191-level-error, both not landed; push after them, then gate, pictures, bake. Left for step 2: 9606 on the top with the climb, the mouth of 22617 at the rock's own cave, the walk 8930 to 8931 that still crosses the rock by 11.9 of 16.9 units.

## Note 2026-12-28

Step 1 (the rock) reviewed LAND at a9c86c96a9d3b4cece044aac9adecf771da35036; arrival_spots, architecture, gem_stand, gems_schema and occupant_spots smokes pass there. Waits for the store's props pack: the branch that pushed it (Improving visuals track) lands first, then merge main, push the model, gate, pictures, hand to Bake. Open for step 2: the flat top, the climb, the cave mouth, walks 8930-8931 and 8914-8930 round the rock.

## Independent review 2026-12-28 · a9c86c96a9d3 · Carrock second review

- reviewer: Carrock second review
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: a9c86c96a9d3
- verdict: land
- check: arrival_spots_smoke
- remaining: bake; pictures; step 2 (flat top, climb, cave mouth, two walks round the rock)
- source: <storage>/mapedits-1227/ten/review-1019-b.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
