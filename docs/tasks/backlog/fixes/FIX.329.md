---
id: "FIX.329"
kind: "fix"
status: "done"
priority: "P2"
area: "session/link"
renamed_from: []
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.329 — MumeLink.room_token() and server_token() print a wire id as "705.0": every id from a package goes through id_number()
## Goal and scope

Found by the ThinkPad integrator on 2026-10-30/31 while landing ARCH.28 (ints arrive from the wire as floats).
`MumeLink.room_token()` and `server_token()` (`src/runtime/session/mume_link.gd`) wrote a payload's id with `str()` of the raw
value, so a wire id (a JSON number, a float in Godot) came out as "705.0". `room_key()` in the same file already typed it
through `id_number()`: two ways of reading one id side by side. Seen where the token leaves the process:
`live_capture.gd` wrote `"room": "705.0"` into a capture. room_token() is only compared with itself (trade windows,
inventory, step bookkeeping), so no room was confused.

## Acceptance

- Every id a package names is read by `server_id()`/`external_id()` through `id_number()`; no other read of
  `serverId`/`externalId` is left in `mume_link.gd` (the ARCH.12 `room_id` rule keeps them out of every other file).
- `room_token()` and `server_token()` give digits for a wire float ("705"), "" for no id; the order of room_token()'s
  two ids is unchanged.

## Validation

`overlay_keys_smoke` (wire-float cases beside the int ones); `tools/quick_gate.sh overlay_keys_smoke protocol_smoke`.

## Decisions and evidence

- No new contract rule: ARCH.12's `room_id` rule already confines the raw keys to `mume_link.gd`, and inside it only
  `server_id()`/`external_id()` read them now.

## Handoff / resume

Updated: 2026-10-31 CET (arch agent)
Commit: branch fix/room-token-wire-floats
Implemented: room_token() and server_token() go through server_id()/external_id(); overlay_keys_smoke checks wire floats.
Validation: see the branch's gate record.
Landed on main in af413f60f (2026-10-31).
Next action: none.
Blockers / unverified: no live MMapper run.
