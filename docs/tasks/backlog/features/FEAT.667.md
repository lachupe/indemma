---
id: "FEAT.667"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Global reader spans viewport height with sane top/bottom margins and auto-loads default entry on open"}
topic_plan: "self"
fast_check: "Focused GDScript HUD/news reader smoke test"
deep_check: "quick_gate.sh + visual check"
implementers: ["agy-ca702afd"]
landed: "09cdf2d2c954 2026-12-19"
stage: "shots"
branch: "feat/667-global-reader-1219@09cdf2d2c9540d90f1d3322389ec4c23b75a5c57"
stage_note: "Verifier \u00b7 visual \u00b7 Global reader spans viewport height with sane top/bottom margins and auto-loads default entry on open \u00b7 capture --queue"
---

# FEAT.667 — Global reader full vertical height with margins and auto-load default option
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Global reader window spans full viewport vertical height minus sane top and bottom margins.
- Opening the global reader automatically loads the default option (recent/unread news, help entry, etc.).

Capture rooms: 117088

## Validation

- `tests/news_reader_smoke.gd` (or dedicated global reader smoke test)
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `5ed7e355e9b587c0220cab2af31089e7` (2026-12-18T21:38:20.756Z, install `2d367134`), rooms: Old East Road (117088)
  > GLobal reader shall take full screens vertical space, except for some sane margin up and down. It should also load the default option automatically - recent news, or unread news or help file entry etc etc

## Request picture

- `<keep>/finds/request-pictures/5ed7e355e9b587c0220cab2af31089e7.webp` (Old East Road (117088))
