---
id: "FEAT.390"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# FEAT.390 — Profile repeated post-bake test work before changing phase selection

Type: research
Depends on: FEAT.389
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

Profile the post-bake gate, beginning with `tests/test_bake_stale.py`, and trace any repeated selections back to preflight and the before/after gate. Explain which fixtures or checks actually require newly baked outputs.

## Acceptance

- Record comparable module-level timings and dependencies for each candidate. Distinguish duplicate execution from different checks that happen to share a module.
- Recommend the smallest evidenced change. Any later move or result reuse must preserve detection when a test, dependency, or baked input changes.
- Report the critical-path effect and keep a conservative fallback for unknown dependencies.

## Validation

Use pilot gate logs and targeted profiling. If proposing a phase move, show that an intentionally stale or changed input still turns the proper check red.

## Decisions and evidence

The post-gate in `s1128b` took 153 s, with roughly 140 s in `test_bake_stale.py`. The before and after module lists were already disjoint in the sampled packages. FEAT.357 owns existing preflight behavior.

## Handoff / resume

Profile after collecting the pilot baseline. Any change to gate selection follows the evidence.

## Closing reason 2026-12-31

Overtaken: the test it was to profile was removed (6826788b6d).

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
