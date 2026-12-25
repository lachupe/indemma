---
id: "BAKE.186"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Secondary roads are whole lines and marsh water reads as marsh while rivers, lakes and sea stay blue, on every far level"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_far_roads tests.test_atlas_wood_cue"
deep_check: "rented Godot far level smokes"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
landed: "411fc4c6ff85 2026-12-25"
landed_work: "e85c5c84b823"
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-24", "sha": "411fc4c6ff85", "verdict": "land", "check": ["far_open_water_smoke", "test_atlas_wood_cue.py", "test_far_roads.py"], "remaining": "Lands with its bake (8g, 8f, 9 to 12), never with --defer-bake; pictures of Bree and the towns far out", "source": "storage/topics/bree-finish/1223/bake-186-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "411fc4c6ff85 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.186 — Atlas look: secondary roads break into dots, and shallow marsh is counted as open water: the baked far levels need whole roads and an open-water share
## Goal and scope

Request: found in FEAT.626 (see Found below); taken up for the next bake, the two parts as separate commits.
Outcome: secondary map roads are whole lines on every far level; most marsh water reads as marsh while rivers, lakes and sea
stay blue (rivers win where the two share a texel), from a baked open-water share instead of a guess from colour. The atlas colours and strength do not change.
Constraints: ADR 0312 and 0350, `docs/contracts/bake-rules.md`; the layout of the far levels and their VERSION stay.

Fact and owner: `land.far_texels` (bake/far/far_levels.py:build)

## Acceptance

- On levels of 2, 8 and 32 units a texel, at most 2 % of the road ridge pixels of `classes.bin` lie in a gap: no road share of 0.19 or more within a texel, 0.19 being where the atlas reader draws a road at half strength (`tests/test_far_roads.py`).
- Ground beyond a road stays bare.
- Pass 2 of the far levels carries an open-water share in its alpha, and the atlas shader reads it instead of colour.
- Most Midgewater rooms read as marsh on every level (47, 45 and 34 of 48 at 2, 8 and 32 units a texel). At 32 units about 70 % of all marsh rooms (237 of 339) stay blue on purpose, because rivers win.
- Celebrant, Brandywine, Bruinen, the lakes and the sea stay blue on every level.
- It lands with its bake, never with `--defer-bake`.

## Validation

`tests/test_far_roads.py`, `tests/test_atlas_wood_cue.py`; Godot: `shader_compile_smoke`, `terrain_smoke`, `far_levels_smoke`,
`far_open_water_smoke@forward_plus` (draws pass 2 of a made-up marsh and river and reads the open-water share back).
A bake (8f, then 9 to 12) and a look at the pictures.

## Decisions and evidence

- Roads: the near levels keep their limits (0.3 to 0.6). Where a texel is over 1 unit the shader compares a point's road share with the highest one round it. `arda.py` stays, as an edit there wakes step 5 and most of the bake.
- Open water: a shallow's marshiness goes over its kind in the 8g grounds raster; the cover pass's alpha is the open-water share. A river's room counts double, three times at 32 units a texel: rivers win over marsh, so 102 of 339 marsh rooms read as marsh there (75 before).
- Smaller mips: the road share goes halfway between the average and the strongest of the four texels, so a road stays whole; the rest is averaged (`bake/far/far_packed.py`). At 32 units BC3 still leaves gaps of 6 % (mip 1) and 9 % (mip 2).
- Not changed, to be judged in pictures: BC3 turns some road edges beside water marsh green, a few more with the wider mips.
- Numbers: storage/topics/bree-finish/1223/bake-186.md.

## Handoff / resume

Updated: 2026-12-24 CET
Commits: `bake/atlas-water-roads-186-1223` @ 411fc4c6ff (81df7a977b both parts, be9451f2df tests, 9f10239d98 mips and the review's checks, 411fc4c6ff test style)
Implemented: whole narrow far roads, on the smaller mips too; the baked open-water share
Validation: Python tests and `far_open_water_smoke@forward_plus` (rented, exit 0), red without the change; other Godot tests: see the numbers file. Merging main: `tests/test_atlas_wood_cue.py` conflicts, take the branch's side
Next action: land it together with the next bake (8g, 8f, 9 to 12), then look at the pictures
Blockers / unverified: must land with its bake, never with `--defer-bake` (far marshes would read as open water); the look of roads and marshes

## Found, 2026-12-23

From FEAT.626, for a later bake. (1) Secondary map roads are drawn 1 pixel wide by bake/land/arda.py and then cut at 0.3 to 0.6 in world_terrain_body.gdshaderinc, so they show as dots when zoomed out, with the atlas on or off (shots/atlas-shots-forward_plus/road-1000-off.png and -auto.png). (2) Pass 2 of the far levels counts SHALLOW as water, so marsh and river cannot be told apart cleanly; an open-water share in its alpha (constant 1.0 today) would. Until then about half of all marsh rooms, and part of the Midgewaters, read as blue water in the atlas. Field, writer, readers and version step: storage/topics/bree-finish/1223/atlas-look.md.

## Independent review 2026-12-24 · 411fc4c6ff85 · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-24
- sha: 411fc4c6ff85
- verdict: land
- check: far_open_water_smoke, test_atlas_wood_cue.py, test_far_roads.py
- remaining: Lands with its bake (8g, 8f, 9 to 12), never with --defer-bake; pictures of Bree and the towns far out
- source: storage/topics/bree-finish/1223/bake-186-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Note 2026-12-24

Sent to the Bake session at e85c5c84b8 for the bake after the coming one. Gate reds: warm_kinds_smoke (main's stale list) and test_bake_manifest CodeKey (FIX.1612, clock).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
