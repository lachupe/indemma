---
id: "FIX.1308"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Generated worker definitions checked against source can receive named test proof, unrelated configuration cannot"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_tied_feed tests.test_agent_types"
deep_check: "Verify FEAT.663 range and landing gate, no map change"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "0524728b54d8 2026-12-20"
proven: "cc63693b0bfb 2026-12-20 test_agent_types.py,test_tied_feed.py"
proof_landing: "0524728b54d8 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "1372a808e7ada12ffeb7d6539953ffff59d2ef9e4206ffead58b3b37a2de75d0", "topic": {}, "checks": {"ticket-1": ["pass", "tools/land_stages.py test_only requires test_agent_types.py, checks generator-owned TOML paths, and compares git show output for the fixed SHA byte for byte with agent_types.outputs."], "ticket-2": ["pass", "tests/test_tied_feed.py rejects changed committed bytes despite local corrections, unrelated agent config and missing generator test. test_only retains the tools/tests requirement and both tickets still required review."], "fast_check": ["pass", "Gate proof cc63693b0bfb records passing test_agent_types.py and test_tied_feed.py."], "deep_check": ["pass", "Replayed test_only on 0ea5b7434f..f94fedcbb8 with 39 changed files. Returned exactly test_agent_types.py and test_task_index.py. Gate at cc63693b0bfb passed."], "test": ["pass", "tests/test_tied_feed.py test_only_exact_generated_codex_forms_with_their_test_are_tool_changes proves exact committed forms qualify despite local edits and unrelated files fail."], "regression": ["pass", "Inspected land_stages.move. Eligibility still precedes gate_proof, and missing evidence retains the existing proof queue. No gate list, order, independent review or map routing changes."]}}
closed: "2026-12-20"
---

# FIX.1308 — Recognize verified generated Codex worker forms in tool-only landings
## Goal and scope

Board and orga on 2026-12-20, user “Fix the board please”. FEAT.663 landed as a tools change with generated agent TOML files. Its test evidence could not be collected because those files were treated as game changes. Keep ADR 0222 and ADR 0412. The owner of eligibility is tools/land_stages.py test_only. Keep generated content owned by tools/agent_types.py outputs.

## Acceptance

- Allow generated Codex agent forms only when the committed files match generator output and the ticket names the generator tests.
- Reject additional unrelated configuration or altered TOML, and retain the existing tests and tools requirement. Keep independent review.

## Validation

Run tests/test_tied_feed.py and tests/test_agent_types.py. Check the original worker-size landing and run the landing gate.

## Handoff / resume

Use the existing verification pipeline for the worker-size landing after the fix lands.

## Independent review 2026-12-20 · 0524728b54d8 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · tools/land_stages.py test_only requires test_agent_types.py, checks generator-owned TOML paths, and compares git show output for the fixed SHA byte for byte with agent_types.outputs.
- ticket-2 pass · tests/test_tied_feed.py rejects changed committed bytes despite local corrections, unrelated agent config and missing generator test. test_only retains the tools/tests requirement and both tickets still required review.
- fast_check pass · Gate proof cc63693b0bfb records passing test_agent_types.py and test_tied_feed.py.
- deep_check pass · Replayed test_only on 0ea5b7434f..f94fedcbb8 with 39 changed files. Returned exactly test_agent_types.py and test_task_index.py. Gate at cc63693b0bfb passed.
- test pass · tests/test_tied_feed.py test_only_exact_generated_codex_forms_with_their_test_are_tool_changes proves exact committed forms qualify despite local edits and unrelated files fail.
- regression pass · Inspected land_stages.move. Eligibility still precedes gate_proof, and missing evidence retains the existing proof queue. No gate list, order, independent review or map routing changes.
