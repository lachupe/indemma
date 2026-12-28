---
id: "FIX.1693"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "bake track"
verification: {"visual": "107061 stands up in the trees at the height of the room that climbs to it"}
topic_plan: "self"
fast_check: "tests/test_stands_aloft_reading.py, tests/test_cave_shell_ways.py, tests/test_ground_ways.py"
deep_check: "next bake and a picture"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "cad6362d587d 2026-12-26"
landed_work: "4331e2a1dddd"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1693 — Cobwebbed Tube 107061, up in the trees, stands on the ground below the room that climbs to it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 107061 stands up in the trees, above 107060 which climbs to it.
- 17770, a stone tower, is not taken for a tree room.

## Validation

Capture rooms: 107061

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

## Note 2026-12-25

107061 is up in the trees by its text, but its terrain is TUNNEL and climbed_into_tree (bake/room_rules/room_facts/trees.py, twin tools/found_gd/rooms/room_facts.gd) goes from FOREST to FOREST only. After FIX.1692 107060 stands at 10.07 and 107061 at 7.62, so up leads 2.45 down. A rule 'up from a room up a tree is up the tree' adds 107061, 108066 and 17770, the last wrongly (a stone tower). Needs the GDScript twin, a new found.json and solver floors. aloft_decks reads down exits only and does not see the pair. Details: storage/bake-review-1221/checks/fix-1692-v2-1225.md.

## Left out of the bake of 2026-12-25

cad6362d58 did not go into tonight's bake (reported by the session "Bake maintenance", not yet reproduced here). Beside the package's other branches test_stands_aloft_reading fails (96 != 93, 39 != 41),
and test_cave_shell_ways and test_ground_ways break in stands_aloft: "'Sky' object has no attribute 'look_sky'" (their stand-in Sky).
Next action: after tonight's landing merge main into fix/1693-1225, find why the two counts moved (a real change of rooms or an outdated number), give the stand-ins what stands_aloft reads, hand over again.

## Cured 2026-12-26

4331e2a1dddd49d0ef21113029303bd78b979ef7: the three failures reproduced on bake/nb-joint-1225 @ bc840ca423 and cured without waiting for its landing.
- The counts were totals over the whole map: other branches added three tree rooms on the land and three in spaces, and took two from the closed tunnels. The fix itself still adds exactly 107061, 107062, 111431 and 111432 on both bases.
  The test now holds the rule (an indoor room is aloft only under an open look_sky) and no totals; it turns red with the old rule and with no indoor rule at all.
- The stand-in sky of test_ground_ways, which test_cave_shell_ways borrows, answers look_sky.
On both bases OK: test_stands_aloft_reading, test_cave_shell_ways, test_ground_ways, test_way_placement; test_room_facts OK on its own base, one failure on the joint branch that is there without this fix too. No gate, no bake.
found.json has to be refreshed with it: its list of aloft rooms lacks 107061 and 107062.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
