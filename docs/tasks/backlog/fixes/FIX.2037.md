---
id: "FIX.2037"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2037 — Two kit walls over lava end short of the drop (96690 north, 116587 north)
## Goal and scope

Request: found while counting banks for FIX.1937.
Outcome: at 96690 north the kit wall over lava reaches 4.4 of 4.6; at 116587 north the courses reach 4.15 of 4.6 (that side also has a gate without a ramp). Owner: step 7s.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The courses of 96690 north and 116587 north reach the floor above within 0.1.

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

## House kit check 2026-12-30

Stays open: in tonight's world the walls still end 0.45 m short (foot at -4.6, height 4.15).
