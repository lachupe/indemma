---
id: "FIX.1308"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Board and orga"
verification: {"test": "Generated worker definitions checked against source can receive named test proof, unrelated configuration cannot"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_tied_feed tests.test_agent_types"
deep_check: "Verify FEAT.663 range and landing gate, no map change"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "in-progress"
branch: "fix/generated-worker-proof-1220"
worktree: "mume3d"
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/generated-worker-proof-1220", "started": "2026-12-20T10:46:35Z"}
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
