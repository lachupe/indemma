---
id: "FEAT.694"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "One Codex index, all Claude links and no stale paths"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_agent_skills tests.test_workspace_links"
deep_check: "tools/agent_types.py --check and landing gate, no runtime changes"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "8e384e1dd880 2026-12-20"
proven: "8e384e1dd880 2026-12-20 test_agent_skills.py,test_agent_types.py,test_workspace_links.py"
proof_landing: "8e384e1dd880 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "abcf55651a0967d0f5489ff723228efedca142fc7eb4e3f28af4f3c6a9dc041e", "topic": {}, "checks": {"ticket-1": ["pass", "Both client and workspace .agents/skills list only indemma-index. skills/session/indemma-index/SKILL.md points to docs/agents/skills.md."], "ticket-2": ["pass", "All 44 Claude entries match the generator. tests/test_agent_skills.py covers missing, moved and stale links, migration, and preserving real folders."], "ticket-3": ["pass", "tools/agent_types.py skill_links filters Codex by the single index name. The workspace migration test adds other bodies without expanding the Codex list."], "fast_check": ["pass", "Recorded proof at 8e384e1dd880 includes passing test_agent_skills.py and test_workspace_links.py."], "deep_check": ["pass", "python3 tools/agent_types.py --check passed independently. Landing 3be561f03b preserves the reviewed generator and discovery paths."], "test": ["pass", "Matching proof also covers test_agent_types.py. Workspace lists one index, all Claude links resolve and stale paths are detected."], "regression": ["pass", "Inspected workspace_links.py and agent_types.py. Workspace links point to discovery directories, so migration reaches the workspace. Relative links, idempotency and copy preservation tests protect Claude and local folders per ADR 0442."]}}
closed: "2026-12-20"
---

# FEAT.694 — Keep one Codex skill index and load individual skills on demand
## Goal and scope

Request from the user on 2026-12-20 in Board and orga: "Keep one Codex skill index and load individual skills on demand".
After FEAT.665, tools/agent_types.py owns discovery links. Keep the shared grouped bodies and Claude shortcuts.
ADR 0442 revises the Codex discovery part of ADR 0412. No runtime facts change.

## Acceptance

- Codex discovers just indemma-index in the client and through its workspace link. It points to the grouped catalogue.
- Claude links still resolve to every skill. A moved or missing link is detected, old Codex links are removed on generation and real folders are preserved.
- Adding another procedure requires no additional entry in the Codex startup list.

## Validation

tests/test_agent_skills.py, tests/test_workspace_links.py, tests/test_agent_types.py. Run tools/agent_types.py --check and the landing gate.

## Decisions and evidence

This session listed 41 Indemma names and paths without descriptions. The catalogue still describes each procedure.

## Handoff / resume

Updated 2026-12-20 CET. Depends on FEAT.665 grouped skills.

## Independent review 2026-12-20 · 8e384e1dd880 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · Both client and workspace .agents/skills list only indemma-index. skills/session/indemma-index/SKILL.md points to docs/agents/skills.md.
- ticket-2 pass · All 44 Claude entries match the generator. tests/test_agent_skills.py covers missing, moved and stale links, migration, and preserving real folders.
- ticket-3 pass · tools/agent_types.py skill_links filters Codex by the single index name. The workspace migration test adds other bodies without expanding the Codex list.
- fast_check pass · Recorded proof at 8e384e1dd880 includes passing test_agent_skills.py and test_workspace_links.py.
- deep_check pass · python3 tools/agent_types.py --check passed independently. Landing 3be561f03b preserves the reviewed generator and discovery paths.
- test pass · Matching proof also covers test_agent_types.py. Workspace lists one index, all Claude links resolve and stale paths are detected.
- regression pass · Inspected workspace_links.py and agent_types.py. Workspace links point to discovery directories, so migration reaches the workspace. Relative links, idempotency and copy preservation tests protect Claude and local folders per ADR 0442.
