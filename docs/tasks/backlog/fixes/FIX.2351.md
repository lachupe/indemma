---
id: "FIX.2351"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "House kit session, chat", "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"}
closed: "2026-12-31"
---

# FIX.2351 — The village well's model is ugly and needs a better one (havens_osse_well)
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

## Note 2026-12-29

Split from MAPEDIT.1765 (the reporter, 2026-12-29: "standing riiight in the very ugly model of the fountain"). The standing place is cured there; the model havens_osse_well itself is not. For the models session.

## Note 2026-12-31

31 Dec, seen in the game on world-dbe85e8a: Osse's Well at 1669 draws the new carved stone well with windlass, rope and bucket, from the eyes and from above; the ugly model is gone. Pictures: storage/topics/after-bake1230e/d-tickets.jpg.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: House kit session, chat. Recorded by bc410bdf-7d74-5f6b-bc84-caa0fd7f992c.
