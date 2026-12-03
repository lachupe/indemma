---
id: "FIX.822"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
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

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: right after FIX.818: find the non-JSON source (wrangler tail), then the Worker's one answer shape and FindsShare's one reader
Blockers / unverified: none
