---
id: "FIX.980"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/980-discovery-setup-1217"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-17T19:18:15Z"}
---

# FIX.980 — Capture set-up for found and unfound secret exits: a profile line the capture console accepts
## Goal and scope

`#discovery on` in the capture console does nothing without a profile (the trap of FIX.569 is still there) and
tools/verify_capture.sh refuses an `@profile` line. The pictures of the secret doors on 2026-12-07 used a copy of the
script with `profile` allowed and two hand-written profile folders. A found/unfound set-up line is wanted: a record's
`Capture set-up:` line names it and the capture builds the profile.

Owned: tools/verify_capture.sh, tools/lib/capture_console.gd (#profile, #discovery), tools/verify_tickets.py (SETUP_LINE).
Fact and owner: none new.

## Acceptance

- A `Capture set-up: #discovery found` line (or the name chosen) draws the room's secret exits as found, and `unfound` as not found, with no hand-made profile folder.
- The planner accepts the line and resets it after the ticket's views.

## Validation

tests/test_verify_tickets.py; one real capture of FIX.979's rooms in both states.

## Handoff / resume

Updated: 2026-12-17
Next action: land fix/980-discovery-setup-1217; then one real capture of FIX.979's rooms with `Capture set-up: #discovery found` and `#discovery unfound` (after the bake that carries FIX.1199).
Blockers / unverified: the real capture of both states; the drawn secret doors themselves wait on FIX.979 and FIX.1199's bake.

2026-12-17: `#discovery found|unfound` in tools/lib/capture_console.gd plays a profile of the capture's own (created
with ProfileStore.create_as, which a script run never writes to the player's profiles), with every room entered live
and, for `found`, every hidden exit recorded found; `unfound` leaves them all unfound. verify_capture.sh already took
`@discovery`, and the planner already kept `#…` set-up lines and reset `discovery` with `#discovery off`
(verify_tickets.RESETS). Checked by tests/test_verify_tickets.py
(test_a_discovery_set_up_draws_the_tickets_views_and_is_turned_off_after) and tests/capture_console_smoke.gd (after
`#cam third`: `unfound` turns Discovery mode on with every room entered and no exit found, `found` finds exactly the
map's secret exits, `off` turns the mode off, another word is refused; the view and every character setting are the same
before and after, and no "Playing as" notice is written to the console).

2026-12-17, after review: the capture profile takes the character settings in play (Settings.CHARACTER: view mode,
camera, minimap, room info, spiders), so `#discovery` changes only the knowledge and the mode and a `#cam third`
written before it by VERIFY_FLAGS=--third-person survives it and `#discovery off`. apply_profile's "Playing as" line
only sets the status text, which no shot draws.
