---
id: "FIX.838"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cd78c7bed111 2026-12-03"
stage: "shots"
branch: "fix/net-fuzz-470"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.838 on a main checkout with a Godot slot"
prove_by: "net_fuzz_smoke,protocol_decoder_smoke"
---

# FIX.838 — Link edge: invalid UTF-8 on the WebSocket decoded without engine noise, dropped and counted (audit A3)
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md, finding A3.

Parent: FEAT.471 (the net_edge forbid: no network parsing outside the decoders).

`WebSocketTransport.take_frames()` read every text frame with `PackedByteArray.get_string_from_utf8()`: invalid UTF-8
made Godot print an engine error per frame and passed a lossy string on. The frame's bytes are checked once, in the
link's decoder (`ProtocolDecoder.frame_text()`), without the engine's decoder; a frame that is not UTF-8 (or holds a
NUL) is dropped and counted (`bad-utf8`) like the decoder's other drops.

Fact and owner: link-package-valid, ProtocolDecoder (src/runtime/session/protocol_decoder.gd).

## Acceptance

- A frame of invalid UTF-8 reaches no reader, prints no engine error, is counted once under bad-utf8.
- Valid UTF-8 (accents, any plane) goes through unchanged.

## Validation

tests/protocol_decoder_smoke.gd; tests/net_fuzz_smoke.gd (FEAT.470).

## Decisions and evidence

- Filed 2026-12-03 from the network audit; parent FEAT.471 by the coordinator's word.
- Measured 2026-12-03 (Godot 4.7.2): over the WebSocket the engine (wslay) refuses a text frame of invalid UTF-8 itself
  and closes the link with code 1007 before any script reads it, so A3's "notice per frame" cannot happen there; a
  buggy MMapper costs the link instead (left as it is: MMapper's frames come from Qt's encoder). What did happen: a NUL
  byte (valid UTF-8) cut the frame short silently in get_string_from_utf8; frame_text() drops and counts it.
  get_string_from_utf8's "Unicode parsing error" goes to the output, not through OS loggers.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: in progress on fix/net-fuzz-470
Validation: none
Next action: gate fix/net-fuzz-470
Blockers / unverified: none
