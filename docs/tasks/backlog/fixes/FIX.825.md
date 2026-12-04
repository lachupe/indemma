---
id: "FIX.825"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "acdd4bccd32d 2026-12-03"
stage: "shots"
branch: "fix/net-decoder-824-825"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.825 on a main checkout with a Godot slot"
prove_by: "link_frame_size_smoke,link_transports_smoke,offline_link_smoke,protocol_decoder_smoke,protocol_smoke,session_smoke"
---

# FIX.825 — ADR 0223 slice 4: one validating decoder at MumeLink.receive_package; unknown packages counted and dropped, no permanent entries
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

One validating decoder at MumeLink.receive_package (audit path A): every package's name checked against Protocol's
known names and its body against its shape before any reader sees it; unknown names and bad bodies counted and dropped
with one log line per kind; no reader keeps a permanent entry for an unknown name (package_router.gd:108,
gmcp_values.gd:28 keep them today).

## Acceptance

- An unknown package or a malformed body reaches no reader and leaves nothing behind.

## Validation

protocol_smoke plus a decoder smoke with unknown and malformed packages.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET (branch fix/net-decoder-824-825)
Commit: none
Implemented: ProtocolDecoder (src/runtime/session/protocol_decoder.gd) at MumeLink.receive_package: name known (Protocol constants + data/protocol/protocol_vocab.json), body <= 8 MiB, valid JSON, depth <= 32, shape per SHAPES (top type, read fields, list entries; a null in a read field taken out); else counted by kind (drops, unknown_names capped 64) with one warning per kind then one per 30 s. PackageRouter caches routes and GmcpValues keeps values for known names only.
Validation: tests/protocol_decoder_smoke.gd (32 checks: unknown names, wrong types, bad JSON, huge and deep bodies, floods through both transports, no engine error); protocol_smoke, link_transports_smoke, link_frame_size_smoke, session_smoke, offline_link_smoke green
Next action: after FIX.824
Blockers / unverified: none
