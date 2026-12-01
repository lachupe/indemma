---
id: "FEAT.280"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "client/share"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.280 — mrequest only uploads to the Worker; no local mapedit inbox on any machine
## Goal and scope

The user, 2026-11-14: "We have to make mrequest only push to cloudflare and not work locally at all."

Today `mrequest` (src/runtime/editor/geometry_editor.gd, GeometryOps) writes a local file into data/mapedit_requests/inbox AND,
with sharing on, an outbox record that FindsShare uploads; the tickets come from both (tools/mapedit_inbox.py on the local inbox,
tools/finds.py on the Worker), and requests made on the ThinkPad stayed there unpushed (2026-11-14). One path only: the request
goes to the outbox and the Worker; the local inbox is no longer written and its importer path is removed. Offline play keeps it in
the outbox until the upload succeeds (that is a queue, not a second inbox). The developer's own installs are registered like any
player's.

## Acceptance

- `mrequest` writes no file under data/mapedit_requests/inbox; it queues one Worker record (and says so in the console: queued / sent / failed with the reason).
- tools/mapedit_inbox.py no longer reads a local inbox; tickets come only through tools/finds.py (FEAT.279).
- A request made while offline or before registration is sent once the client can; nothing is lost on restart.

## Validation

A client test that runs `mrequest` and checks no inbox file and one outbox record; tests for the importer path removed; quick_gate.

## Decisions and evidence

Depends on FEAT.281 for players not yet in the program (an mrequest from them asks to join first). Related FEAT.125, FEAT.279.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch feat/279-281-finds-queue (the arch worker; one branch for FEAT.279-281)
Implemented: MapeditRequest is capture-only: submit() hands the request to `send` (FindsShare.queue_request) and says what it answered; the IO-queue writer, the local inbox and its fallback are gone. FindsShare tells queued / sent / refused (with the Worker's reason) / not sent yet (once until a send succeeds). tools/mapedit_inbox.py is a library (validate, repo_path, markdown, import_requests); its local-inbox reader and CLI are gone; tests/test_finds_pull.py forbids the old inbox path in src/, tools/, bake/. Docs: mapedit-requests.md, manual/map-edits.md (finds.py), agent-workflow, mapedit-process, editor-and-map-edits, project-index, backlog README, Worker README.
Validation: services/requests-worker node tests 13/13; tests/test_finds_pull.py 8/8 and tests/test_mapedit_inbox.py 9/9; finds_share_smoke 17 checks (no leaks), mapedit_request_smoke 18 checks; quick_gate (see the hand-over)
Next action: A look in the game when the user wants one (CAPTURES=ask); old local inboxes on machines can be deleted by hand (nothing reads them).
Blockers / unverified: the live Worker is not redeployed (the user's step); no picture taken (CAPTURES=ask)
