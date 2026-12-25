---
id: "FIX.1731"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "After leaving a guild room or opening the guild for a new teacher who gives no table, GuildWindow shows the asking/empty state and not the previous teacher's rows or title."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/trade_windows_smoke.gd"
deep_check: "Stand-in play test moving between guild rooms; no extra deep check needed beyond trade_windows_smoke once TradeState clears teachers on room change and GuildWindow stops falling back to an unrelated teacher"
track: "Testing track"
---

# FIX.1731 — Guild window shows the previous teacher's table for a new teacher that gives none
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

## Confirmed 2026-12-25

Reproduced in headless Godot: after opening guild for Erestor in room 1001 and receiving Erestor's table, moving to room 1002 and calling open_guild('Glorfindel') where guild.list finishes 'done' with no teacher table leaves GuildWindow showing title='Erestor teaches spells' and Erestor's rows. Root causes: TradeState.entered() never clears teachers/last_teacher (unlike inn_offer and open_shop's reset_shop()), and GuildWindow.matching_teacher() falls back to state.last_teacher even when keeper is non-empty and unmatched.
