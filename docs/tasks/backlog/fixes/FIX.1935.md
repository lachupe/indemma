---
id: "FIX.1935"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1935 — Orcish gate model has stones wound inside out: slits show through it at a slant (75 sides)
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

## Cause and count

Found with FIX.1922 (same fault as FIX.1681): wallkits/orcish/gate has 1348 of 7034 triangles wound inside out; the shader culls back faces. Offline slit positions 95, after tools/meshy_kit/turn_blocks.py 9. 75 edges draw it. Not seen in the engine yet. The user's yes on FIX.1681 covered the mannish panels only: show a before/after picture. Notes: storage/topics/bugfixing-1224b/1922-findings.md.

## House kit check 2026-12-30

Overtaken, not repaired: the orcish wall kit is retired and no side in tonight's world uses its gate. test_retired_kits passes. The model file itself is unchanged and still inside out, should anything point at it again.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
