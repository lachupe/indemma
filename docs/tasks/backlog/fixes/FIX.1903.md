---
id: "FIX.1903"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1903 — A word rule sets an archway in palisades and caves where the words say opening or empty doorway
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Found

26 December, against ADR 0083 and the user's "never a single archway": built archways at 112241 (opening in a palisade), 7871 ("the wall was broken to form an archway", a hacked dungeon wall), 119274 ("empty doorways") and 119144 (troll caves), 116454 west and 109584 north. Rule: data/props/registry.json "exit:opening" -> archway, applied in bake/props/decide.py about line 693; bake/edges/doors.py way_reading() then makes a wooden arch of a timber one. Suppressed by hand at 112241 and 7871 only. Root: what an opening becomes must follow what bounds the room (palisade: a gap or gate; cave rock: the mouth; hewn wall: a doorway). Related: built hearths where the words say fire pit (118888, 118892 suppressed).

## Rule built (2026-12-26)

feat/orc-walls-776-1226, commit 6a4c14d172: a doorway, opening or portal reading no longer makes an archway; only words that name an arch, arcade or gateway do (bake/props/decide.py, outcome no_arch). 804 archway items at sides: 549 drop in 491 rooms, 255 stay. Not baked. After the bake look at the about 76 sides that also carried an arch model file.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
