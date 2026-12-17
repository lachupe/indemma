---
id: "FEAT.464"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.464 — #createticket and finds: say in the log why sending failed and what waits in the outbox
## Goal and scope

The user, 2026-12-02, asked "Should #createticket say why sending failed and show what's waiting in the outbox":
> Say where? In the log? Would be nice.

Today (src/runtime/features/finds_share.gd, back_off()) a failed send says once: "mapedit request(s) not sent yet (no
answer from the Indemma project); they wait and are sent later, also after a restart." without the reason. Wanted, in
the log: the reason (offline / no answer, the address not found, the server refused or is busy with its HTTP code),
how many requests and finds wait in the outbox, and a line when they finally go ("3 map requests sent").

Fact and owner: FindsShare owns the outbox and the send state; the log only shows its lines.

## Acceptance

- Each failure kind gives its own log line once per run of failures, with the count waiting.
- A successful send after failures says how many went.

## Validation

Client smokes for the changed HUD/menu parts in quick_gate; the user's look on a live session (online play).

## Decisions and evidence

- In the log, as the user said; no new window.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: none
Validation: none
Next action: a small client slice (finds_share.gd and its smoke)
Blockers / unverified: none
