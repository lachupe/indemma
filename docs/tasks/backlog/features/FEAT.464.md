---
id: "FEAT.464"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "46c7bd4fef83 2026-12-19"
implementers: ["FEAT.464 session (0941a22f-95d2-4c1e-b5c7-03ca41986d6c)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "46c7bd4fef", "verdict": "land", "check": ["finds_share_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "46c7bd4fef83 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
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

Updated: 2026-12-19 CET
Commit: 25682013ed, a231f9fed0 (reasons and outbox counts, landed 2026-12-02); 46c7bd4fef on claude/feat-464-send-log-035e06 (how many went)
Implemented: each failure kind (address not found, no connection, timeout, TLS, busy 429, server error, unreadable
answer) says its reason once per run with the map requests and finds waiting; the first send that works after failures
says "the Indemma project answers again: N map request(s) / N find(s) / 1 picture sent; still to send: ...".
Validation: finds_share_smoke covers each line (test machine); quick_gate plain on the test machine.
Next action: land the branch; the user's look on a live session.
Blockers / unverified: not seen in a live online session.

## Independent review 2026-12-22 · 46c7bd4fef · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 46c7bd4fef
- verdict: land
- check: finds_share_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
