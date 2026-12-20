---
id: "FEAT.694"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Board and orga"
verification: {"test": "One Codex index, all Claude links and no stale paths"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_agent_skills tests.test_workspace_links"
deep_check: "tools/agent_types.py --check and landing gate, no runtime changes"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "handed-over"
branch: "feat/694-codex-index-1220"
worktree: "mume3d"
stage_note: "One Codex index, Claude links preserved, 33 focused tests passed"
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/694-codex-index-1220", "started": "2026-12-20T09:48:53Z"}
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
