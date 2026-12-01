---
id: "FEAT.421"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.421 — Live captures go to the project's Worker (upload from user://captures)
## Goal and scope

The user, 2026-11-29 (relayed by the coordinator): no build writes the checkout; captures and map-edit requests go to
the Cloudflare Worker (ADR 0183). Today live captures (`src/runtime/hud/live_capture.gd`) stay in this machine's
`user://captures` (live/ and status.json) and nothing sends them. This ticket is the later step: a player's client
sends its captures to the project's Worker, where the coordinator fetches them as it fetches finds.

- The endpoint goes in `services/requests-worker`; the user deploys it (wrangler), no session does.
- The client keeps one record of what it sent with the sent-ids kind `"capture"`: `user://share/sent.txt` through
  `FindsShare.was_sent()` / `FindsShare.mark_sent()`, the id being the sha1 of the file's bytes. (That API is on main
  since FEAT.417's sent-updates follow-up landed; build on it, never a second list.)
- Sending only inside the data program (as FindsShare sends finds); nothing is uploaded without it.
- Captures stay in `user://captures` as now; the upload never moves or deletes them (the 1 GB cap does).

Map-edit requests (`#createticket`, `src/runtime/features/edit/mapedit_request.gd`) already go only to the Worker
through FindsShare's outbox (FEAT.280) and write nothing into the checkout; their sent-ids kind is `"mapedit"`. Nothing
is left to do for them here beyond using the same sent list.

## Acceptance

- A capture file sent once is never sent again (its sha1 is in sent.txt under kind "capture"), across restarts.
- No capture is sent outside the data program; a failed upload is retried later, the file untouched.
- The Worker refuses an oversized or malformed upload; `tools/` gains the fetch the coordinator runs.

## Validation

A smoke with a stand-in sender (no network), as the finds smokes do; `tools/quick_gate.sh`. The Worker's own tests in
services/requests-worker.

## Decisions and evidence

ADR 0183 (no build writes the checkout; where each file lands). ADR 0175 (the client never writes tracked data).

## Handoff / resume

Updated: 2026-11-30
Commit: none
Implemented: nothing yet (filed with ADR 0183, FEAT.418's DataRoot retirement)
Validation: none
Next action: design the capture upload on FindsShare's sent list.
Blockers / unverified: the user deploys the Worker.
