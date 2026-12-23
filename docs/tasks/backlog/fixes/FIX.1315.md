---
id: "FIX.1315"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Each form of a hand-built group command is found by the forbid"}
topic_plan: "self"
fast_check: "the test of the forbids; group_manage_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1229-1315-checks-1223"
worktree: "mume3d-bf-small"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-small", "branch": "fix/1229-1315-checks-1223", "started": "2026-12-23T19:07:20Z"}
---

# FIX.1315 — FEAT.482 follow-ups from the architecture recheck: the group.commands forbid's sample and gaps, wording nits, Assist changelog
## Goal and scope

Request: none from the user; the independent architecture recheck of FEAT.482, 2026-12-20 (below).
Outcome: The forbid on group.commands catches every way of building a group command by hand, names are compared by command word, and the texts are right (N1-N4).
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: group.commands, group.leader (docs/contracts/facts.json)

## Acceptance

- The forbid finds each form named in N1, and has a sample line.
- A raised hand's button shows for a name formed differently (N3).
- Disband is tested while the leader is unknown.

## Validation

- `test_facts.py` or the test that reads the forbids; `group_manage_smoke`.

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
