---
id: "FEAT.897"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "927ad807-151c-5fc8-8bcf-b5815dc2ebac"
verification: {"visual": "whole-room views of the three sample places after a bake show one faceted vault, piers and lamps as the room words say"}
topic_plan: "self"
fast_check: "python3 tests/test_dwarven_small_places.py"
deep_check: "landing bake and whole-room views"
implementers: ["6f05406a-8f1e-50de-9ca7-a08a71901553", "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "fix/897-small-places-rest"
worktree: "mume3d"
assignment: {"session": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "name": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/897-small-places-rest", "started": "2026-12-31T04:18:39Z"}
---

# FEAT.897 — Small dwarven places outside the Blue Mountains city and Moria: each fitted whole on the new dwarven kit
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each listed small dwarven place is fitted whole on the new dwarven kit: every room's size, height, floor, piers, lamps and things follow its own words or its neighbours', seen in whole-room views.
- Every exit stays walkable, rooms do not overlap, floors meet at doors, and a room above another is a storey or gets a side-by-side stair (ADR 0586).
- Rock the words call natural stays rock; hidden ways are neither shown nor named.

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

## Request and split

The user, 29 December 2026: "Ask dwarven kit codex session if you take over some dwarven kit installations. Align". Agreed with the dwarven session (01a2ba4d) the same morning: House kit fits the small places (Lhun Valley, Grey Havens tunnels and road, Dunland, Eregion, dwarven halls near Fornost, the Troll Caves' worked halls, single rooms; Bree only with its owner); the dwarven session keeps the Blue Mountains city, its homes, the old mine and all part models; Moria stays with 01a2bd47. Pattern: Mahal room 22 for grand, room 69 for craft proportions; docs/current/dwarven-architecture.md at a759e3af39; one high faceted crown per hall, half and free piers under the ribs, stations of 8 m, 14-20 m high when grand, 4-6 m craft; floors by ADR 0074 and 0186 and the words; lamps at occupied work or thresholds, dead in ruins. Base 829135d357. Rooms already on the kit and the exclusions: storage/ered1228/sites/coverage.md.

## Note 2026-12-29

Capture rooms: 119483 119484 14701 103343 103344 103345 12918 12919 12920

## Note 2027-01-02

The dark opening over a stair (4ea791f8d0, 15c5398433) is replaced for 3863 by the user's words of 2027-01-02 recorded on FIX.2545.

## Study to use, 2027-01-02

The knowledge repository holds a study no ticket cited: indemma-knowledge studies/dwarven-places-2027-01-01 (103 illustrated studies of dwarven sites outside Moria: register.md, fieldbook.pdf, priority-props.md with 24 first checks, review.md with the construction risks at 7905a77fa8: the lid over the Kizdin Crafts stair 1 to 69, the ramp, Dum Khazdul 97325, 165 hewn dependencies on 102 ways). Read review.md and priority-props.md before the next place.
