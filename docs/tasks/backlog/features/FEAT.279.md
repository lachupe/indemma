---
id: "FEAT.279"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "services/finds"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: b971d7875 (2026-11-14) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.279 — Worker queue: a request is deleted from the Cloudflare Worker once it is filed or rejected; no per-machine pull position
## Goal and scope

The user, 2026-11-14: "We have to fix the 'pull' position. We have to remove the tickets from the cloudflare worker as soon as they get processed and placed in our ticket system."

Today the Worker (services/requests-worker, FEAT.125 stage 2) keeps every record for ever and serves them by sequence
(`GET /v1/export?after=SEQ`); each machine keeps its own cursor and verdicts in `keep/finds/remote/` (cursor.json, reviewed.json),
which is not synced. So a machine that has not pulled for a while pulls everything again, and `tools/finds.py review` lists
requests another machine already filed (2026-11-14 on the desktop: 119 waiting, 108 already tickets).
Make the Worker the queue: `tools/finds.py accept --write` (after the ticket file is written) and `reject` tell the Worker the
request is done, and the Worker deletes it (or marks it done so that export never serves it again). Pull then fetches only
what nobody has processed; the per-machine cursor and reviewed.json go (the raw records stay in keep/ as evidence).

## Acceptance

- A request filed as a MAPEDIT on any machine, or rejected, is never exported again by the Worker; `finds.py review` on any machine lists only unprocessed requests.
- A failed ticket write never deletes the request (delete only after the ticket file exists); a retry is a no-op.
- No cursor.json/reviewed.json logic is left in tools/finds.py (one queue, the Worker's).

## Validation

services/requests-worker tests (an admin "done" call removes a record from export; auth required); tests for tools/finds.py with a fake fetch (accept deletes after write; reject deletes); quick_gate.

## Decisions and evidence

FEAT.125 (the Worker and the client's share setting). The 11 requests filed 2026-11-14 as MAPEDIT.588-598 came from the desktop inbox and the Worker at once. Related: FEAT.280 (mrequest only uploads), FEAT.281 (the data collection banner).

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch feat/279-281-finds-queue (the arch worker; one branch for FEAT.279-281)
Implemented: Worker: POST /v1/admin/done {ids} deletes records (admin token; at most 100 ids; an id already gone is reported missing, so a retry is a no-op). tools/finds.py: no cursor.json/reviewed.json/mapedit-inbox; `pull` stores the finds in keep/ and deletes them, deletes requests whose request_id is already in a ticket of this checkout, counts the rest; `review` lists live from the Worker; `accept --write` files the tickets (mapedit_inbox.import_requests) and deletes on the Worker only those whose ticket now exists; `reject` logs the reason in keep/ and deletes. Each processed record is logged once with its verdict in <keep>/finds/remote/records/.
Validation: services/requests-worker node tests 13/13; tests/test_finds_pull.py 8/8 and tests/test_mapedit_inbox.py 9/9; finds_share_smoke 17 checks (no leaks), mapedit_request_smoke 18 checks; quick_gate (see the hand-over)
Next action: The user redeploys the Worker (`cd services/requests-worker && npx wrangler deploy`): until then accept/reject stop with HTTP 404 after writing (nothing deleted). Then one `tools/finds.py pull` from a main checkout deletes the requests already filed (MAPEDIT.332-447, 588-598, 599-711).
Blockers / unverified: the live Worker is not redeployed (the user's step); no picture taken (CAPTURES=ask)
