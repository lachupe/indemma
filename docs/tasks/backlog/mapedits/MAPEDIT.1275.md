---
id: "MAPEDIT.1275"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f8278ca026032bf04c00ac508f6e411"
requested_at: "2026-11-28T00:48:14Z"
covered_by: "FIX.798"
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Claude Sonnet (mapedit refix 1227)", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "b75f9d4c5521 2026-12-28"
landed_work: "f88dbccdc578"
review: {"reviewer": "indemma-reviewer subagent", "model": "opus", "day": "2026-12-27", "sha": "da5880ab03", "verdict": "land", "check": ["active_area_smoke"], "remaining": "7c and 8t bake, then pictures of 14630 close and zoomed out", "source": "review subagent hand-back", "held_by": ["verify-reviewer-1225"], "answers": "The hold on e728fad3f4 (saplings in the far trees' pool) is met: planted as counted pieces", "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "landed": "b75f9d4c5521 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1275 — too few trees for the forest

## Request and captured context

```json
{
  "context": {
    "current_room": "14630",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14630"
  },
  "created_at": "2026-11-28T00:48:14Z",
  "description": "too few trees for the forest",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 224010,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 245,
      "looking_down_degrees": 34.5,
      "position": [
        5190.89,
        61.52,
        2095.25
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "5f8278ca026032bf04c00ac508f6e411",
  "rooms": [
    {
      "authored": {
        "centre": [
          348,
          -167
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
          348,
          -167,
          7.47282600402832
        ]
      },
      "key": "mume:10689569",
      "map_id": "14630",
      "mmapper_cell": [
        348,
        -167,
        0
      ],
      "name": "Sirannon Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:48:21.563Z"
  }
}
```

## What the picture shows

**View:** The camera stands well above and southwest of the scene, looking southwest (heading 245°, between south and west) and tilted down 34.5°. Height is about 62 units. The viewed room is 14630 "Sirannon Forest" (display position 348, -167, 7.5). The camera position is far from that room's display position, so I can't confirm from the camera alone that the view centres on it. The request and the viewed room make it the likely subject.

**What is drawn:**
- **Left foreground (west/near):** A huge tan-brown rock cliff face fills the left third, rising from bottom to top, with horizontal strata and cracks.
- **Centre and far (south/west, behind the cliff):** Grey-green sloped ground with scattered single trees: pines, broadleaf and small saplings. There are several clusters of larger dark-green trees on the right.
- **Right and upper right (east/north):** Open pale grey-green ground running toward a blue-green lake or river. Beyond it are green meadows, a few more trees and some rocky outcrops.
- **Middle-left:** A small dark figure stands near the cliff base. A low rock ledge or sloped bank runs along the cliff foot.
- **Bottom centre:** A large grey boulder with moss, and smaller stones at bottom right.
- **Bottom left:** A stone structure, possibly a small doorway or cave mouth, sits at the base of the cliff. It is dark inside.
- **Top left:** Dark trees on a plateau above the cliff.
- No labels are visible.

**What looks wrong against the request ("too few trees for the forest"):**
- The open central and right ground, roughly the middle third of the picture, is bare grey ground with only widely spaced single trees. That is where the forest should be dense.
- The tree spacing reads as scattered parkland, not canopy.
- The cliff in the foreground may be hiding part of the forest, though this is a guess.

**Also seen:** The large boulder and the stone doorway at bottom left look like unrelated props. The cliff-to-ground transition at the middle-left looks abrupt.

**Likely target:** Room 14630 "Sirannon Forest" (map id 14630), with the sparse open ground in its centre and right as the probable area. Confidence is moderate, because the viewed-room match depends on the viewed-room context rather than on the camera position.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> still like 3 trees

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1275.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 14630 still shows scattered single trees over bare grey rock with open ground round the player (14630-close, 14630-play-north), little denser than in the request picture

Look at: room 14630, the whole room

Pictures:
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1275/14630-player.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1275/14630-play-north.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1275/14630-play-south.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1275/14630-overview.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1275/14630-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked by the verification session on main 8cbc59f499. Right now: a few more trees and clumps than in the request picture. Still wrong: it does not read as a forest. Single trees stand far apart over bare grey rock and the middle is open (14630-close).

## Note 2026-12-24

mapedit/refix-h-1224: deep wood without under now lays low shrubs across the floor (step 1.1); cover_stage.fill no longer lends bare stone to FOREST rooms (14630 borrowed about half scree; needs a cover bake; regional blending may still show some scree near 14703). Tree count not raised: deep 14-16 is the user's 11-17 figure and trees cannot stand in the play disc; if it still reads sparse, more trees or saplings need the user's word. Unchecked: no tests, gate, bake or pictures run.

## Independent review 2026-12-25 · ee8f748283 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: ee8f748283
- verdict: hold
- check: test_cover_stage.py
- remaining: tree count not raised
- source: <storage>/verify-queue/review-mapedit-1225.md
- holders: verify-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 14630 has only a handful of small trees and some bushes on mostly open stony ground, not a forest (14630-close)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.1275/14630-close.png

## Question for the user

- 14630 still reads sparse with 14-16 trees, and your deep-wood figure is 11-17: may it go above 17 trees, or get saplings?

## User answer 2026-12-27

The user, 2026-12-27, asked whether 14630 may go above 17 trees or get saplings: "Add saplings. Keep 11-17 full trees and fill the gaps with saplings and undergrowth." Saplings and undergrowth do not count toward the 11-17. Relayed by the session that started this work. Bake needed: yes (room dressing is baked), picture after the bake.

## Independent review 2026-12-27 · da5880ab03 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: opus
- day: 2026-12-27
- sha: da5880ab03
- verdict: land
- check: active_area_smoke
- remaining: 7c and 8t bake, then pictures of 14630 close and zoomed out
- source: review subagent hand-back
- held_by: verify-reviewer-1225
- answers: The hold on e728fad3f4 (saplings in the far trees' pool) is met: planted as counted pieces
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
