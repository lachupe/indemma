---
id: "FIX.2365"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
implementers: ["Hardening"]
review: {"reviewer": "House kit", "day": "2026-12-30", "sha": "6144614066", "verdict": "land", "check": ["named_house_lid_smoke"], "source": "storage/jobs/hk-after2.log", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user's words as passed on by the Bugfixing session on the board; proof: 84bfa34f8c, 945c89564a, c8214242b8 on main, named_house_lid_smoke passed", "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-30"
---

# FIX.2365 — Standing in the caravanserai's cellar, its house model is drawn at no size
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

Found by the review of MAPEDIT.1611 (by reading, no picture): with the body in the cellar 6169 its level's lid holds no room
the house stands on, so `MapRoof.build_turf_model` (src/runtime/rooms/map_roof.gd) skips every model row and the cottage gets
size 0. From outside nothing changes. Proposal: use all rows when none is stood on, as `model_boxes` does in the bake.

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

## Note 2026-12-30

The user, 2026-12-30: "Tickets and send to corresponding sessions". Goes to the House kit track. Fix written by Hardening, not reviewed: 0d04eb807d, 6144614066, e05738b879 on origin/fix/2365-cellar-lid-1230, on Bake 2 content. Client code only (src/runtime/rooms/map_roof.gd), no bake needed, but it shows only with the caravanserai house of Bake 2. named_house_lid_smoke was red before; no green run read yet.

## Note 2026-12-30

Reviewed by House kit by reading (builder: Hardening). On branch house-kit/after-bake2-1230 @ c8214242b8, for the bake after Bake 2. The change does for a lid with no stood-on room what every other named house does already. Only one record in the data says house_stands (6164), so no other house changes. Waits for named_house_lid_smoke, asked on the rented machine as hk-after2.

## Independent review 2026-12-30 · 6144614066 · House kit

- reviewer: House kit
- day: 2026-12-30
- sha: 6144614066
- verdict: land
- check: named_house_lid_smoke
- source: storage/jobs/hk-after2.log
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c

## Note 2026-12-30

named_house_lid_smoke, plain_lids, kit_load and scripts_compile smokes pass on c8214242b8 (hk-after2).

## Note 2026-12-30

Gate of house-kit/after-bake2-1230 @ c8214242b8 on the old world: red (7 Python modules, 5 smokes, none names a file of these three fixes). To be gated again once Bake 2 is on main; not handed over for landing before that.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user's words as passed on by the Bugfixing session on the board; proof: 84bfa34f8c, 945c89564a, c8214242b8 on main, named_house_lid_smoke passed. Recorded by bc410bdf-7d74-5f6b-bc84-caa0fd7f992c.
