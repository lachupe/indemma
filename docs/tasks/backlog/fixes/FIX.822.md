---
id: "FIX.822"
kind: "fix"
status: "open"
priority: "P2"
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

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a small slice after FEAT.464 lands
Blockers / unverified: none
