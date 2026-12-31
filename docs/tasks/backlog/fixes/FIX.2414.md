---
id: "FIX.2414"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2414 — Regenerate the elven roofs for the joined elven houses, and the Havens miniatures with them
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

Depends on FIX.2406 (one_roof keys bind) being baked.

Problem: since the one_roof keys bind, 17 rooms of elven houses in hidden-passage, elven-village-2 and the-grey-havens stand in one building with their neighbours, but data/house_kit/elven_roofs.json was planned before: it keeps inner gables between them, and 1361 (entranceway farmhouse) still has an elven roof of its own beside a kit lid.
Do: after a bake with the one_roof fix, run tools/house_lab/elven_roofs.py on the new world. Then rebuild assets/house_parts/small_towns/havens_harlond*.glb and havens_forlond*.glb (tools/house_lab/havens_small.py --world=<baked world> --half=both, with their import records and stand-ins): elven_roofs.json is in their fingerprint, so tests/test_havens_small_landmarks.py fails until they are. Decide 1361: regenerating drops its elven roof (the joined house reads mannish), so lid all five rooms in own_lids.py and remove FARMHOUSE_BARE.
Look: the Grey Havens miniature and houses 1502/1503, 1592/1593, 1599-1604, 1692/1693, 1701/1702, 1734/1735, 1958/1959.
Cost: the file is a bake input (step 3l), so it rides on a planned bake; the miniatures need a baked world first.

## Note 2026-12-31

test_house_drawers_ratchet is red on main 2081f0838b because of this: test_the_elven_roofs_are_planned_on_this_map and test_no_known_room_comes_to_an_old_drawer list the elven rooms (1361, 1502, 1503, 1592 and others). Also named in FIX.2357.

## Note 2026-12-31

2026-12-31: the user: "And fix the test" (test_the_elven_roofs_are_planned_on_this_map). The fresh list was made on the world of bake1231b (key b9cf47c4): 17 roofs change, the roof of 1361 goes, homes and houses stay. The bake reads the list, so it goes with the shared city bake.
