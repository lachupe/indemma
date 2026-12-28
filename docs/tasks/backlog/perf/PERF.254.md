---
id: "PERF.254"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Editing tuft_sink invalidates only actual consumers, without missed active edits, report held counts and start times"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Differential include checks for nested, disabled, missing, changed and shared inputs across renderers"
deep_check: "After PERF.226 compare changed and held kinds on an isolated one-include update and a control"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Performance", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "fb7a7ffe-4e21-40b9-9316-289885336cd4", "prclaude fixer PERF.254", "worker-fixer-PERF.254-6d83af58"]
landed: "86f51eb9d80a 2026-12-27"
landed_work: "574ffc95aa27"
review: {"reviewer": "Independent Claude Opus 48a96c49", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "5df8fd081f", "verdict": "land", "check": ["test_shader_inputs.py"], "measured": "50 unnecessary include edges removed. tuft_sink affected shader rows 128 to 2, rock_held 229 to 91, no missed active dependencies across three renderer families.", "remaining": "Live held counts and startup times after a tuft_sink-only edit versus a control with PERF.226.", "source": "storage/perf/shader-resume-1227/includes-resolution.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "landed": "86f51eb9d80a 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.254 — Limit shader update invalidation to the includes a variant uses
## Goal and scope

User on 2026-12-27 asked why shaders take so long every time and whether simpler structures help. The shader entries own the sources they use. Keep the existing renderer and the conservative dependency hashing on Performance's 50ca7aceb0 branch (ADR 0561). No change to cache policy, shader logic, graphics choices or visuals.

## Acceptance

- A change to tuft_sink reaches tuft alone. Held-rock code reaches only the variants that need it. Keep every active transitive dependency across renderer families. No new runtime parser or variant.
- Move the optional dependencies to their real consumers where possible. Prove the same preprocessed shader behavior and interfaces. Keep the shared helpers in one place. Preserve instruction and texture limits.

## Validation

Compare transitive fan-out and active includes before and after with tools/shader_inputs.py for all renderers. Report both static roots and catalogue rows. The live held-time measurement depends on PERF.226. Report any one-time invalidation cost separately.

## Decisions and evidence

At 7f21d64c93 a conservative walk reaches 16 roots and 128 catalogue rows for tuft_sink. Active on one entry and two rows. rock_held reaches 27 versus 10. This affects updates, not identical starts. Evidence in storage/perf/shader-resume-1227/audit.txt and deps.txt.

## Handoff / resume

2026-12-27. No edits to Performance's active cache files or the warm catalogue.

## Independent review 2026-12-27 · 5df8fd081f · Independent Claude Opus 48a96c49

- reviewer: Independent Claude Opus 48a96c49
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 5df8fd081f
- verdict: land
- check: test_shader_inputs.py
- measured: 50 unnecessary include edges removed. tuft_sink affected shader rows 128 to 2, rock_held 229 to 91, no missed active dependencies across three renderer families.
- remaining: Live held counts and startup times after a tuft_sink-only edit versus a control with PERF.226.
- source: storage/perf/shader-resume-1227/includes-resolution.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac

## Note 2026-12-27

Performance reports serial A/B/C pass on 50ca7aceb0, storage/topics/performance-check-1226/prove-225/run-1227-034546/result.txt. Performance owns combined submission fix/shader-release-1227 @ 667febe1d1 including 5df8fd081f. No separate landing request per a05a0dddbba0.

## Note 2026-12-27

Landed in c7a5ea6b09. Holding all 479 final rows constant and walking dependencies before (27155dae67) vs after, tuft_sink reaches 132 to 2 rows, rock_held 233 to 91. Live single-include held count and elapsed time remain unverified.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
