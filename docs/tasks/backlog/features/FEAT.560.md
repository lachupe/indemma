---
id: "FEAT.560"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.506"
closed: "2026-12-21"
---

# FEAT.560 — Player feedback inside the client (design note, not built)
## Goal and scope

Design note only, not built (the user, 2026-12-08, asked for it to be filed).

Players can report from the client today only as map requests (#createticket). Add a way to send feedback from inside the client: a short text, a kind (bug, idea, map), the client version, the log tail already used for bug tickets, and an optional screenshot; the same path to the requests Worker, a new record kind `feedback`, reviewed by `tools/finds.py review` like map requests (no request becomes a ticket without the coordinator, 2026-11-07).

Needs the Worker side (the Cloudflare requests Worker, services/requests-worker): a `feedback` record kind with size limits and rate limits per install id, and the optional `credit_name` of FEAT.559. Identity is the install id (never shown) and the opt-in credit name.

## Acceptance

- To be written with the user once the Worker design is agreed.

## Validation

Not yet.

## Decisions and evidence

Depends on FEAT.559 (credit name) and FEAT.561 (the player sees the result).

## Handoff / resume

Updated: 2026-12-08
Next action: none; waits for the user.
Blockers / unverified: design only.

## Superseded 2026-12-21 by FEAT.506

One player report path (ADR 0250). Audit 2026-12-21, reviewed by Fable.
