---
id: "FIX.1315"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1315 — FEAT.482 follow-ups from the architecture recheck: the group.commands forbid's sample and gaps, wording nits, Assist changelog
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

## From the independent architecture recheck of FEAT.482 @ 4a88bf6872 (2026-12-20, verdict pass with nits)
Report: `<storage>/reports/arch-recheck-feat482-4a88bf6872.md` on the edit machine.
- N1 (low): the `group.commands` forbid misses single-quoted strings, `str("group ", w)`, `.format()`, `join` and
  `"group" + " " + w`, and has no `sample` line (ADR 0212 asks for one). Widen the pattern and add a sample.
- N2 (nit): `group.leader` "sees" says "where neither names anybody"; when groupLeader is present the Followers leader is never
  consulted (group_state.gd:695). Reword.
- N3 (nit): `add_word` leaves the player's own follower entry out by exact string match (group_state.gd:774); a differently
  formed name in a raised-hand message suppresses that hand's button. Compare by command word.
- N4 (nit): Assist with no known leader is now disabled; the FEAT.482 changelog line does not say so. Add a CHANGELOG entry
  through the next branch's `Changelog:` trailer.
- Still untested from the first review: Disband offered while the leader is unknown.
