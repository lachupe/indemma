---
id: "FIX.2315"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2315 — Small faults of ways and doors found by reading, none seen in play today
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P3J-3, P3J-4, P3L-2 to P3L-5, storage/topics/house-kit-proofread-1229/findings.md); by reading, latent by its own counts.
Outcome: each finding is cured or answered here with its reason; code nobody calls (hang_way_door, arch_leaf_of_lid, hang_way_leaf) is deleted.
Depends on: none
Constraints: known_ways.gd, way_records.gd and doorway_openings.gd are shared with the bake: goes with a bake.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each of the six findings has a line here: cured with a test, or why not.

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

## Note 2026-12-31

From FIX.2036, closed on the user's word of 31 Dec: the hidden gate 114027:north|114113:south is still to be looked at (about 1.41 high on face a).
