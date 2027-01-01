---
id: "FIX.2332"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2332 — Dwaling village seen from the fish market (17242 north): a castle wall in front, a large house standing on two hobbit holes
## Goal and scope

Request: seen 2026-12-29 by the Bugfixing session on the pictures for FIX.2310 (storage/topics/bugfixing-1224b/2310-sheet.png, 2310-zoom.png); the same before and after that cure.
Outcome: the way to the village square is lined by "rows of neat hobbit houses" (room text of 17242), with no battlements, and no house stands inside another.
Depends on: none
Constraints: FEAT.739 and the house kit sessions own villages of the Shire: ask before building. Exits stay as they are.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- It is named what draws the wall with battlements on the south side of space:village-square-of-dwaling, and it is gone there and at every other Shire place.
- No hill of a village icon lies under the large house beside the green; counted over both Shire village icons.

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

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: half met. The battlemented wall is gone (guarded by test_side_compose.py). The large green house still stands over the village's own west houses: it is no part of the village but the legend home east of 114930, whose hand row puts it into the village's cell. The count over the other Shire places is missing.
