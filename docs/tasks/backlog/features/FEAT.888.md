---
id: "FEAT.888"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "c0ef92c338ab 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.888 — House parts the new kits still borrow from the old ones: posts, pillars, leaves, gates, hewn rock, earth, an elven battlement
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

## 29 December: joined with FIX.2246

feat/missing-house-parts-1229 @ df9db6ece4 carries both works. Model on nb10: 6,834 old visible sides, 3,150 gone, 3,684 left (dwarven 3,127 of all kinds, natural cave faces 552, 5 single ones). Not rendered or baked yet.

## Second pictures

71 pictures of the refitted pieces look right: doors fill their openings, the iron gate fits its arch, hewn rock and earth turn their face to the room. test_door_fit fails three cases (3373/3855 and 18815), the same rooms as on main. Next: merged through the readings branch into integration/house-kit-bake-1229a.

## Pictures of ruins, battlements and black stone

Run hk-parts4 on 98eba3284e: 13 pictures, 100 Python tests passed. Elven battlements good. Faults: daylight between pillar shaft and head/foot; black stone reads brown with dark mortar; Edhil ruin mixes block and smooth panels with a step; its door looks new. Back with the parts worker.

## Dwarven pieces: measured profiles

Asked by the dwarven session, 12-29: any new dwarven house piece matches the pier section, shop and civil profiles in mume3d-knowledge/proposals/dwarven-architecture-2026-12-29 (a2b0acb): the shaft cuts and corbel proportions of the carved wall half column in FEAT.844. No dwarven piece is in work here now.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
