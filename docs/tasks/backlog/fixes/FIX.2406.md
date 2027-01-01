---
id: "FIX.2406"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
verification: {"scenario": "With the one_roof keys bound, every building of the world lays out with no NotBuilt and no kit roof steps back to an older lid"}
topic_plan: "self"
fast_check: "tests/test_plain_lids.py tests/test_one_building_rule.py tests/test_edges_houses.py"
deep_check: "offline full-asset layout of the whole world; in-game check after the bake"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "fix/one-roof-keys-1230"
worktree: "mume3d-hk-angmar"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-angmar", "branch": "fix/one-roof-keys-1230", "started": "2026-12-30T13:18:26Z"}
---

# FIX.2406 — Rooms listed under one roof do not join: their keys are never bound
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Rooms listed under one `one_roof` line join into one building.
- No building of the whole world asks for a kit house design that is not built.
- No kit roof steps back to an older flat lid because its room joined a house.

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

The hand layer lists rooms that belong to one house (`one_roof`, FEAT.896). The bake compares those keys (`mume:<server id>`) with map ids
without translating them, so 160 of the 169 listed keys never match and the rooms keep separate roofs.

Seen in the game: a house of several rooms still shows a roof per room (large farmhouse, old castle, Tom Bombadil's house, Angmar's citadel).

Fix on branch fix/one-roof-keys-1230 (54aa465792): the keys are bound in `overlay_load.bind_spaces()` and its GDScript twin. Measured offline:
30 places and 152 rooms change building, 1296 to 1200 buildings, no lid gained or lost. Before it can be baked:

- the design `farmhouse-stone-kept-0.0-1.0.front-1.1.right-2.0.right` for the large farmhouse is built (else the bake stops)
- 1361 keeps its kit roof
- five groups whose words are doubtful are judged (list in storage/topics/angmar-roads-1230/ONE-ROOF.md)
- found.json is refreshed

## Note 2026-12-30

Farmhouse design built and 1361 keeps its roof on fix/one-roof-keys-1230 @ c2dca63d2d; last round: Dwaling's inn rule and one tower pair. Then review and gate, for the bake after 12-30's 14:30 one

## Note 2026-12-30

Review HOLD at 8011fab0c0: one more unbuilt house design (78443-78445) and a lost kit roof (104625/104626); being fixed. Gate and buildings checks otherwise green (two old reds, FIX.2413)

## Note 2026-12-30

Second review HOLD at f6abb39839: stale tower_bodies.json and one map smoke that would go red after the bake; being repaired, all stored tables keyed by building are checked. Not for the bake waiting now

## Note 2026-12-30

Basketmaker's House 104625 and Bedroom 104626 share one roof: the bedroom's text says it is 'separated from the main part of the house by a screen', and MAPEDIT.1038 (the user) made the farm one instance. The bedroom loses the lower roof of its own.

## Note 2026-12-30

Must land together with its own bake: 11 orphaned plot designs are removed on the branch and the present baked world still names 10 of them, so landing without the bake would leave those houses without roofs. Review at 26e70a5e99: roofs and data fine; buildings_smoke's lid measure (FIX.75) misjudges joined houses led by a tower (9177, 11453) and is being repaired, no exemption.

## Note 2026-12-30

Handed to Bake for 2026-12-30 22:00: fix/one-roof-keys-1230 @ 9e13f78e63 (contains next-bake2 @ d922037f37). Needs the found refresh and the bake. Lid check repaired and proved red on two broken towers. After the bake look at: farmhouse 104625/104626, barnyard 117467, cart path barns 120667 and 120674, Jasper's tavern 17798, orc outpost 9177, castle 11453, Angmar 102823. Older fault seen on main too: bare brown ceilings without a lid at Angmar 102808 and 102848 as seen from 102823, cause unknown.

## Note 2026-12-30

Final for the bake of 2026-12-30: fix/one-roof-keys-1230 @ cf4b677aa3 (contains the whole queue and 33 door rows for FEAT.851 and the hobbit burrow). tools/found_refresh.sh refuses once after this fix, because found.json's placements stamp is made from the bound hand data and the one_roof keys now bind; the package's found phase (run, accept, bake-input) is not affected.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: not provable on main alone: the joined roofs also need FIX.2502, which is not landed. Missing: one outside picture of a joined roof after it lands.
