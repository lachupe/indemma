---
id: "FIX.1891"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "red before the cure, green after"}
topic_plan: "self"
fast_check: "rule test of the drawer decision"
deep_check: "whole-map drawer count and landing gate"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "32dd8989-1197-4493-b6b7-8813e331d114", "5a37ae5c-e9ce-455b-ba0c-782d3949316e", "Bugfixing laptop", "Built rooms drawn as rock caves (FIX.1891)", "Check six cave rooms for a second roof", "Open mapedit tickets", "a7167d8f-3256-4d8f-98ce-735de6ba0083"]
landed: "2e152847ce15 2026-12-27"
landed_work: "7dcb7b265421"
review: {"reviewer": "indemma-reviewer agent, combined branch", "model": "opus", "day": "2026-12-26", "sha": "2e152847ce15", "verdict": "land", "check": ["masonry_rule_smoke", "test_room_facts.py"], "source": "storage/topics/six-lids-1226/combined/review.md", "topic": {}, "recorded_by": "32dd8989-1197-4493-b6b7-8813e331d114", "landed": "2e152847ce15 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1891 — Built rooms are hollowed as rock caves: the Ranger's Home 112597, and indoor rooms whose name says Passage (120746, 11674, 11675, 37787)
## Goal and scope

Request: found by the pictures of FIX.1887, 2026-12-26; the user (MAPEDIT.262): "this is rangers home IN A TREE, not a cave".
Outcome: a room a person or its words call built is not drawn as a rock cave; a real cave passage stays a cave.
Depends on: none.
Constraints: a person's word outranks the rule; the room's text outranks its name; no hand row or placement changes.

Fact and owner: room.masonry, tools/found_gd/rooms/masonry_rule.gd (`drawer()`).

## Acceptance

- A room whose hand row says building is drawn by its builder (112597).
- An indoor room whose words say worked or built stone is not made a cave by the word "passage" in its name (120746, 11674, 11675, 37787, as their words say).
- Rooms that change drawer are counted over the whole map, before and after, and their words read; no real cave passage changes.

## Validation

Tests: `masonry_rule_smoke.gd` (rule). Red before, green after. Landing gate on the rented machine. Needs a found refresh by its writer and a bake before pictures.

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

## Found 2026-12-26

Found by the pictures of FIX.1887 (<storage>/topics/six-lids-1226/ sheet-a.png, sheet-c.png, main @ b39b2e307a). Capture rooms: 112597 120746 11674 11675 37787. 112597 Ranger's Home in a Large Tree is drawn inside as a brown rock cave, against the user's words in MAPEDIT.262 ('this is rangers home IN A TREE, not a cave') and its hand row in data/overlays/readings.json (building: true, walls timber, floor planks). It is the only one of 3,710 shell rooms that a person calls a building. 120746 Dusty Passage is a 'hall built of rough-cut stone' in a temple, walls rough_stone (stated), and is a rock hollow between two built rooms; its form is natural because masonry_rule.INDOOR_CAVE (data/vocab/room_words.json) counts 'passages?' as a cave word and the room wears no kit. 11674, 11675, 37787: the same shape (INDOORS, masonry worked, not hewn, finish natural), not looked at yet. Owner: room.masonry, tools/found_gd/rooms/masonry_rule.gd drawer(). Needs a found refresh (one designated writer) and a bake. When such a room becomes its builder's, FIX.1887's rule gives it its roof again by itself.

## Gap seen by the FIX.1892 session 2026-12-26

On fix/built-rooms-not-caves-1226 @ 3bc3b67988, CaveRule.hollow() (tools/found_gd/rooms/cave_rule.gd) and its twin hollow() in bake/room_rules/room_facts/look.py still ignore the hand's building: true, so 112597 (TUNNEL up a tree) stays a hollow: family natural from default_family() in found_tool masonries(), and in hollow_room(). mapedit/891-trunk-inside-1226 does not touch masonry_rule.gd. FIX.1892 (claude/fix-1892-1891-built-caves-722747) changes bake/cave_shell/field.py and mesh.py: a built room now shuts a cave way only where it stands at the way's height; your change adds built rooms, so the second to land re-counts.

## Rule and count 2026-12-26

Words read. 11674 (jagged walls, shards of rock) and 37787 (rough-hewn walls, jagged rocks) are rock and stay in the shell; 11675 names no walls and is the end of 11674's passage: stays. The reading files jagged rock and masonry alike as rough_stone, so the rule also asks the description for laid stone. 12497 Hollow Cave and 100981 Storage Cave name laid blocks but are caverns named cave: they stay rock by the user's ADR 0136. A dry found run over the whole map changes exactly three records, all out of the shell: 112597 (hand row), 120746 (its words), 17176 Inside the Den (accepted place reading, walls of a broken-down mill). CaveRule.hollow() and look.hollow() now take building too.

## Hand-over 2026-12-26

Commit: fix/built-rooms-not-caves-1226 @ b94a929ca6fe412ee8527408053ca40cb72393ef. Landing gate green on the rented machine; dry found run: main 0 differences, branch 3. Pictures of 11674, 11675, 37787 on main (<storage>/topics/built-rooms-1226/sheet.png) show rough rock, as their words say. Next: the package's found refresh and bake, then pictures of 112597, 120746 and 17176. Left: 17176's walls are read living_rock from the word Den though its text says mill walls, so its builder draws natural rock faces. readings_places_smoke (7973) and buildings_smoke (107263) are red the same way on main.

## Independent review 2026-12-26 · b94a929ca6fe · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-26
- sha: b94a929ca6fe
- verdict: land
- check: masonry_rule_smoke, test_room_facts.py
- source: local_ccdd342d-22b7-4ab8-91c4-f83b9eff8b1e/review-fix1891.md in the side-session notes
- recorded_by: a7167d8f-3256-4d8f-98ce-735de6ba0083

## Independent review 2026-12-26 · 2e152847ce15 · indemma-reviewer agent, combined branch

- reviewer: indemma-reviewer agent, combined branch
- model: opus
- day: 2026-12-26
- sha: 2e152847ce15
- verdict: land
- check: masonry_rule_smoke, test_room_facts.py
- source: storage/topics/six-lids-1226/combined/review.md
- recorded_by: 32dd8989-1197-4493-b6b7-8813e331d114

## Hand-over 2026-12-27

Tip handed over for the second bake: fix/shell-roofs-and-built-rooms-nb2-1226 @ 7dcb7b2654 (the stage line still names the older aaecaebba4).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
