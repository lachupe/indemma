---
id: "MAPEDIT.903"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3d49244beab683707b98ab2d0cb5557"
requested_at: "2026-11-16T21:36:21Z"
closed: "2026-12-18"
---

# MAPEDIT.903 — the icon to the east breaks terrain

## Request and captured context

```json
{
  "context": {
    "current_room": "6969",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6969"
  },
  "created_at": "2026-11-16T21:36:21Z",
  "description": "the icon to the east breaks terrain",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c3d49244beab683707b98ab2d0cb5557",
  "rooms": [
    {
      "authored": {
        "centre": [
          385,
          -76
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
          385,
          -76,
          2.2826087474823
        ]
      },
      "key": "mume:3391999",
      "map_id": "6969",
      "mmapper_cell": [
        385,
        -76,
        0
      ],
      "name": "Rapids in the River Bruinen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:36:37.500Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): space:rivendell-2's valley model footing "draped" (laid on the land) in place of "cut" (FIX.308's hole, a sheer square pit in the Bruinen gorge east of 6969); layout_hand.json, evidence on the space. Undo: footing back to "cut". Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> The icon now does not break the terrain, but there are other issues now. It is completelly distorted. I guess we need to assign this to the special objects session on arch. It is sleeping atm. One this - the water east and watern west is same level. While the rivendell sits on at least two rapids and waterfalls, east and west.

## The user's decision, 2026-11-29 (Cities Icons session, on the re-study storage/cities-icons/rivendell-study-1129.md)

"About rivendell - yes, retire the model and i guess prepare the valley according to the lore." So:
`assets/town/hi3d/Rivendell_Valley.glb` (the Hi3D trial, MAPEDIT.903 "completely distorted") is retired as Rivendell's look;
the world side becomes the valley the lore gives: the Bruinen in a deep gorge stepping down in falls (data-driven with
bake/water_falls.py; the water is lowered, never the banks raised), the House on a shelf on the north bank as a composed
gem of installed parts, the railless stone bridge and the switchback path where the exits are. Rapids: no rapids look
exists yet (RAPIDS only narrows the channel and colours the minimap); a white-water look needs its own ticket.
Still to decide with the user before building: the drawn valley depth (the study suggests one number between 20 and 30),
instance vs open land (the study recommends keeping the instance), the far-view icon (optional, after the first pictures).
Queued after Bree (goal A order: Fornost, Tharbad, Bree, Rivendell); no code before Bree lands.

## Work 2026-11-29 (Cities Icons, branch feat/icons-rivendell-minhiriath-1130; ADR 0171)

Steps 1-3 of the Rivendell plan, data only, not baked (the Coordinator bakes in a package):
- Step 1, the gorge's water: the South Fork pinned downhill westward round the Ford (HS.801-808, HS.73-74: 7181 14.3 to 7135
  13.85); the great fall at the Roaring Waterfall 7136 (LM.rivendell-falls fall fact 7135 to 6969, drop 4.0) and the rapids a
  real step (6969 to 6945, drop 1.2, a curtain); 6969 9.8 and 6945 8.6 (HS.75-76), the reach downstream let down to 8.6 over the
  Meeting of the Forks (8.2). Rim rooms keep their floors (HS.60-72). Depth reached: about 12.7 from the Massive Spur 7058 (22.5)
  to the pool under the falls, about 8.7 above them; ~40 needs the rims and moors raised or the lower Bruinen sunk (the
  user's call, ADR 0171 Consequences). The caps checked: canyon_gorge GREAT_DEPTH (a bridge's memberless gorge) and the
  fall_depths do not bind here; the trench depth (tools/land_trench.py DEPTH_MOST 19) is not the limit either: the water is.
- Step 2: gem.rivendell-house (gems_hand.json), an away instance front of space:rivendell-2 on the vale cell (386,-76), a 13 x 4
  shelf offset 5.5 north of the river's channel at level 14.0, parts town_rivendell_house (Rivendell_House.glb, a new piece row
  for the installed town model, scale 7, front south), two weathered stone flights toward the rim, the Elven arch.
  tools/gem_fit.py: LAID. space:rivendell-2 lost the trial model (spec tools/place_by_hand/rivendell_icon_1129.json, replace).
- Step 3: the railless pale footbridge (single_footbridge_stone, scale 4, north-south) over the channel west of the House, a part.
- Pictures after the bake: the gate from the ford side (7066), the gorge from the rim (7058, 119699), the House shelf (from 6977),
  the bridge (from 7487), one wide view over (386,-76).

## The user's depth choice (2026-11-30, after the s1129p pictures)

The user, on the pictures of the vale: "The waterfall and rapids do no seem that big and deadly". The great fall drops only 4.0
(7135 to 6969), the rapids 1.2, the gorge about 12.7 from the Massive Spur 7058. Of the ways ADR 0171 left open the user chose
"Both, raise the rims and sink the Bruinen": the rims and moors round the valley rise, and the lower Bruinen sinks from the falls
past the Meeting of the Forks (6303) toward the Ford, so the fall and the rapids can drop far more. Rule kept: water is lowered,
banks are never raised to meet it; the rims rise as land, not as banks of a reach. Next round (Cities Icons, after package s1130k
and the elven models): split the depth between the two, fall a deadly height (study: valley 20-30 deep), new pictures from the same
views (storage/cities-icons/rivendell/views-after-landing.txt). A white-water look on the rapids stays its own ticket.

## The user's choice on the Ford, 2026-12-01 (Cities Icons)

Water must fall downhill, and the Ford of Bruinen (6249, 7.5) sits only 0.7 under the Meeting of the Forks (6303, 8.2). So sinking the
lower Bruinen only as far as the Ford would lower the river under the falls by about 1.5.
- Asked: stop at the Ford, or carry the sinking on through it to the next fall below (Basin 15610, -0.37)?
- The user chose "Sink through the Ford (Recommended)". The river from the rapids 6969 down to 15609 sinks by about 4 to 6. The
  great fall at 7135 to 6969 becomes about 8 high. The Ford lies about 4 down between steep banks, as in the book: the road runs
  down to the ford and climbs the far bank.
- The rims and moors round the vale rise as land, tapering to nothing about six cells out.

2026-12-02 (package hand774 failed at the release verify: "the hand's statements hold ... 483 held, 9 not", HS.972-977 at -0.3711, want 2.80):
the water bake's lake rule (water_bake.lake_bodies()) joined the Bruinen's meanders (15575-15609, stated 2.8) with the reach under its next fall
(15610-15617, 15667..., -0.37) into one lake at its lowest floor: their spread, 6.6 on main, fell to 3.2 under LAKE_SPREAD 4.0, and the lake rule,
unlike the river rule, did not keep the hand's held floors (FIX.308's HELD_SHORT). Fixed at the source: a block of water is no lake where its
lowest floor lies more than HELD_SHORT under a floor the hand holds and no hand names it a lake (tests/test_water_bake.py HeldFloorsStayUp).
Read on the failed world kept at <storage>/store-kept/20261202-012619-before-pull/ (water.json reaches 2269 and 2477, step 2269 -> 2477 join).

2026-12-02 (ledge778b failed the same way after the lake fix): reproduced on that package's own run (world_bake.py --from-stage fine_field
--snapshot-run <storage>/release-keep/20261202-021924.1Ydw/runs/20261202-022559-release-land): 482 held, HS.972-977 at -0.37. Every room of
15575..15617, 15700, 15701 stood at 2.8 when the reaches were made, one river reach; water_falls.hand_fall_levels() then let the water down
below the Bruinen's great fall (LM.bruinen 15666 -> 15667, drop 8) into every reach beside its foot standing no higher than it was, the held
one among them. Fixed at the source: the let-down never takes a reach holding a hand's floor, nor what lies past it (the rise already kept
off them); and the sunk river's end at 15609 is a stated fall into the pool (LM.rivendell-falls: 15609 -> 15610, drop 3.17, the pool kept
at -0.371). Replayed on the same run: 491 held (the one left, LH.18 Weathertop's summit, shows in the replay before the fix too and not in
the release: the replay's), 15575/15584/15609 at 2.80, 15610/15617/15667/15700 at -0.371 as on main. Logs in the scratch folder, riv903/land5.log.

## Current work 2026-12-15

The depth and waterfall changes through `c4590e458a` are on main. The separate trailer commit `d964809aee` is outside main. Recheck the valley, Ford and falls on a current bake before accepting the result.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 6969 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer 61b5e6073d4a, 2026-12-17 23:02):

> close, will be resolved in a different way

Closed on that answer. No replacement ticket was named; the way it will be resolved is the user's to file.
