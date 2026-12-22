---
id: "FIX.136"
kind: "fix"
status: "superseded"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.136"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1313-1315"
closed: "2026-10-15"
---

# FIX.136 Riding a mule has no visible mounted indication

## Current triage

Newest 2026-10-11 live-play user request; no completion evidence inspected. Preserve separate issue and stated acceptance.

Evidence: ["TODO.md:1313 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1313–1315

- **FIX.136 Riding a mule has no visible mounted indication** *user report, live play, 2026-10-11*.
  When the player rides a mule, the HUD does not show that they are riding. Make the mounted state visible;
  see also 7.4 and G.12.

## Handoff / resume

Updated: 2026-10-15 (toggles, branch fix/toggles)
Superseded. The user decided (2026-10-15) about the night's own-mount stub: "may be completely removed".
Removed: `RoomChars.ridden_by_you()` / `RIDDEN_BY_YOU` and its use in `RoomChars.mount_link()`
(`src/runtime/session/room_chars.gd`), the `desc`-change re-pairing in `update_occupant()`
(`src/runtime/world/room_occupants_bodies.gd`) and `own_mount_checks()` in `tests/occupant_bodies_smoke.gd`; the three files
are back to their state before 70a76c0db (FIX.185/186/187/137 untouched). Why: the stub read the player's own mount
from MUME's room line ("..., ridden by you."), a client-side text parse the protocol rule puts in MMapper; the HUD's
R letter (`Char.Vitals {"ride":true}`, `src/runtime/hud/mode_letters.gd`) already shows the riding the report asked about.
If the seated figure is wanted later, it belongs in MMapper (own-mount link in Room.Chars, e.g. `riding:"you"` on the
mount), as a new record. The earlier night-occupants notes below are history.


Updated: 2026-10-15 (night-occupants, branch night/occupants)
Found: the user's session of that report is `storage/shared-checkout-2026-10-13/files/captures/live/all-2026-10-11-220502.log`.
On `ride` (22:07:17) MUME sent `Char.Vitals {"ride":true}` (the HUD's R letter does light from it, `src/runtime/hud/mode_letters.gd`)
and for the mule only `Room.Chars.Update {"desc":"A mountain mule is standing here, ridden by you.","id":2}`: no
`riding`/`driving` field. `RoomChars.mount_link()` (`src/runtime/session/room_chars.gd`) read only those fields, so
`own_mount()` stayed -1 and `RoomOccupants.seat_player()` never put the player's figure on the mule: nothing in the
world showed the riding. (`tests/rider_combat_smoke.gd` assumed `"riding":"you"`, which MUME does not send.)
Implemented: `RoomChars.ridden_by_you()`: a record whose room line ends "ridden by you" links to the player (labelled
stub: MMapper should carry this link; the spec says "the riding is in Room.Chars"). `update_occupant()` re-pairs on a
`desc` change too, so riding and `lead` take effect at once.
Validation: `tests/occupant_bodies_smoke.gd` `own_mount_checks()` replays the capture's Set, the "ridden by you"
Update and the "waiting to serve" Update: red on main (own_mount -1, player not seated), green now.
State: needs-verification. Look live: `ride` a mule or horse (the Crown of Arnor Inn's mountain mule, Fornost);
the player's figure should sit it, and `lead` puts it down beside it. HUD: the R letter goes green as before.
Proposal for MMapper (not done): add the player's own mount link to Room.Chars (e.g. `riding:"you"` on the mount).
Proposed changelog: FIX.136 riding your own mount seats your figure on it (MUME only says "ridden by you").
