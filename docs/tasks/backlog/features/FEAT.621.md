---
id: "FEAT.621"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "All named workflow checks pass"}
topic_plan: "self"
fast_check: "Run test_verification_routes.py and test_status_capacity.py on synthetic cases"
deep_check: "Exercise intake, landing, proof, status and legacy suites on scratch repositories"
implementers: ["01a278c6-5c3a-7ee2-9d43-c60a0f84d0cf"]
landed: "15060821028a 2026-12-15"
proven: "9723e267bfc0 2026-12-15 test_agent_skills.py,test_landing.py,test_mapedit_inbox.py,test_session_brief.py,test_status_capacity.py,test_status_page.py,test_task_index.py,test_tied_feed.py,test_verification_routes.py,test_verify_tickets.py"
proof_landing: "15060821028a 2026-12-15"
review: {"reviewer": "01a27a86-92d8-76f2-ab8f-d93b40c48373", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "8e39277ba3620d0ef73d6f4ae726bf53e139621b188cf3f1124ebcdad8e43c10", "topic": {}, "checks": {"ticket-1": ["pass", "task_index.new and mapedit_inbox.markdown initialize verification. The refinement skill blocks unanswered design choices. Missing checks, outcome, room or topic failed readiness in test_verification_routes and scratch probes."], "ticket-2": ["pass", "test_verification_routes required scenario and measurement before queuing visual, refused early ask-user and retained the legacy shots route. test_ask_user and test_tied_feed passed. ADR 0370 limits confidence closure to older fixes."], "ticket-3": ["pass", "test_verification_routes kept the saved pose in room 123 only and both overviews. In a two-room scratch plan, 444 far without a pose added a 300 orbit beside the 120 overview. A restrictive view limit was refused. No render."], "ticket-4": ["pass", "ticket_review rejected an omitted topic check, changed plan and new dated Answer. Two same-day landings kept separate sets of ten files. Replacing a retained file blocked prepare and apply. Removing it also blocked apply. Restoring it allowed user review."], "ticket-5": ["pass", "status.py capacity reported Codex weekly 54% used, reset 21 Dec 23:21 UTC, age 0m. Its 5h and both Claude windows were unknown. test_status_capacity checked stale, expired, malformed and private fields."], "ticket-6": ["pass", "verification_routes.requirements produced five topic checks from docs/plan/bake-track.md covering Python without Godot, store-only transfer, restart, incremental reuse and binary-only export. ADR 0346 folder checks alone cannot close this topic."], "fast_check": ["pass", "All 18 tests in test_verification_routes and test_status_capacity passed on 9723e267bf. The four added regressions failed against the original tools at 14383c776f."], "deep_check": ["pass", "The ten proof modules covered intake, landing, board, trial and legacy routing. An 82-test run including test_accept, test_ask_user, test_stage_evidence, test_finds_pull and test_task_migration passed."], "test": ["pass", "Gate f69313075b07 covered 14383c776f. Gate eae07a612728 covered 1506082102 but omitted test_status_capacity.py. verify_tickets.py prove FEAT.621 reran all ten named modules successfully on 9723e267bfc0."], "regression": ["pass", "Inspected both diffs and rejection callers. On 14383c776f an explicit rework author disappeared before gate. After 1506082102 the original author, reworker and gate owner were all barred from reviewing. Failed feedback cleared proof without adding its reviewer."]}}
closed: "2026-12-15"
---

# FEAT.621 — Route new bugs and map edits to the checks that can verify them
## Goal and scope

User, 2026-12-15, session workflow. “Every new ticket, batch related reviews”. New development must protect
existing behaviour. Clarify uncertain requirements through focused questions, retain critical constraints at
topic and ticket level and make the reviewer check all criteria before completion. Track five-hour and weekly
limits without assuming a second model is available. Preserve existing ticket treatment. See ADR 0370 and ADR 0371.

This change covers tools, process, intake and the board. No backlog conversion, live play, bake or release.
Finish the existing topics and requested textures and clear defects by common cause after bake reshaping.

## Acceptance

- New manual and imported tickets require a method, measurable outcomes, topic link or standalone declaration and risk-based tests before work.
- Route evidence to the appropriate owner. A combined check must satisfy all its parts. Keep the existing backlog and user acceptance rules intact.
- Use the saved pose only for the corresponding room, retain a whole-room view and schedule a broader retake when inconclusive.
- Reviewers must be fresh. A batch supplies separate evidence for every criterion, affected behaviour and test. Invalidate outdated evidence and reject self-approval.
- Show provider window utilization, reset and freshness when reported. Never fabricate a missing budget or store prompts with the reading.
- Record bake topic acceptance independently of the transitional folder checks. Guard both existing ticket behaviour and the new review path.

## Validation

test_verification_routes.py, test_status_capacity.py, test_mapedit_inbox.py, test_task_index.py, test_verify_tickets.py,
test_landing.py, test_agent_skills.py, test_session_brief.py, test_tied_feed.py and test_status_page.py.

## Decisions and evidence

The user explicitly accepted related batch reviews with separate verdicts. The same available model may run in a
fresh reviewer session. A pre-handover reviewer identified stale scope, retake, attribution and migration cases.
Tests exercise these with synthetic repositories and records. A visual plan cannot prove matching in-game framing.
The service must load the landed tools for the board and the new ticket rules to take effect.

## Independent review 2026-12-15 · 14383c776f6e 2026-12-15 · gpt-6.3-astra · 01a27a58-48b1-7e30-a4f7-4aa5fa7e1f3d

- ticket-1 pass · task_index.py new and mapedit_inbox.markdown initialize verification. The refinement skill requires a focused question for unresolved choices. test_verification_routes rejected missing method, room and acceptance at fixing or gate. test_task_index rejected removal of the new field.
- ticket-2 pass · test_verification_routes held scenario and measurement before queuing visual, denied early ask-user and routed a legacy ticket to shots. test_ask_user and test_tied_feed passed. ADR 0370 preserves the limited legacy exception.
- ticket-3 fail · test_verification_routes confirmed saved pose only for 123 and both overviews. With no pose, apply a retake with look_at '123 far'. verify_tickets.ticket_brief ignores far and plan_capture repeats the same north, south, overview and close views. Add a distinct wider view and a regression test.
- ticket-4 fail · A second same-day landing for the same room reused the first image bytes in finds.keep_after_pictures. ticket_review.prepare accepted the second SHA with stale pictures. Adding a new dated Answer also left a prepared tool review unchanged in verification_routes.fingerprint. Bind evidence to each capture and include later user answers in scope.
- ticket-5 pass · status.py capacity reported Codex weekly 47% used with reset and freshness, unknown 5h and unknown Claude windows. test_status_capacity rejected malformed budgets and confirmed stale, expired and private-field handling.
- ticket-6 pass · Parsed five separate Topic acceptance items in docs/plan/bake-track.md. They require Python, store-only transfer, restart, incremental reuse and binary-only export independently of ADR 0346. test_verification_routes rejected an omitted topic item and a changed plan.
- fast_check pass · test_verification_routes and test_status_capacity passed on synthetic tickets and quota events at 583b457da1.
- deep_check pass · 224 passing tests across all ten named modules plus test_task_migration and test_ask_user. Scratch tests covered intake, proof, landing, board and legacy tickets.
- test pass · land_stages.gate_proof confirmed f69313075b07 passed all ten validation modules and covered 14383c776f6e. Their independent rerun passed.
- regression fail · task_index.set_stage records the author at initial fixing but skips explicit fixing after a prior landing. A new rework author handing off before gate can be absent from implementers and eligible to review. Distinguish an explicit work claim from an automatic rejection and test this handoff.

## Rework after independent review 2026-12-15

The second pass retains each distinct picture by content. The review requires the current list of files
and checks their bytes at preparation and application. A later dated answer invalidates a prepared form.
Explicit fixing and gate actions identify all implementers across landings. Feedback transitions record no
authorship and rework clears earlier evidence. A far retake adds the wider view without a saved pose and
reports a view limit that would omit it.

The four reviewer reproductions now pass on scratch data, with the temporary picture root also supplied
during review. 125 focused checks passed. The earlier failed review stays in this ticket. Recheck all
criteria against the new landing, including test_verification_routes.py. No actual room was rendered.

## Independent review 2026-12-15 · 15060821028a 2026-12-15 · gpt-6.3-astra · 01a27a86-92d8-76f2-ab8f-d93b40c48373

- ticket-1 pass · task_index.new and mapedit_inbox.markdown initialize verification. The refinement skill blocks unanswered design choices. Missing checks, outcome, room or topic failed readiness in test_verification_routes and scratch probes.
- ticket-2 pass · test_verification_routes required scenario and measurement before queuing visual, refused early ask-user and retained the legacy shots route. test_ask_user and test_tied_feed passed. ADR 0370 limits confidence closure to older fixes.
- ticket-3 pass · test_verification_routes kept the saved pose in room 123 only and both overviews. In a two-room scratch plan, 444 far without a pose added a 300 orbit beside the 120 overview. A restrictive view limit was refused. No render.
- ticket-4 pass · ticket_review rejected an omitted topic check, changed plan and new dated Answer. Two same-day landings kept separate sets of ten files. Replacing a retained file blocked prepare and apply. Removing it also blocked apply. Restoring it allowed user review.
- ticket-5 pass · status.py capacity reported Codex weekly 54% used, reset 21 Dec 23:21 UTC, age 0m. Its 5h and both Claude windows were unknown. test_status_capacity checked stale, expired, malformed and private fields.
- ticket-6 pass · verification_routes.requirements produced five topic checks from docs/plan/bake-track.md covering Python without Godot, store-only transfer, restart, incremental reuse and binary-only export. ADR 0346 folder checks alone cannot close this topic.
- fast_check pass · All 18 tests in test_verification_routes and test_status_capacity passed on 9723e267bf. The four added regressions failed against the original tools at 14383c776f.
- deep_check pass · The ten proof modules covered intake, landing, board, trial and legacy routing. An 82-test run including test_accept, test_ask_user, test_stage_evidence, test_finds_pull and test_task_migration passed.
- test pass · Gate f69313075b07 covered 14383c776f. Gate eae07a612728 covered 1506082102 but omitted test_status_capacity.py. verify_tickets.py prove FEAT.621 reran all ten named modules successfully on 9723e267bfc0.
- regression pass · Inspected both diffs and rejection callers. On 14383c776f an explicit rework author disappeared before gate. After 1506082102 the original author, reworker and gate owner were all barred from reviewing. Failed feedback cleared proof without adding its reviewer.
