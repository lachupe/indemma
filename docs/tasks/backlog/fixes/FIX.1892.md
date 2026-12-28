---
id: "FIX.1892"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "red before the cure, green after"}
topic_plan: "self"
fast_check: "rule test of the changed decision"
deep_check: "map test over the whole shell and landing gate"
implementers: ["5a37ae5c-e9ce-455b-ba0c-782d3949316e", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "a34254ee7d63 2026-12-27"
landed_work: "f69b1d5c6e0a"
review: {"reviewer": "fresh indemma-reviewer subagent", "model": "opus", "day": "2026-12-26", "sha": "9ed1ac80c172", "verdict": "land", "check": ["test_cave_shell.py", "test_cave_shell_shipped.py"], "remaining": "Acceptance line 3 not met as worded: cave wall, floor and rim faces lean into built rooms at the cave's height (17 found among the rooms checked, mostly to 0.24 units, same before this change; rooms no cave passes were not all counted): count over the whole map, cure at the wall, map test. Bake 7k then 7ky, pictures of the five rooms.", "source": "reviewer hand-back 2026-12-26 on 9ed1ac80c1", "held_by": ["fresh indemma-reviewer subagent"], "topic": {}, "recorded_by": "5a37ae5c-e9ce-455b-ba0c-782d3949316e", "landed": "a34254ee7d63 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1892 — Five cave ways end in lit rock flush at the side: a built room far above or below shuts them by its footprint
## Goal and scope

Request: the lead session of the Bugfixing laptop round, 2026-12-26, from the FIX.1796 review; the user, 2026-12-26: "fix bugs AT ROOT CAUSE".
Outcome: in the cave shell a built room shuts a way only where it stands at the way's height.
Depends on: FIX.1796 (branch fix/bugfixing-laptop-1226b).
Constraints: docs/contracts/bake-rules.md; a built room's own floor and kit walls stay clear of rock and shell faces.

Fact and owner: cave shell field (`tools/facts.py who bake/cave_shell/field.py`); row added if the rule has none.

## Acceptance

- A built room whose floor and walls do not reach the cave's height puts no rock into the cave's hollow, over the whole map; counted before and after.
- The ways at 60218, 37391 and 116613 have their recess and end in the dark; 123176 and 123174 are established and end as their neighbour asks.
- (Moved to FIX.1912, 2026-12-26: shell faces that lean into built rooms at the cave's height; the same before this change.)
- The map test no longer passes a blind way because a footprint lies across it unless that room stands at the way's height.

## Validation

Tests: `test_cave_shell_shipped.py` (map), `test_cave_shell.py` (rule). Red before, green after. Landing gate on the rented machine. Pictures of the five rooms only after a 7k bake.

## Decisions and evidence

Cause: the cave shell took every built room of a storey and cut its footprint into the field whatever its height; a storey is a map layer and floors in it differ by many units.
Cure: `bake/cave_shell/field.py` `built_beside`/`shut_by` (fact `cave.built_footprint`). A footprint shuts where the room is level with the cave, side by side where a house is level with one cave and above another; a cave passes under or over it with the passage height as headroom.
Count over the whole map: 49 built rooms have a cave passing over or under them; 3 of them cut a hollow before (60221 by 60218, 96473 by 116613, 37323 by 37391), 0 after. 123176 and 123174 stand level with the built room 123186 and stay rock.

## Handoff / resume

Updated: 2026-12-26
Commit: 9ed1ac80c1729722b9183ca859ec199e5f533710
Implemented: see Decisions; also the rock over and under a passing cave keeps out of the built room (`bake/cave_shell/mesh.py` `passed_reach`, review hold on a34254ee7d).
Validation: cave shell, map and fact owner tests green at cb3a7d4684; landing gate passed on 9ed1ac80c1; review land with remaining.
Next action: merge, bake 7k then 7ky, pictures of the five rooms.
Blockers / unverified: acceptance line 3 is not met as worded: walls, floor and rim lean into built rooms at the cave's height (17 found, mostly to 0.24 units, the same before this change), so the ticket stays open although a34254ee7d says `Fixes:`. No bake, no pictures. A house with one cave under and another over it in one storey would still get faces (synthetic case, none on today's map). The 116613 north side is also named in FIX.1791.

## Note 2026-12-26

Left over from FIX.1796 (review 2026-12-26 assumes this ticket). At 60218, 37391, 116613, 123176 and 123174 a built room's footprint lies across the way, so cut_into() at its end (bake/cave_shell/field.py) makes the footprint rock and the wall stands flush at the side, with no end to darken. At 60218, 37391 and 116613 that room is 4.6 to 15.3 away in height, so it should not shut the way; 123176 and 123174: establish what stands there. Wanted: a built room shuts a way only where it stands at the way's height; count over the whole map, before and after; the map test in tests/test_cave_shell_shipped.py stops skipping these five. Details: storage/bugfix-1226/1796-review.md.

## Independent review 2026-12-26 · a34254ee7d63 · fresh indemma-reviewer subagent

- reviewer: fresh indemma-reviewer subagent
- model: opus
- day: 2026-12-26
- sha: a34254ee7d63
- verdict: hold
- source: reviewer hand-back 2026-12-26: acceptance line 3 failed, rock of passing caves reaches into built rooms (96473, 807, 38120)
- holders: fresh indemma-reviewer subagent
- recorded_by: 5a37ae5c-e9ce-455b-ba0c-782d3949316e

## Independent review 2026-12-26 · 9ed1ac80c172 · fresh indemma-reviewer subagent

- reviewer: fresh indemma-reviewer subagent
- model: opus
- day: 2026-12-26
- sha: 9ed1ac80c172
- verdict: land
- check: test_cave_shell.py, test_cave_shell_shipped.py
- remaining: Acceptance line 3 not met as worded: cave wall, floor and rim faces lean into built rooms at the cave's height (17 found among the rooms checked, mostly to 0.24 units, same before this change; rooms no cave passes were not all counted): count over the whole map, cure at the wall, map test. Bake 7k then 7ky, pictures of the five rooms.
- source: reviewer hand-back 2026-12-26 on 9ed1ac80c1
- held_by: fresh indemma-reviewer subagent
- recorded_by: 5a37ae5c-e9ce-455b-ba0c-782d3949316e

## Note 2026-12-26

Merged into fix/bugfixing-laptop-1226b @ f69b1d5c6e (tree identical to 9ed1ac80c1, gate passed, review land). Acceptance line 3 is now FIX.1912, so the Fixes trailer on a34254ee7d holds. After the 7k bake look at 60218, 37391, 116613; and at 123176 and 123174, whose exits still end at rock because the built room 123186 stands level beside them.

## Seen after nb2 (2026-12-27)

Pictures of main afe17b05de in <storage>/bugfix-1226/landed-nb2, looked at by Bugfixing laptop. 60218 S and 37391 S end in the dark now, no lit rock. 116613 N is open too and shows its door; the hole above that door is FIX.1791's. Good; 123176 and 123174 end at rock because a room stands level beside them.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
