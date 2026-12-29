---
id: "FEAT.896"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
verification: {"scenario": "A design with proof of which rooms stand as one building and how one fitted roof covers them; no grouping code lands without its proof table"}
topic_plan: "self"
fast_check: "python3 -m pytest tests/test_one_building_rule.py"
deep_check: "bake of one place with shots, by the coordinator"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "feat/house-one-building-1229"
worktree: "mume3d-hk-building-1229"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-building-1229", "branch": "feat/house-one-building-1229", "started": "2026-12-29T09:52:59Z"}
---

# FEAT.896 — A house is one building: rooms of one house share walls and one fitted roof, ruins get a broken body instead of nothing
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A design with proof says which generator covers a cluster of rooms with one fitted roof, what every censused building becomes under the proposed grouping rule, what named ruins get, and a build plan whose steps can each be baked alone.
- No grouping code lands without its proof table, and none reverses ADR 0501 without the user's own word.
- A roof never betrays an unknown hidden room; open-sky rooms inside a house stay open.
- The four cities' rows are not changed by this ticket's first round.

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

## Request and measure

The user, 29 December 2026: "The buildings not really being a building was the issue, sort of. That roofs are separate, walls used are old kits. Rooms not proofread against their size and layout, prison cell looks exactly as town hall hearby or so." and "Not just this 3 places, this were general bugs, apparently applied everywhere". Census (storage/topics/old-kits-1229/BUILDINGS-summary.md): of 329 buildings above ground 66 have one planned roof, 62 one old cover pieced per cell, 97 a roof per room, 45 several, 20 part roofed, 29 none. Causes: map_buildings.joined() groups only stacked rooms inside an instance; no design for a cluster means the old cover (house_drawers.split, map_roof.gd); named ruins get nothing. Named places: the castle at Neni bridge (13 rooms, 12 roofs), the priest's fortress 5615-5625 (one old cover), 75954-75960.

## Decision, 29 December 2026 (House kit session)

ADR 0501 (the user: buildings are joined only by an explicit hand statement, never because they touch) stands. The general grouping rule of the design is not built; its 119 candidates are read one by one and joined by hand lines. One fitted roof by extending block_roof.py. Design: storage/topics/old-kits-1229/ONE-BUILDING.md.

## Round 2, 29 December 2026

feat/house-one-building-1229 @ 6ab26f6862, pushed, not gated, not handed over (no Godot in this round).
Done: step 1 (55 hand `one_roof` statements) and steps 0/2 (38 stored plain lids over 96 rooms; 22 fit the current
world, 16 wait for a bake). Unverified: all GDScript and tests/plain_lids_smoke.gd never run, no bake, no pictures.
Open: steps 3, 4, 5. Next action: gate the tip with Godot, one independent review, bake, shots.

## Note 2026-12-30

2026-12-30: the hand's one_roof LISTS of keys join nothing in the bake: bake/layout_py/space_nesting.one_roof compares room ids with untranslated mume: keys (dry layout of Maggot's house: rooms stayed apart; one_roof true joined all nine). So several plain lids may wait for a building that is never one (plain_lids.py --check names them). Next: translate the keys in the layout record, with a dry layout of all listed places and a bake.
