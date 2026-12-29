---
id: "FIX.1546"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "named_trees_smoke"}
topic_plan: "self"
fast_check: "named_trees_smoke"
deep_check: "a later bake shows the rows; no deeper check adds value now"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-24", "sha": "8cdeb141a215", "verdict": "land", "check": ["named_trees_smoke", "test_props_bake.py"], "remaining": "The bake (props, 5, 8t, world); a picture of 21988 after it", "source": "storage/topics/bree-finish/1223/named-trees-1546-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1546 — A tree that carries a flet with rope bridges is drawn low, and three small faults of the named trees
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 21988's trees reach the size their words give; the crowns below the rope bridge 21924 stay under it.
- 21462's tree is ordinary size, still on the west bank.
- 6972, 99113 and 18194 have no tree row; every other room's rows are unchanged.
- named_trees_smoke checks the flet rule and fails without the fix.

## Validation

named_trees_smoke (rule: a flet that rope bridges lead from holds its tree, a room that is itself a rope bridge does not); tests.test_gate_syntax.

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

## Goal, cause and decisions 2026-12-23

Found by the check of FEAT.717's open rooms, not asked for by the user. Evidence with quotes: <storage>/topics/bree-finish/1223/trees-four-rooms.md. Start after FEAT.717 is on main, one branch for the next bake. 1. 21988: outcome, the mellyrn stand tall and hold the flet 22031 ('This large flet high up in the tree'; 21988: 'surrounded by the tall mellyrn that are homes for the Galadhrim ... carries several flets among its branches'). Read in code: TreeStand.held_by_tree() leaves out a room with up_a_tree when it has the bridge flag, so the massive tree is cut to the ordinary height, 5.6. Expected but not proven by a run. The rule should tell a flet from which rope bridges lead apart from a room that is itself a rope bridge (21924 keeps cutting the crowns below it). A rule, not a list of rooms; check 22030, 22032 and 22033, which are up in a tree too. 2. 21462: ordinary size. The words ('the trees overhang the river') name no size; 'large' came from the reread rr-7 with an empty note. Its place on the west bank stays. 3. 6972, 99113 and 18194: bake/props/decide.py writes a tree row from a reading that says 'none' or 'barely a tree'. The game drops it (names_none), so nothing wrong is drawn. Write no row, with the word pattern the game already uses, in one place. Decided by the Graphics session from the room texts. Points 2 and 3 need a bake; point 1 may need none. Acceptance: 21988's trees reach the size their words give and 21924's stay under its bridge; 21462's tree is ordinary; the three rooms have no tree row and other rooms' rows are unchanged. named_trees_smoke checks point 1 as a rule, without the fix it fails.

## Cause as proven, round 3 (2026-12-24)

Point 1's cause is the flet 22031 over 21988: it carries the bridge flag, so TreeStand.held_by_tree() did not skip it and its room cut the crown of the massive tree standing south-west. The ticket's earlier expectation (north-west corner cut by 22025 and 22026) is disproved: the baked north-west row is refused by usable() at run time, so the corner rule roomier was taken out. One probe of the game code over all 3102 drawn rooms with a living large or massive named tree: 21988 draws 5.65 on origin/main and 13.11 on this branch, same place; it is the only room that differs. Rule kept: a bridge-flag room holds a tree only when all its added props are crossings and its note names no junction (named_trees.json junction), so 11320 and 21924 keep cutting.

## Independent review 2026-12-24 · 8cdeb141a215 · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-24
- sha: 8cdeb141a215
- verdict: land
- check: named_trees_smoke, test_props_bake.py
- remaining: The bake (props, 5, 8t, world); a picture of 21988 after it
- source: storage/topics/bree-finish/1223/named-trees-1546-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Note 2026-12-24

Sent to the Bake session at 520f12416b for the bake after the coming one; the only red is warm_kinds_smoke, main's stale list.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
