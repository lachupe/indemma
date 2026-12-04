---
id: "FEAT.470"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "cd78c7bed111 2026-12-03"
stage: "shots"
branch: "fix/net-fuzz-470"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FEAT.470 on a main checkout with a Godot slot"
prove_by: "net_fuzz_smoke"
---

# FEAT.470 — ADR 0223 slice 5: a GDScript fuzz of the package decoder and the readers behind it
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

A GDScript fuzz of the package decoder (FIX.825) and the readers behind it: random names, shapes, types, sizes and
orders of packages, for a fixed number of rounds in the gate; no error, no crash, bounded memory.

## Acceptance

- The fuzz runs in the gate and finds nothing.

## Validation

the fuzz smoke itself.

## Decisions and evidence

- Built 2026-12-03 (tests/net_fuzz_smoke.gd, seeds tests/fixtures/net_fuzz_seeds.json: 76 packages, 299 bodies from
  the golden frames and the readers' smokes): seed 470, 12,000 rounds in the gate, a few seconds; by hand
  `-- --seed=N --rounds=N`. The readers are the session's (SessionReaders and the controller's XmlStream, SocialFeed,
  SessionGate, TradeState, ZoneScout, DoorState); the HUD's own readers (account screen, examine popup, group calls,
  inventory window) are not attached (they need the HUD's contexts): their casts are covered by the shape table.
- What it found (each fixed at its source in fix/net-fuzz-470): script errors from int()/bool() on null, objects, lists
  and texts in GroupState, RoomChars, CharItems, RoomContents, KnownSkills, TradeState (FIX.839's shape table); loops
  over a null or a bool in KnownSkills (teacher rows) and DoorState (doors) (typed lists); GroupState read a name a
  snapshot had left out (describe_change); a 20,000-character name with a list of labels froze RoomChars' targets for
  35 s and a 300-person Room.Chars.Set cost 0.4 s (SHORT names, LinkLimits.PEOPLE_MOST). Seeds 1-6 x 40,000 rounds then
  clean. Over the WebSocket the engine closes the link (1007) on invalid UTF-8 (FIX.838).
- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.825
Blockers / unverified: none
