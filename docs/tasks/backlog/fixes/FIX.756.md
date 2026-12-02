---
id: "FIX.756"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/stabilize-1201"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 session_lifecycle_smoke,session_readers_smoke"
---

# FIX.756 — Session smokes red on main: SessionGate (FIX.714) not in the readers' OUTSIDE list nor the listeners' recorded order
## Goal and scope

session_readers_smoke ("every router reader of src/runtime/session is a SessionReaders field (add these): session_gate.gd")
and session_lifecycle_smoke ("listeners in the recorded order (... session_gate.gd ...)") red on main 8aab442da, seen by the
coordinator 2026-12-01. First bad commit 99de4ca04 (FIX.714: SessionGate.listen() registers on the package router).
Owned: tests/session_readers_smoke.gd, tests/session_lifecycle_smoke.gd.

## Acceptance

- Both smokes green; the order of the listeners that were there before is unchanged.

## Validation

`./run.sh --quiet --headless --script tests/session_lifecycle_smoke.gd` and `session_readers_smoke.gd`: both pass on
fix/stabilize-1201; quick gate there.

## Decisions and evidence

- SessionGate is the session context's gate (`Contexts.session.gate`, ARCH.20), not a reader of the registry: it holds
  only its quiet clock and resets that itself on the link's and the session's state, so it joins OUTSIDE with that
  reason rather than becoming a SessionReaders field (no forget() to own).
- The new listener comes after important_log.gd on both the link's and the session's state, every listener before
  and after it in the recorded order: it is inserted there, nothing moved.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: fix/stabilize-1201
Implemented: OUTSIDE entry; session_gate.gd in LINK_ORDER and SESSION_ORDER.
Validation: both smokes pass (above).
Next action: land.
Blockers / unverified: none
