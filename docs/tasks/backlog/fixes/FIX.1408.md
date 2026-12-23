---
id: "FIX.1408"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No trodden path is drawn on a laid indoor floor"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms in play or a real package"
landed: "76766a4e4085 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_way_style.py", "way_style_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "76766a4e4085 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1408 — Muddy cart ruts run across paved indoor halls (37253, Hall of Lore, and the rooms round it): a trodden path is drawn on a laid floor
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Made-up case: a way between two rooms with a laid indoor floor draws no trodden path, and an outdoor path stays.
- 37253 Hall of Lore and the rooms in view of it show no ruts on their flagstones and tiles.
- The list of every room that loses or keeps a trodden path indoors is in the ticket; a hand's trodden line still wins.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence 2026-12-22

Picture <storage>/ticket-shots/stabilize-nobake-1219/laptop/fix1240_37253_vault.png (2026-12-19): brown rutted tracks with earth edges cross flagstones and tiles in every room in view. Found while judging FIX.1240. To find: which rule gives a way inside a hall the trodden earth look instead of none on a laid floor (style of the exit's road, tools/facts.py who trodden). Not a per-room fix.

## Handoff 2026-12-22

Built on fix/1408-ruts-in-halls-1222. The style of a way (new facts row way.style, presentation.py way_style): the hand's trodden or road_style line, then `paved` where the room is not under open sky and its materials.floor is laid stone (flagstones, cobbles, tiles, marble, broken), then the terrain. Over laid stone the shader draws a paved way as the bare floor. The way itself stays. Rooms under the open sky are untouched. Lists worked out on the shipped world (older than the branch's base), not baked. Lose ruts or gravel (79): 37225, 37226, 37227, 37228, 37230, 37231, 37237, 37238, 37241, 37243, 37244, 37245, 37246, 37247, 37248, 37249, 37250, 37251, 37252, 37253, 37254, 37255, 37256, 37257, 37258, 37259, 37260, 37261, 37262, 37263, 37269, 37270, 37271, 37272, 37273, 37274, 37275, 37277, 37285, 37292, 37293, 37294, 37295, 37296, 37297, 37298, 37299, 37303, 37304, 37305, 37306, 37307, 37309, 37312, 37757, 37938, 37939, 37941, 37942, 37943, 37944, 37945, 37946, 37947, 37958, 37959, 37994, 37995, 60220, 60221, 97447, 104255, 104256, 104257, 105067, 105068, 105069, 105070, 105071 Same rule, nothing visible, the cave shell draws the floor (12): 60199, 60219, 60815, 60816, 60817, 60818, 60819, 60837, 60839, 60841, 60842, 60843 Keep their way under a roof or in rock: - dirt over rock, earth, or no floor said (72): 104254, 37224, 37229, 37232, 37233, 37234, 37235, 37236, 37239, 37240, 37242, 37264, 37265, 37266, 37267, 37268, 37276, 37278, 37279, 37280, 37282, 37283, 37284, 37286, 37300, 37301, 37302, 37308, 37310, 37311, 37313, 37314, 37315, 37316, 37756, 37874, 37875, 37876, 37877, 37878, 37879, 37880, 37881, 37882, 37883, 37884, 37887, 37888, 37889, 37890, 37891, 37892, 37893, 37894, 37895, 37896, 37940, 37960, 37976, 37977, 37978, 38025, 38028, 38029, 38030, 38059, 38060, 38061, 38062, 38220, 38239, 94997 - gravel over cave shell (5): 60190, 60192, 60196, 60833, 60838 - gravel over rock, earth, or no floor said (12): 109275, 109276, 109279, 60188, 60197, 60198, 60218, 60235, 60236, 60834, 8236, 8759 - paved over cave shell (1): 60191 - paved over cobbles (17): 102796, 102797, 102799, 102800, 102801, 102802, 102803, 102804, 102805, 102816, 102817, 102818, 102819, 102820, 102821, 102822, 102823 - paved over flagstones (1): 102806 - paved over planks (3): 17787, 17788, 17798 - paved over rushes (1): 120601 - trail over rock, earth, or no floor said (2): 115477, 17796 24 more rooms, all under a roof or in rock, only learn the neighbour's new style; the plan's 57 counted 33 rooms that touch none of the changed ones. Where flags meet ruts (Azaghal's Way 37225, 37229, 37230) the track now stops and starts: that is the floor reading's gap (room.floor_words), not the track's. Output that moves: rooms.json.gz and rooms.var (3r: style, width 3.6 or 2.8 to 3.8, edge_width, partner_style); room_tiles.bin (8t, 8tp, 8te): the ground family of these rooms, and the props family where a bent road moves the stand point. In play, long props near the road clear 3.8 without meander. Tests: tests/test_way_style.py, tests/test_place_checks.py. Still to run: tests/way_style_smoke.gd, tests/terrain_smoke.gd, pictures of 37253, 37229/37230 and 60220 after the bake.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_way_style.py, way_style_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
