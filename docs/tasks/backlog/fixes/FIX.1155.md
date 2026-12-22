---
id: "FIX.1155"
kind: "fix"
status: "done"
priority: "P2"
area: "tooling"
renamed_from: []
owner: "unassigned"
landed: "7dd2dfa57060 2026-12-15"
proven: "74914fbc01ee 2026-12-15 test_accept.py,test_agent_skills.py,test_gate_results.py,test_godot_slot.py,test_handover_check.py,test_land_package.py,test_project_audit.py,test_session_brief.py,test_stage_evidence.py,test_status_board.py,test_status_messages.py,test_status_page.py,test_task_index.py,test_tied_feed.py,test_verify_capture_runs.py,test_verify_tickets.py"
closed: "2026-12-15"
---

# FIX.1155 — Keep sessions on the assigned goal and original decisions from startup through handover

## Goal and scope

The user, 2026-12-15

> Please, review this projects orga setup.
>
> What may lead to lost token, lost focus, unclear goals.
> Session not caring about the rules set in adr, decign docs, original decisions.
>
> Is that refinement process, documents creation, tickets control system?
> Look for gaps, retire outdated documents, ununsed processes, confusing and contradicting definitions.
>
> Make it clean, lean, understandable and easy to follow.
>
> This includes skills defined in the project and as a concequence the scripting system behind it - review the projects supporting tools.
> Tickets system, build tools, test tools, startup tools, messaging bus and status board.
>
> Retire everything that is outdated, Clean up.

Goal 4, tooling. Keep the session on the assigned ask through handover. Preserve user priorities and evidence.
ADR 0365 describes the workflow. ADR 0222 governs proof. ADR 0323 governs package resume.
ADRs 0306, 0340, 0345, 0353 and 0358 govern board delivery, acceptance and archive views.

## Answer 2026-12-15

> I decided to move to status board, so the old channel should be removed and switch to the board should be complete.

> Is the entry point for the new sessions clean, clear and obvious - where to start, where to get briefed?
> Shall we standardize the handover process for the topics?
> Currently handover files are all over the place.

ADR 0366 records the switch. Codex chose a structured board note per topic.

## Acceptance

- Startup finds the relevant ticket, goal order, current and superseding decisions without a handover chain.
- One priority source and one verification procedure across generated views, skills and handoff.
- Preserve directed messages, fold old broadcasts and agree on open versus set-aside counts.
- No automatic acceptance from unrelated tests, a retrospective ticket edit or a gate before the fix.

- All project messages and tool notices use the board. A capture waits on the package lock.
- A session can resume by topic or ticket. Ordinary messages and progress notes preserve the lead's current handover.

## Validation

test_session_brief.py, test_stage_evidence.py, test_tied_feed.py, test_verify_tickets.py,
test_task_index.py, test_handover_check.py, test_status_board.py, test_agent_skills.py, test_project_audit.py,
test_status_messages.py, test_status_page.py, test_accept.py, test_gate_results.py, test_land_package.py,
test_godot_slot.py and test_verify_capture_runs.py.

## Decisions and evidence

- The October review list and laptop queue are archived. The generated view now links current priorities.
- Retired the old verdict page and the completed stage migration. Picture verification and acceptance stay separate.
- Retired the file transport and coordinator summary. The status board owns communications and topic
  handovers. Job records, package status and verification queues still supply local diagnostics.
- FEAT.449's separate holder file is superseded. The user assigns the coordinator and the role registers on the board.
- FEAT.520–522 recorded earlier client work in 159a7eb9311a. Retain the landing, restore verification.
  FEAT.608 named an unshipped test file. FIX.1089 named two other tickets' tests and still requires its guard.

- Strict backlog checks found two branch-local IDs colliding with later allocations and three historical
  records mixing current dependencies with old branch names or mapper evidence. Keep disambiguated aliases
  and point back to the original archive. No historical status changed.

## Handoff / resume

Branch chore/orga-dec15. Gate and handover evidence belong to the tested commit.
No game changes, live play, release or trial bake. Coordinator integrates the tools and records together.
