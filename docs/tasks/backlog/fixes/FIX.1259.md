---
id: "FIX.1259"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "701b87d2aa85 2026-12-18"
stage: "live"
stage_note: "Coordinator \u00b7 identify builder with ticket_review.py attribute FIX.1259 --session=ID \u00b7 Coordinator \u00b7 blocked \u00b7 set a verification method and pass condition with task_index.py route"
---

# FIX.1259 — Main red: doorway_openings_smoke (gate opening depth vs piece) and door_leaf_kits_smoke (dwarven opening 0.75 wide, pair leaf without pieces) at e2421f3947
## Goal and scope

Main is red at e2421f3947 (the coordinator's job mainred1218 on a clean origin/main, logs `<storage>/tmp/indemma-gate-537224/tests/`):
- doorway_openings_smoke: cavekit/gate, cavekit/gate-rock, dungeonkit/gate, wallkits/dwarven/gate, wallkits/numenorean/gate: "the opening's depth is the piece's" (1.40 / 2.45 against the opening's recorded depth 1.1 / 1.85 / 0.9).
- door_leaf_kits_smoke: "The dwarven opening, measured on its doorway, is 1.5 x 3.05: (0.75, 3.05, 0.45)" and "A pair leaf has its pieces".
Suspects named by the coordinator: FIX.794 2e7bc00cfb (an opened door's leaf swings on its hinge) or the 12-17 doors-in-carved-doorways change. Find which change broke the rule and fix the cause in one place; the tests guard rules and stay as they are unless a test asserts map state rather than a rule.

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
