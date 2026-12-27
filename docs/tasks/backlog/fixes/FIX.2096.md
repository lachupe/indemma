---
id: "FIX.2096"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2096 — tooltips_smoke is red on main: five button tooltips repeat their word, 11 disabled controls give no reason (ceiling 9)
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

### Evidence, 2026-12-27

- Red on main `049c22b380` and on `integration/client-fixes-1227` @ `6bd7f906d4`, two of its checks: "no tooltip repeats its control's words" (Kill, Open and others in `HudLayer/BottomBars/FightRow/SkillCells/Skills`) and "disabled controls without a reason: 11, ceiling 9" (among them the mode letters of the command row).
- Wanted: each of those tooltips says something its button does not, or goes; each disabled control says why. The ceiling is not raised.
- Run: `<storage>/rented/results/probe-joint-smokes-1227-1227-152036-3048799` on arch.

## Validation

tooltips_smoke
