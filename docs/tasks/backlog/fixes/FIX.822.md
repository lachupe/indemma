---
id: "FIX.822"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "proven live 2026-12-03 (Worker answers; ADR 0222)"
landed: "f689d038703d 2026-12-03"
---

# FIX.822 — finds_share parses every Worker answer as JSON: a picture upload's empty or non-JSON reply prints 'Parse JSON failed' errors in the console
## Goal and scope

The user's console, 2026-12-03 (main 932113188): many "ERROR: Parse JSON failed. Error at line 0: Unexpected character
at: parse_string ... [0] _on_completed (res://src/runtime/features/finds_share.gd:482)". FindsShare parses the body of
every HTTP answer with JSON.parse_string before it knows the kind; the picture upload (PUT /v1/pictures/<id>) answers
with a non-JSON or empty body, and an error page from a proxy would do the same. JSON.parse_string pushes an engine
error for each. Parse only for the kinds that read a body (register, records), quietly (a JSON instance's parse(),
whose failure is a value, not an engine error), and treat an unreadable body there as a server problem (FEAT.464's
reason words). FEAT.464 renamed _on_completed to took_answer; build on it.

## Acceptance

- No "Parse JSON failed" line from FindsShare for any answer; an unreadable register/records body is told as a server
  problem once (FEAT.464).

## Validation

finds_share_smoke: a picture answer with an empty body, and a records answer with an HTML body, print no engine error.

## Decisions and evidence

- Seen in the user's console before the crash of FIX.818 (not its cause).

- 2026-12-03, the user: "Please, fix it. Not just hide the message". So the cause is fixed, not the log line:
  1. Find what the non-JSON answers were. services/requests-worker/src/index.js answers every route with json() or
     fail() (application/json); only GET /v1/admin/pictures/<id> answers WebP, which the game never asks for. So the
     bodies the game failed on came from somewhere else: an uncaught exception in the Worker (Cloudflare answers its
     own HTML error page then: check `npx wrangler tail uploads` while a picture is sent, and the Worker's code for
     paths that can throw), a Cloudflare edge error page, or an empty body. Log status, content type and the first bytes
     once, find it, and fix that source.
  2. The Worker answers every endpoint, errors and uncaught exceptions included, with one JSON shape
     ({"ok": bool, "id"?: ..., "error"?: "..."} plus the route's fields), content type application/json: a top-level
     try/catch that turns any throw into fail(500, ...); a Worker test for each route's answer shape.
  3. FindsShare reads every answer through ONE function that checks the status and the content type before parsing
     (quietly, a JSON instance's parse()), and turns an unexpected answer into a named send state (FEAT.464's reasons:
     "the project's server answered something unreadable (HTTP n, type t)"), never an engine error.
  4. Tests: finds_share_smoke with each Worker answer (success, error JSON, empty body, an HTML page from a proxy); and
     a check (architecture_smoke or a forbid row) that nothing else in src/ calls JSON.parse_string on a network answer.

- 2026-12-03, the network audit (ADR 0223, AUDIT.md path C): finds_share.gd:505, the outbox re-sent forever in some
  answer; folds in here. FindsShare's one reader is the first decoder under ADR 0223.

- 2026-12-03, the source found (worker, fix/one-answer-822): the live D1 `mume3d-finds` misses migration 0003
  (`wrangler d1 migrations list mume3d-finds --remote`: 0003_taken_updates.sql to be applied). Every batch with an
  `update` record ran `SELECT ... FROM taken_updates`, threw, and Cloudflare answered its HTML 1101 page (HTTP 500):
  the console's "Unexpected character". The user's install had sent 94 records, all requests, never one update; its
  outbox held 22 records and 5 pictures stuck behind them. A throwaway install's request record and picture went
  through (JSON 200). Each new learned entry cut the back-off to 5 s, hence 13 lines in 8 minutes. Notes:
  `<storage>/fix822/NOTES.md`.

## Live evidence 2026-12-03 (ADR 0222: closes on evidence, no picture)

After the user deployed the uploads Worker from services/requests-worker (2026-12-03 morning, "1 done"); the D1
migration 0003 was applied earlier by the user:
- `GET https://uploads.indemma.workers.dev/v1/health` -> 200 `{"ok":true}`;
- `POST /v1/records` without an install token -> 401 `{"ok":false,"error":"missing install token"}` as JSON (before: Cloudflare's HTML 1101 page);
- an unknown path -> 404 `{"ok":false,"error":"not found"}` as JSON;
- `GET /v1/export` with the admin token -> 200 application/json (D1 reads fine).
Every answer is the one JSON shape finds_share.gd's one reader expects.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/one-answer-822
Implemented: Worker: one JSON shape {ok, ...fields, error?} for every answer, a top-level catch answering 500 JSON
  (cause logged for wrangler tail), one taken_updates query per batch (D1 counts queries per invocation). Client:
  FindsShare.read_answer() the one reader (result, empty body, content type, size cap, quiet JSON instance, object),
  typed reads of the records answer (AUDIT C1), a 200 naming no record sent backs off, new records no longer cut a
  back-off, body_size_limit; ReleaseManifest.parse quiet; architecture_smoke kind json_parse_string (src/: local files
  by path only).
Validation: node worker tests (tests/test_requests_worker.py), finds_share_smoke with each answer, quick_gate.
Next action: coordinator: `npx wrangler d1 migrations apply mume3d-finds --remote` (the real fix of the source), then
  deploy the Worker; reject the probe record 3a2364b34dadbf16b03912772154fd17 at the next intake.
Blockers / unverified: the deploy and the migration on the live Worker (not done by the worker session).
## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: right after FIX.818: find the non-JSON source (wrangler tail), then the Worker's one answer shape and FindsShare's one reader
Blockers / unverified: none
