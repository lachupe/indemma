---
id: "FIX.471"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.471 — Top line says MMapper disconnected while the start card says MMapper: ready
## Goal and scope

After a rent the client's link to MMapper is closed and the start window comes back: its line said "MMapper: ready." (the port probe found MMapper listening) while the top line said "● MMapper disconnected" in danger red (no link open). Two readers of the link. Evidence: `storage-notes/live-checks-2026-11-12/45-after-rent.png` (arch).
Files: link_status.gd, start_screen.gd, start_controller.gd; tests hud_round3_smoke.gd, start_screen_smoke.gd.

## Acceptance

- LinkStatus is the one reading: with no link open it says what the port look found ("Looking for MMapper…" dim, "MMapper ready" dim, "MMapper not running" warning); "MMapper disconnected" (danger) only when no look has been made since a link went.
- The start window's status line uses the same words and colours (LinkStatus.PROBE_WORDS), and the top line is hidden while a start window stands.

## Validation

tests/hud_round3_smoke.gd (probe words, a link since forgets them), tests/start_screen_smoke.gd (card and top line agree; top line hidden behind the start window).

## Decisions and evidence

Decided by Fable, 2026-11-12: the link status owns the reading including the port look; three no-link states with the same words and colours in both places; red only for an unexpected drop; the top line hidden while the start window stands; no new states or timers.
Deviation (worker, minimal scope): the MmapperProbe node stays in StartController, which feeds its result to LinkStatus.show_probe(); the words and colours live only in LinkStatus. A link that drops in a run with no start window (idle phase) still reads "MMapper disconnected" red, as before.

## Handoff / resume

Updated: 2026-11-12, ThinkPad live-windows worker
Commit: branch fix/live-windows-1112
Implemented: see Acceptance
Validation: quick_gate + handover_check on arch (see the PLEASE LAND line)
Next action: land; next live check confirms it in the game
Blockers / unverified: no live re-check (no live tests in this package)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: live: after rent, the top line and the start card agree
- its live check is still to do: live: after rent, the top line and the start card agree

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: branch fix/live-windows-1112 implemented LinkStatus.PROBE_WORDS; sibling FIX.470 landed d1bf00c6b same branch
