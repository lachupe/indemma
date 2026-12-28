---
id: "FIX.2197"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "From 97325 both ways the hall is visible, 61 shows the mountain peak and 69 has clear headroom to its ceiling."}
requests: ["0e6f48e96803042646f82c7808a8ca6e", "49979c07402739c6f64b1da9ab6f440d", "f906e676f24ae959f016b79aa4054b1e"]
---

# FIX.2197 — Black geometry obscures Dum Khazdul, the mountain in Gabil Felak and the ceiling in Kizdin Crafts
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

## Covers

Blue Mountains, 2026-12-28. Reporter 86c4c606. | Room | Request | Picture | | --- | --- | --- | | Dum Khazdul (97325) | Hmm, not fixed. Dom Khazdul is still ripped | <keep>/finds/request-pictures/0e6f48e96803042646f82c7808a8ca6e.webp | | Gabil Felak (61) | tops of the mountains are also coverred | <keep>/finds/request-pictures/49979c07402739c6f64b1da9ab6f440d.webp | | Kizdin Crafts (69) | ceiling here as well | <keep>/finds/request-pictures/f906e676f24ae959f016b79aa4054b1e.webp | The westward 97325 picture also shows cut pillars. The eastward fixture on FIX.2181 still shows a wedge after the floor correction. Check the same obstruction in 61 facing the model bm_zirakzigil and 69 looking upward. Preserve shadowed headroom, the lower landing and the exit to the west.

## View checks

Capture rooms: 97325, 61, 69 97325 eyes west and east. 61 north above the doorway. 69 up toward the ceiling.
