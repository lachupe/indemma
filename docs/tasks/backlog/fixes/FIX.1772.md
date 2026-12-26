---
id: "FIX.1772"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "A natural rock bridge is drawn in the land's rock and its ends lie below the lowest bank a deck end may have", "visual": "From 8199 the slab over the gorge reads as rock and its west end does not hang over the bank"}
topic_plan: "self"
fast_check: "tests/bridge_arch_smoke.gd"
deep_check: "whole-map count of natural rock decks; one off-screen picture"
review: {"reviewer": "independent review subagent", "model": "opus", "day": "2026-12-26", "sha": "c55476e578cc", "verdict": "land", "check": ["bridge_placeholders_smoke", "bridge_arch_smoke"], "source": "review of claude/fix-1772-bridge-1226 with pictures of this SHA; its earlier HOLD on 36e5f9024c (rock colour) is lifted; gate --landing green", "topic": {}, "recorded_by": "94d0fc3b-99c8-4447-9ed6-97f2287e419d"}
implementers: ["94d0fc3b-99c8-4447-9ed6-97f2287e419d", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "handed-over"
branch: "fix/bugfixing-laptop-1226"
worktree: "mume3d"
stage_note: "Handed to Bake maintenance for the next bake: fix/bugfixing-laptop-1226 @ a807a710be9a8b9149f504a6cdc4ad3d9f3f6072, landing gate passed."
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bugfixing-laptop-1226", "started": "2026-12-26T11:01:01Z"}
---

# FIX.1772 — Stone bridge 8088 (A Sloping Bridge) is a bare pale slab with no stones, rail or edge, its west end torn over the bank
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A natural rock bridge is drawn in the land's own rock, not a flat colour.
- Its ends lie below the lowest bank a deck end may stand beside, so no lip hangs over a bank.
- No paving or rail is added: the rooms' words say a single slab of granite.
- Every bridge the catalogue names natural_rock (five) is drawn that way, not as a built deck.

## Validation

Capture rooms: 8199, 8088, 8087

tests/bridge_arch_smoke.gd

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

## Decisions and evidence

2026-12-26, Bugfixing, seen from 8199 on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics/w8199.png). That the slab is the deck of 8088 is read from its place just west of 8199, not measured. First check: which drawer makes the deck, and why it has no stone texture. Earlier: MAPEDIT.49, MAPEDIT.1365.

## Independent review 2026-12-26 · c55476e578cc · independent review subagent

- reviewer: independent review subagent
- model: opus
- day: 2026-12-26
- sha: c55476e578cc
- verdict: land
- check: bridge_placeholders_smoke, bridge_arch_smoke
- source: review of claude/fix-1772-bridge-1226 with pictures of this SHA; its earlier HOLD on 36e5f9024c (rock colour) is lifted; gate --landing green
- recorded_by: 94d0fc3b-99c8-4447-9ed6-97f2287e419d
