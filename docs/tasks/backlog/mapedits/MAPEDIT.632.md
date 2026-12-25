---
id: "MAPEDIT.632"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "45b8c8d20f4ae2e50287ccb35edff8a6"
requested_at: "2026-11-13T19:58:18Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.632 — East is a cliff! And there is a hut on it (not the one in the room). This hut IS already in the east

## Request and captured context

```json
{
  "context": {
    "current_room": "117145",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117145"
  },
  "created_at": "2026-11-13T19:58:18Z",
  "description": "East is a cliff! And there is a hut on it (not the one in the room). This hut IS already in the eastern room. So, make eastern room higher, make cliff drop down to this room. Just keep the hut in the eastern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "45b8c8d20f4ae2e50287ccb35edff8a6",
  "rooms": [
    {
      "authored": {
        "centre": [
          221.0,
          -47.0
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
          221.0,
          -47.0,
          1.27420175075531
        ]
      },
      "key": "mume:6004490",
      "map_id": "117145",
      "mmapper_cell": [
        221,
        -47,
        0
      ],
      "name": "Depositioned Plains"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

Burned Plains 117131 stands at least 6.0 (about twenty feet) over Depositioned Plains 117145 (height statement HS.666 in data/overlays/heights_hand.json), so the side between them is a drop; the frontage hut the words put on 117145's east side is taken out (kind hut suppressed in the room), the Abandoned Hut stays drawn in 117131. If the drop is not drawn as a cliff face, that is FIX.499 (a named cliff not drawn). Undo: drop HS.666 and bake again; drop the 117145 line from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> Not done. There is no proper cliff, the wall is still blocking west and the hut is hidden behind this wall

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c)

The 6.0 `above` had sunk Depositioned Plains 117145 to 2.81 under its neighbours (about 4.5), a pit whose west wall blocked, and the east face took the words' 10.0 over the hut. HS.666 is now a `set_in` on 117145's east side (5.0, a hand face) and HS.673 shares 117144/117145/117146 one level. Preview bake: 117145 and 117144 both 5.11, 117131 10.12 (5.0 over); the capture shows the hut on the edge, no slab wall, a rock face to the north-west. Undo: restore the `above` 6.0 form of HS.666, drop HS.673. Visual: preview capture, user's look pending.

Capture rooms: 117145

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_fornost_road.json; BUT stage_note: acceptance 2026-11-14: broken, see the reco

## Status 2026-12-23

Checked in the baked data of today: it looks met. after the rejection: 117144/45/46 share 4.38 (HS.673), west side open; hut 117162 at 9.11 on the east, land rises 4.4 to 9.1 within half a cell (HS.666). East face is the hut timber wall, no rock pieces; never accepted by the user. heights.json unmet has neither statement Owed: a picture after the next bake (picture MAPEDIT_632:117145:orbit:90:0.4:50).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
