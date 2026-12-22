---
id: "MAPEDIT.194"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9186dd44d61e4722b813eee3b29550c1"
requested_at: "2026-10-31T12:17:38Z"
closed: "2026-12-12"
---

# MAPEDIT.194 — Blue Mountains #543 area needs re-layout. Screenshot showed character stuck in the up exit (ladder).

## Request and captured context

```json
{
  "context": {
    "current_room": "543",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "543"
  },
  "created_at": "2026-10-31T12:17:38Z",
  "description": "Blue Mountains #543 area needs re-layout. Screenshot showed character stuck in the up exit (ladder).\n- Exit down: much steeper; currently only ~0.5 unit drop.\n- Exit up: shift west or east of the cave to the south. The cave can become just an entrance drawn on the southern wall, i.e. an opening in a monolith wall.\n- Upper room (up from 543): move a bit south and squeeze together with its southern room. Both sit up+south of 543, on top of the monolith block below them (the block containing the entrance).\n- Room 554: needs a slope going up to its northern room.\n- Rooms 555 and 554 (names read as a grove): their descriptions say there is a hill to the north and something similar to the south. None of this is visible on the map. Restore terrain hints from descriptions; investigate why such hints went missing (likely systemic).",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9186dd44d61e4722b813eee3b29550c1",
  "rooms": [
    {
      "authored": {
        "centre": [
          39.0,
          -51.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          39.0,
          -51.0,
          0.0
        ]
      },
      "key": "mume:8998838",
      "map_id": "543",
      "mmapper_cell": [
        39,
        -51,
        0
      ],
      "name": "Blue Mountains"
    },
    {
      "authored": {
        "centre": [
          39.0,
          -53.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          39.0,
          -53.0,
          0.0
        ]
      },
      "key": "mume:6447809",
      "map_id": "554",
      "mmapper_cell": [
        39,
        -53,
        0
      ],
      "name": "Grove of Rowans"
    },
    {
      "authored": {
        "centre": [
          38.0,
          -53.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          38.0,
          -53.0,
          0.0
        ]
      },
      "key": "mume:11456213",
      "map_id": "555",
      "mmapper_cell": [
        38,
        -53,
        0
      ],
      "name": "Outside a Grove"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_west_lhun.json. 744 and 745 squeezed into the cell south of 543 a storey up (on the mine's block); 554 north meets 745 (the slope); 543's south way into the mine drawn on the rock (door_looks inlay, no model), freeing the way up; HS.101: 543 at least 3 over 542 (the way down). Side lines: 555 north a slope (the hill), 555 and 554 south rock (the ridge). Heights and sides show after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: a thin yellow line from 744's south door straight south through 745): it is the exit line (src/runtime/world/exit_lines.gd, the ochre MMapper-style line for a way that jumps) of 745's south way to Grove of Rowans 554. 745 stands on storey 1, 554 on storey 0 in the world frame, so the way is no step the window shows (ExitLines.jump(): RectIndex.stair_across() is never true in the world frame) and a line is drawn from 745's south side to 554 and fades in its middle. It was drawn before the batch too (same room pair, the base proofs hold the arrow); the squeeze only moved its start next to 744's door. Not a layout fault; no spec change. Options for the user: the Map menu's "Exit lines" hides it; a code change would make the one-storey step down from a raised world room to the room across its side no jump. Visual acceptance: pending.

Review round 2 (the user: "Not sure why there is still this arrow drawn. The room to the north shouldn't be much higher"): 744 and 745 on storey 0 (spec hand_20261031_west_lhun.json); geo: 744/745/543/554 ways all beside, the arrow census lists no arrow there. A long ochre line with an arrowhead from 543's south door southwards is still drawn in the render (round3/layout/543-play.png): not an arrow of the census, cause open (the crossing 545 north to 543 of the mine instance?).

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): checked against the review pages: the ochre line from 543's south door is not in main's captures nor in the arrow census (297 arrows before and after, none new) after the openings render, so no change; added HS.600 (745 at least 3 over 554, a slope up from the grove, it stood 0.4 over it) and HS.601 (744 over 745, the slope runs up to the north); 543's way down already 4.8 (HS.101). Heights show after the next bake. Undo: drop HS.600, HS.601. Left: why the descriptions' hills and ridges never reached the map (systemic: terrain hints from words have no reader that makes land; track P1.8 land shapes). Visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Capture rooms: 543, 554, 555

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 543 still shows a hut on a long flat green strip, no steep down drop or monolith wall with cave entrance, no visible hill hints at 554/555.

Look at: 543 down and up views, 554 north slope, 555

Pictures:
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-play-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-play-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-side-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-side-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-up.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-down.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-overview.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/543-close.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-play-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-play-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-side-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-side-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-up.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-down.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-overview.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/554-close.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-play-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-play-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-side-west.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-side-east.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-up.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-down.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-overview.png
- <storage>/ticket-shots/2026-11-27-1602/MAPEDIT.194/555-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): No commit; verified 2026-11-27 failed: 543 still a hut on a long flat green strip, no steep drop or monolith wall with cave entrance, no hill hints at 554/555 (FIX.560, FEAT.272, FEAT.285 related). Owner: BM (Blue Mountains). Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
