---
id: "FEAT.147"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "architecture/session"
legacy_id: "FEAT.147"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 4639b47ef (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.147 — ARCH.1: one command sink and one client-verb registry

## Goal and scope

Type: task. Depends on: none. From FEAT.132 (review 2026-10-28, architecture), its first draft.

Spec for a Sonnet worker: `indemma-knowledge/proposals/review-2026-10-28/specs/ARCH.1.md` (target shape §1, eight steps §2, tests §3, must-not-touch §5, about
14 worker-hours §7). One `CommandSink` (`src/runtime/session/command_sink.gd`) is the only way a line or package goes to
MMapper (guard, echo, taps, the auto rule, packages), and one `ClientVerbs` registry (`src/runtime/session/client_verbs.gd`)
holds the client's own bare words, asked once by `SessionController.run_line()`. It removes the bug class "one missing
`return` sends a client verb to MUME" (FIX.213).

The spec corrects the review (§0): the live socials bug is already fixed (6853aedcd); "the hold is already split" is
overstated. ARCH.8 leftovers are listed in §6.

## Acceptance

- Nothing but `CommandSink` calls `MumeLink.send_command()` or `send_package()`; the lint kinds `command_sink`,
  `link_driving`, `auto_note` in `architecture_smoke` reach 0.
- `tests/command_sink_smoke.gd` and `tests/client_verbs_smoke.gd` (rules, no map); every registered verb's example
  sends nothing to MUME.
- The existing smokes of §3 stay green; `submit_line` keeps its name and signature (`room_moves_smoke`).

## Validation

The two new smokes and `architecture_smoke`; `tools/quick_gate.sh` per step (fast tier); the verifier's map tier after
landing.

## Decisions and evidence

Spec: `indemma-knowledge/proposals/review-2026-10-28/specs/ARCH.1.md`; review draft `indemma-knowledge/proposals/review-2026-10-28/architecture/tickets.md` (ARCH.1).

2026-11-12, UI package 8 (ThinkPad worker): the spec no longer matched the code because all eight steps were already
on main (steps 1-4 72ce0ae05..b723d992b, steps 5-8 up to 4920a0d4c on 2026-10-29; moved to `src/runtime/session/` by ARCH.22b,
35e7637b1), only the ticket was never closed. Since then a seventh verb, `offline-door`
(`src/runtime/app/offline_doors.gd`), joined through the registry, and `client_verbs_smoke` already expects seven.
Decided by Fable, 2026-11-12, user asleep: this package verifies and closes (option A). No code change beyond comments:
the `command_sink.gd` header no longer says the auto rule and packages are "later steps", and
`docs/current/architecture.md`'s ClientVerbs row names the offline door. No extension of the bug-class removal to other
paths (the three lint kinds are at 0 and no bypass was found by grep). Status needs-verification, not done, until the
live check below is made; a failing smoke is reported, not fixed in this package.

Spec corrections: (a) the auto_note regex of the spec (`\.note_auto\(`) would count the legitimate `sink.note_auto(` calls of TradeState and Inventory, so it is `auto_commands.note(` | `commands.note_auto(` | `func note_auto(`; (b) the step 6 hold test needs the world scene, so it lives in the new tests/client_verbs_smoke.gd (fast), not command_sink_smoke (which has no explorer); it holds with geometry.hold() rather than a GeometryEditor stub; (c) ClientVerbs.add() does not assert that its example is taken (the offline step is taken only in free travel); the test sets game_away; (d) tests/collector_smoke and mob_gatherer_smoke inject `_send_auto` beside `_send_to_mume` (private_reach allowance +1 each; map_explorer and inventory_actions_smoke lowered by 1); (e) inventory notes through `ctx.sink().note_auto`; (f) link_driving is not 0: notable_mobs keeps its one (allowlisted, step 4) (true at hand-off 2026-10-29; 0 today, allowlist empty).

## Handoff / resume

Updated: 2026-11-12 CET
Commit: branch feat/ui-package-8 (stacked on feat/ui-package-6 while that is unlanded); comments, docs and this record only.
Implemented: steps 1-8 of the spec (on main since 2026-10-29); this package fixed one stale comment and one docs row, and verified. ARCH.8 owns the refusal-path leftovers (spec section 6).
Validation: see the gate line of the hand-over (quick gate with the smokes that send or intercept lines, and the
map-tier ones among them, on arch).
Next action: morning live check by the user (no live character tests while away): type `#keys`, an alias of his, a
package (a button or a `#` command that sends one, e.g. the trade or remember-me path), `socials quiet` (nothing goes
to MUME, a notice shows), `socials` alone (MUME's list comes back), `mgoto 1` (the view moves, nothing sent), and plain
MUME commands (`look`, a step, `exa <someone>`): each echoes once and reaches MUME once. Then set done.
Blockers / unverified: the live check; `room_moves_smoke` and `editor_smoke` are parked in tests/tiers.txt.
Proposed TODO / changelog text: none (internal; nothing changes for the player).
