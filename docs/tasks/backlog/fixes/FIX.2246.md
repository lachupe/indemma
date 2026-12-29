---
id: "FIX.2246"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2246 — Retire the old wall kits where a kit is chosen: every people and material resolves to house parts, no place falls back to assets/wallkits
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

## Request and evidence

Request: the user, 2026-12-29: "Most importantly - old wall kit still being in use"; earlier that night: "make them ALL use new kit ... RETIRE ALL OLD KITS". Measured counts, cause and split: storage/topics/old-kits-1229/PLAN.md (census.py, visible.py, OLD-KITS.tsv).

## 29 December: built, in review

fix/retire-old-kits-1229 @ 270c4a065c: 2,593 of 6,834 visible old sides converted (model on nb10 data, no bake yet); 4,241 left, of these 3,069 dwarven (own session). Storage: topics/old-kits-1229/KITS.md.

## 29 December: review mended

fix/retire-old-kits-1229 @ 0d8cec9535: one kit per face and record, houses never split, stairs and side pieces follow the people, mappings as rules. Model on nb10: 6,834 old visible sides, 2,695 gone, 4,139 left (dwarven about 3,133, natural cave faces 559, cut rock 322, earth 120). Goes on in feat/missing-house-parts-1229 (FEAT.888), which wires in the new parts.

## Note 2026-12-29

In work on branch fix/no-old-kits-1229 (worktree mume3d-hk-nokits-1229): census in storage topics old-kits-1229/NO-OLD-KITS.md, then retirement of remaining old kit uses. pickup refused: the record has no Acceptance bullets.

## Living wood design approval, 29 December 2026

User on the living-wood wall preview in House kit Rivendell — “Ow, nice. well, go with this concept”. Keep the sculpted bark, interwoven boughs and leaf details of 3cb32ec695 for the Wooden Foyer, Treehouse Hallway and Arcanum’s Branch, assigned by c92d22d25b. This approves the model direction only. Inspect the installed rooms after bake.
