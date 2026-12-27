---
id: "FIX.2094"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["Codex"]
review: {"reviewer": "secondclient", "model": "Codex high", "day": "2026-12-27", "sha": "2763b6a8bd5d", "verdict": "land", "check": ["char_sheet_smoke", "status_line_smoke", "effect_bubbles_smoke"], "source": "<storage>/readings/indemma-info/secondclient.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
---

# FIX.2094 — Match stat acknowledgements and break sheet timestamp ties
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

## Note 2026-12-27

User “Ok, i observed stale hp in avatar window and the same actually got my group mate - him moves i think also stays alwas full in his avatar window.” “Please, get on this recommented topics. Ths seems critical” “May be align with laptop sessions!” Follow-up to FIX.2066, confirmed by its owner on board 2e4f98c2fdb8. Client batch includes joint 6bd7f906d4, FEAT.816/817 and its dependency FEAT.819/820 with FIX.2093 in indemma-libs. Cover partial reports, recovery, timing and interruption without a live character.

## Independent review 2026-12-27 · 28c188b11e7b · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 28c188b11e7b
- verdict: land
- check: char_sheet_smoke, status_line_smoke, effect_bubbles_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · 2763b6a8bd5d · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 2763b6a8bd5d
- verdict: land
- check: char_sheet_smoke, status_line_smoke, effect_bubbles_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
