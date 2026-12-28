---
id: "MAPEDIT.1122"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6dd11dce85a627f9a40adbf6583e20f5"
requested_at: "2026-11-20T00:23:09Z"
covered_by: "FIX.797"
review: {"reviewer": "refix-reviewer-1227b", "model": "opus", "day": "2026-12-27", "sha": "448a7147b0", "verdict": "hold", "remaining": "pictures 21921 and 21446 after a bake; boats wait on item:narrow-grey-boat", "source": "<storage>/verify-queue/refix-1227/review-opus-1227b.md", "landed": "0b5f16233bb8 2026-12-19", "holders": ["refix-reviewer-1227b"], "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "f88dbccdc578 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1122 — this should be elven place

## Request and captured context

```json
{
  "context": {
    "current_room": "21921",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21921"
  },
  "created_at": "2026-11-20T00:23:09Z",
  "description": "this should be elven place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6dd11dce85a627f9a40adbf6583e20f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          444,
          -160
        ],
        "frame": "space:hythe-on-the-celebrant",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hythe-on-the-celebrant",
        "position": [
          444,
          -160,
          -1
        ]
      },
      "key": "fp:a0fade23c24e",
      "map_id": "21921",
      "mmapper_cell": [
        444,
        -160,
        -1
      ],
      "name": "Hythe on the Celebrant"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:23:14.512Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> yeah, still not elven.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 21921 is still a plain human-style timber room with plank floor, brown wood-framed walls, a stone/metal column, a bench and a table; nothing elven is visible in any picture

Look at: room 21921, the whole interior (21921-close, 21921-play-north, 21921-play-south)

Pictures:
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-play-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-play-south.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-overview.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked twice (reviewer and verification session) on main 8cbc59f499. Already right: the elven boathouse (Hythe_Boathouse_Elven) is drawn outside, on the water at the east way of 21446, through the layout_hand portal row plus ba06c0c142 and 3bdaba1660 (FIX.785/FIX.797). No picture here shows it. Still wrong: the inside of the Hythe 21921 (storey -1, frame space:hythe-on-the-celebrant) is the default timber hall: dark plank walls, plank floor, a black column, a bench and a table (21921-close). No commit ever changed its wall kit or props (git log --grep=MAPEDIT.1122 shows only the boathouse commits). Look at: the space's wall/floor kit and props for space:hythe-on-the-celebrant, which need an elven kit (white stone, pale wood, the moored boats the words name). Also add a 21446-looking-east picture of the boathouse.

## Note 2026-12-24

Re-fix on mapedit/refix-d-1224 @ 391b3f11f5: hand materials line for 21921 (elven, dressed stone, pale timber roof, plank floor) and suppress column, in data/overlays/layout_hand.json. Unchecked: no tests, bake or picture run. Waits on model: item:narrow-grey-boat (moored boats). Still needed: 21921 inside picture and 21446 looking east at the boathouse.

## Independent review 2026-12-25 · 391b3f11f5 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 391b3f11f5
- verdict: land
- remaining: bake; pictures 21921, 21446, boats
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 21921 reads as a plain stone hall with gothic windows, a dark plank floor and a few small dark pieces of furniture, with nothing distinctly elven (21921-close); the grey open pavilion on the water in 21446-side-east does not change that

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.1122/21921-close.png
- <storage>/verify-queue/refix-1227/MAPEDIT.1122/21446-side-east.png

## Note 2026-12-27

Re-fix 2026-12-27 (448a7147b0): two elven lamps and two wall paintings inside 21921; shows after a bake, not pictured. The narrow grey boats wait on item:narrow-grey-boat.

## Independent review 2026-12-27 · 448a7147b0 · refix-reviewer-1227b

- reviewer: refix-reviewer-1227b
- model: opus
- day: 2026-12-27
- sha: 448a7147b0
- verdict: hold
- remaining: pictures 21921 and 21446 after a bake; boats wait on item:narrow-grey-boat
- source: <storage>/verify-queue/refix-1227/review-opus-1227b.md
- holders: refix-reviewer-1227b
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Second fix handed over 2026-12-27

Stronger hand lines are on claude/mapedit-refix-check-1227-326b7a @ fc6e825541, sent to the coordinator. Not pictured: dressing is baked. After the bake, picture it and judge; the review said do not close before that.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
