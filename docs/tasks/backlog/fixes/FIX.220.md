---
id: "FIX.220"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.220"
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.220 — Keyring contents never load: the On your keyring header
## Goal and scope

The user, 2026-10-16: the Keyring tab stays "Contents not loaded", and the status line says "Refresh stopped:
a strange set of lock picks Reopen Inventory or Examine to retry." MUME answered `examine keyring`:

```
On your keyring with a set of lock picks (worn on wrist):
a strange set of lock picks
```

Cause (MMapper): both header patterns -- `g_container` in `src/parser/ItemLines.cpp` and `g_header` in
`src/parser/ContainerLines.cpp` -- took only `In your X (worn …):`. The keyring's `On your` header was not
a listing, so no `MMapper.Char.Container` came, the look's `MMapper.Char.Command` had no success and ended
`unknown`, and its last line -- the listing's content -- surfaced as the refresh's failure message
(`src/runtime/hud/inventory.gd`), which stopped the refresh cycle.

## Acceptance

- `On your keyring with … (worn on wrist):` opens a listing with keyword `keyring`, where `used`, and the look's
  target (`equipment.keyring`, `keyring`); its lines are the keyring's items; the look ends `observed`.
- The client fills the Keyring tab from that listing.

## Validation

MMapper `TestItemLines::ownContainerHeadersTest` with the user's exact text; mume3d `tests/inventory_smoke.gd`
(the listing with target `equipment.keyring` fills `used|keyring|1`). Live: `examine keyring` in a session.

## Decisions and evidence

- The prefix is `(?:In|On) your` in both patterns; for an own container's header the keyword is the last
  container noun before " with " (see FIX.221), so "keyring with a set of lock picks" is a keyring.
- MMapper branch `db/fix-container-headers` (see the handoff for the SHA).

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: mume3d claude/fix-inventory-dialog 40f6af079; the mapper's db/fix-container-headers 29f7c488 (from origin db/frontend-protocol-impl 9416e02b): Debug build OK; TestItemLines 22/22 incl. ownContainerHeadersTest; ctest 34/35, TestFont fails identically in the unchanged main checkout (ASan leak in Qt)
Implemented: MMapper reads "On your keyring with … (worn on wrist):" as the keyring's listing with the look's target
Validation: quick_gate.sh --base=origin/main inventory_smoke PASSED on 40f6af079 (4/4: scripts_compile, architecture, overlay_source, inventory_smoke 244 checks), log /tmp/mume3d-gate-491065; the mapper's db/fix-container-headers 29f7c488 (from origin db/frontend-protocol-impl 9416e02b): Debug build OK; TestItemLines 22/22 incl. ownContainerHeadersTest; ctest 34/35, TestFont fails identically in the unchanged main checkout (ASan leak in Qt)
Next action: the Coordinator lands both branches; the user tries `examine keyring` live
Blockers / unverified: live MUME reply (the parser test uses the user's text)
Proposed TODO / changelog text: Inventory: the Keyring tab fills; MMapper now reads MUME's "On your keyring with … (worn on wrist):" listing, which had surfaced as "Refresh stopped: a strange set of lock picks" (FIX.220).

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
