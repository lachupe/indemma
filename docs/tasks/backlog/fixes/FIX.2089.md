---
id: "FIX.2089"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "hud_palette_smoke passes with its checks unchanged"}
topic_plan: "self"
fast_check: "hud_palette_smoke"
deep_check: "landing gate"
---

# FIX.2089 — The armour name keeps the old palette's colour after a palette switch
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

## Found 2026-12-27

hud_palette_smoke is red on main 049c22b380 and on the joined client fixes: stats_bar.gd, StatsBar/ARMOUR font_color shows westmarch's text_dim after the switch to imladris. Read in the code, not tried: StatsBar.use_compact() writes the names' colours once and nothing writes them again after a switch; the armour name with text_dim came with 9f0c9c5729. Found beside FIX.2075, whose change does not cause it.

## Validation

hud_palette_smoke
