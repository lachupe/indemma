---
id: "BAKE.189"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "While a package has the machine others' jobs end with 75, failure and resume keep it, the landing frees it, the user's game starts; a candidate shows the gate of exactly its commit"}
topic_plan: "self"
fast_check: "test_machine_lease.py, test_bake_candidates.py, test_land_queue.py"
deep_check: "the next bake package runs under the lease"
implementers: ["Bake", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "69d6d5829156 2026-12-25"
landed_work: "54d417eb2ab4"
proven: "691a05d341cc 2026-12-25 test_bake_candidates.py,test_land_queue.py,test_machine_lease.py"
proof_landing: "69d6d5829156 2026-12-25"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.189 — Decouple tests from the bake: candidates tested on entry, the machine held from bake to landing
## Goal and scope

Request: the user, 2026-12-24, below ("The user's plan").
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From its bake to its landing the test machine is one package's: others' slot jobs and Python runs end with 75, a failure and a resume keep it, the landing frees it.
- The user's own game starts while the machine is held.
- A branch on the candidates' list shows the landing gate of exactly its commit.

## Validation

test_machine_lease.py, test_bake_candidates.py, test_land_queue.py. Deeper: the next bake package runs under the lease.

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

## The user's plan, 2026-12-24

'Run pre-bake tests for candidates, when they enter the candidates list. May be batched. Bake once, fix fast, resume fast. Machine is free for this step. Post-bake, as we did last time. Machine is free, run all, fix failed, rerun them. When they succeed, land. This requires implementing hold of the machine'. Brief: storage/bake-review-1221/BRIEF-bake189-hold.md; branch tools/bake-hold-1224; lands after tonight's bake.

## State 2026-12-25

Built and independently reviewed (HOLD, every finding repaired with tests: storage/bake-review-1221/bake189-review.md). Decision: ADR 0550. Main 75eaca60e2 merged into tools/bake-hold-1224, landing gate running. Lands alone, no bake.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
