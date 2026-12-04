---
id: "FIX.839"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cd78c7bed111 2026-12-03"
stage: "shots"
branch: "fix/net-fuzz-470"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.839 on a main checkout with a Godot slot"
prove_by: "architecture_smoke,net_fuzz_smoke,protocol_decoder_smoke"
---

# FIX.839 — Link edge: every field a package reader reads typed in the decoder's shape table, raw casts ratcheted (audit A8)
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md, finding A8.

Parent: FEAT.471 (the net_edge forbid: no network parsing outside the decoders).

Readers behind the router called raw int()/float()/bool() on package fields the decoder's shape table did not name:
a present field of the wrong type (null, an object or list where a number is due, a String for bool) stopped the
handler mid-way. Fixed at the source: the decoder's shape table (`ProtocolDecoder.SHAPES`) names every field the
readers read, nested objects and list entries included, so a wrong type is dropped (or a null defaulted) at the edge.
A ratchet in tests/architecture_smoke.gd counts the raw casts in the package readers and never rises.

Fact and owner: link-package-valid, ProtocolDecoder (src/runtime/session/protocol_decoder.gd).

## Acceptance

- Every field a package reader casts is typed in SHAPES.
- The raw-cast ratchet holds at its count and never rises.

## Validation

tests/architecture_smoke.gd; tests/protocol_decoder_smoke.gd; tests/net_fuzz_smoke.gd (FEAT.470).

## Decisions and evidence

- Filed 2026-12-03 from the network audit; parent FEAT.471 by the coordinator's word.
- Measured (Godot 4.7.2): int()/float() take a number, a bool or a text (a text that is no number gives 0); bool()
  takes a number or a bool; null, a list or an object is "Nonexistent constructor", the handler stops. So the table's
  WHOLE (number, text, bool) and FLAG (bool, number) say what a cast can take.
- The table grew a nested form (objects, list entries, the most entries) and SHORT texts (LinkLimits.SHORT_TEXT):
  the fuzz (FEAT.470) found a name of 20,000 characters with a list of labels freezing RoomChars' targets for 35 s,
  and a Room.Chars.Set of 300 people costing 0.4 s; Room.Chars and Group lists are capped at LinkLimits.PEOPLE_MOST.
- The ratchet is architecture_smoke's kind "net_casts" (casts on payload/fields/given/incoming/reply in
  src/runtime/session, hud, features, app), frozen at 33 on 2026-12-03.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: in progress on fix/net-fuzz-470
Validation: none
Next action: gate fix/net-fuzz-470
Blockers / unverified: none
