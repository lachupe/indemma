---
id: "MAPEDIT.1567"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "7e350c16e17991bdbc76e9ce4865736b"
requested_at: "2026-12-27T00:16:00Z"
verification: {"visual": "Compare the southern descent, valley and house sightline from the captured room and reverse from the bridge"}
topic_plan: "self"
fast_check: "tests/test_hillside.py"
deep_check: "Matched views 7994, 7998, 8035, 7996 and 101329 after integration"
landed: "31ad12c30dfe 2026-12-28"
review: {"reviewer": "review_bays and review_bays_fresh", "model": "Codex", "day": "2026-12-28", "sha": "9e1e3bbae2", "verdict": "land", "check": ["test_hillside.py"], "remaining": "Inspect thicket contact and west exit at 8001 after next bake.", "source": "storage/topics/rivendell-final-1228/bays-review.md and bays-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "01a2b505-888d-7732-80aa-161049d73ae5", "House kit Rivendell", "Rivendell full size woods"]
stage: "handed-over"
branch: "integration/rv-stairs-1228"
worktree: "mume3d-rv-stairs-1228"
stage_note: "Gate passed 0a0de7898f. Painted arch and gallery supports seen in storage/topics/rivendell-final-1228/painted. Check staggered western trails and northern path in next package, including 115621 north, 105227 north, 105225 south and the two source doors."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stairs-1228", "branch": "integration/rv-stairs-1228", "started": "2026-12-28T16:57:41Z"}
---

# MAPEDIT.1567 — This rooms may be placed not above each other, but with a shift 1s each time, so that they build a s

## Request and captured context

```json
{
  "context": {
    "current_room": "7994",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7994"
  },
  "created_at": "2026-12-27T00:16:00Z",
  "description": "This rooms may be placed not above each other, but with a shift 1s each time, so that they build a sort of ladder going upwards, up the valley, which is also misisng btw!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 183026,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 15.3,
      "looking_down_degrees": 45.3,
      "position": [
        5794.34,
        61.41,
        27.31
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7e350c16e17991bdbc76e9ce4865736b",
  "rooms": [
    {
      "authored": {
        "centre": [
          389,
          -33
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -33,
          -1
        ]
      },
      "key": "mume:8056779",
      "map_id": "7994",
      "mmapper_cell": [
        387,
        -29,
        0
      ],
      "name": "A Sloping Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:16:07.003Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the viewed room and looks north-north-east (heading about 15° from north, east is 90°), tilted down about 45° and raised above the ground. The viewed room is A Sloping Path (map id 7994), which is also the current room. Its exits are east and down.

**What is drawn:**
- **Centre:** A dark grey, wide strip runs left to right across the view, a road or stream edge. A flat, light grey square slab sits on its near edge, slightly above the ground, toward the centre.
- **Centre-left and foreground:** Rounded, light grey and tan boulders line the strip. Dark green and olive bushes and small trees sit along the far bank and on the grass.
- **Far side (north of the strip):** A green lawn with a worn dirt track curving north. Oak and beech trees stand on it, and white stone buildings with arched, lattice-like walls and grey roofs fill the upper right. A brown-roofed pavilion is at the right.
- **Left:** Brown, dry ground with green patches.
- **Right, upper:** The minimap shows many rooms in a grid with orange lines. The current room is marked with a white circle in its lower-left part.

**What looks wrong against the request:**
- The request asks for the rooms to form a ladder going upward along the valley, each room shifted by one step rather than stacked. The capture contains only one room, 7994, on a level slope. No upward stepping or shifted rooms appear, so the ladder is missing.
- The request says the valley is missing. Only this one path is visible, and no valley floor or slope rises in the picture.

**Also seen:**
- The flat grey slab near the centre looks like a floating or misplaced piece, not ground.
- Orange lines in the minimap are exit links; they may be drawn over the rooms.

**Likely target:** Room 7994, A Sloping Path (key mume:8056779). The request most likely concerns this room and the rooms that should follow it up the valley. I am fairly confident (about 80%) of this, since the room is the only one captured.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Descending via 7994, see rooted oak and beech on a continuous southern slope, opening onto the lower paths near 7998. Show the green valley and house on the opposite bank.
- Compare the current descent with the proposed one-cell southward stagger. Verify each exit and landing in both directions. Keep a proposed move separate from vegetation until the footprint is checked.
- Check from the bridge back toward the south and from the ridge toward the northern pines. Keep the river, path openings and house visible. Verify the instance separately from FEAT.733.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1567.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-27

Visual HOLD on main e741f3eda2. See storage/rented/results/main-1227-185221-1127562/approach/01-valley.png through 05-courtyard.png. Floating western scenery on descent, exposed west horizon, black panels near river, flat bridge sightline continues straight past turn, and bare upper east wall behind fountain. Check floor visibility, distant terrain seams, bridge parapet and approach to painted arch. Height profile alone is insufficient.

## Note 2026-12-27

Terrain-first visual HOLD at 120618dd9b. 170 focused Python tests and two static reviews cleared. Arch preview of regenerated frame_land with main room layout saved 10/13. Upper floors and dome now visible, banks and horizon back. Rock stairs at western gorge, floating garden, black rectangles and open joints below galleries remain. Godot 4.7.2 SIGSEGV after goto 8030, before the falls shot. No landing until reproduced and corrected. See storage/topics/feat-633/rivendell-finish-1227/valley-comparison.html and land-preview/run/godot.log.

## Note 2026-12-27

User steering 27 December — Keep working on it, and likely skip a release. I will let you know. Just keep pushing. Continue the terrain and architecture trial on its branch. Defer release handoff pending user direction.

## Note 2026-12-27

Pushed ab74965ed7, under test, no release. Trial 4eac3ef5ad saved 13/13 on Arch after the earlier LOD crash. New terrain, old overlay, both falls missing. Follow-up swaps both hand waterfall rows in a trial copy, unchanged other overlay values. buildings_smoke flagged 1.32 m at 123231. Existing main low walls independently confirmed for 123230 and 123231. A synthetic CITY pair reproduces sky roofed but indoor false, and both become indoor with the interior readings.

## Note 2026-12-27

Follow-up 7961b4d8fd on fix/rivendell-falls-1227 incorporates ab74965ed7 plus the interior readings and real discovery test. Two reviews clear. 67 Python tests on the readings and 4/4 uncached Godot reruns on 7961b4d8fd passed including architecture, room sky, layout order and town hillside. Wider buildings_smoke remains red on earlier world data (including 33 checks elsewhere). No release request. Capture blocked on r050e. Paired rocky ledges 8026 / 8028 in progress.

## Note 2026-12-27

505e12c000 pushed. Gate passed in 268s (15 parts), needs bake. Two static reviews clear. 9/9 captures in knowledge readings/seven-towns-2026-12-27/rivendell/valley-505e12c000. Local terrain and two trial waterfall rows, old remaining layout. Both falls visible and stairs clear, ledges support rocks but leave tunnel-like paths. Keep open for west floating field, black pavilion rectangles, eastern cliff seams and too broad footprint over lower paths, stronger valley and entrance hierarchy. Wider buildings test still needs baked verification. Do not land or release yet.

## Note 2026-12-27

User: Keep going, please. This still doesn't look like a deep valley to me. Concentrate on the terrain first, and have the workers fix the floating fields and black panels in parallel. The steps between the rooms on southers side should be bigger, higher. Valley sides - study how high they might be? Priority over architecture. No release.

## Note 2026-12-27

Exterior wall decision from user: “Oh, make it relative” — scale the instance rim relief to the outside valley width, preserving the softened high moor approach.

## Note 2026-12-27

Outside wall heights 05f40de9f9 on fix/rivendell-falls-1227. Six cells, north +7 to +10 m and south +3.3 to +7 m over the 14 m courtyard, 26⅔/456 of the instance relief. 44 Python checks passed, steepest adjacent walking link 2.3 m. Awaiting bake.

## Note 2026-12-27

Interior feat/rivendell-stone-1227 @ 41986e43cd landing gate passed in 293s, 19/19 checks including ceilings, lid bearings, terrain and waterfall. Requires bake. Exterior separately at 05f40de9f9. Held from landing.

## Note 2026-12-28

integration/rivendell-valley-1228 @ 142d4566d7 resolves nb4 and combines the outdoor wall heights, routes, cottage, beech, deep terrain, river, galleries, pavilion and trail rock. Gate at 723bf8cb61 48 Python modules green, 21/22 Godot green, structure_dial_smoke fixture updated at 83f9a207ec then green at 142d4566d7. Bake asks remerge once nb4 lands, followed by final gate. Capture gallery valley-59bdebd4fd is a partial preview, side_chunks still previous geometry. Seven-town lore 6207cf929d separate.

## Note 2026-12-28

User decision, 2026-12-28 on the western hillside left of the bridge: “Stagger the paths uphill and keep the existing exits”. Preserve the bridge, pavilion, doors and all exit directions. Five-room preview at storage/topics/rivendell-final-1228/groves.md.

## Independent review 2026-12-28 · 9e1e3bbae2 · review_bays and review_bays_fresh

- reviewer: review_bays and review_bays_fresh
- model: Codex
- day: 2026-12-28
- sha: 9e1e3bbae2
- verdict: land
- check: test_hillside.py
- remaining: Inspect thicket contact and west exit at 8001 after next bake.
- source: storage/topics/rivendell-final-1228/bays-review.md and bays-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
