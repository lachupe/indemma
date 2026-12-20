---
id: "FEAT.694"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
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
