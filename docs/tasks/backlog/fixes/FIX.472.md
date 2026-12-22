---
id: "FIX.472"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.472 — Live-play manual: run.sh timeout kills the driver; --no-profile skips the character's aliases
## Goal and scope

The live checks found two traps the manual did not name: run.sh wraps script runs in `timeout` (INDEMMA_TIMEOUT, 900 s), so the driver dies after 15 minutes and leaves the character linkless; `--no-profile` loads none of the character's aliases/bindings (an alias reached MUME raw). Evidence: `storage-notes/live-checks-2026-11-12/NOTES.md`, `storage-notes/live-checks-2026-11-12/11-aliases-tab.png`, `storage-notes/live-checks-2026-11-12/12-socials.png` (arch).
Files: docs/manual/live-play.md.

## Acceptance

- The manual's driver command carries INDEMMA_TIMEOUT=0 and a Trap paragraph says why.
- It says what --no-profile leaves out and how a profile could be played (untried, FEAT.264), and lists the driver's gaps.

## Validation

Docs only; handover_check.

## Decisions and evidence

- The profile route (copy the character's profile and rules files into the sandbox's user://, start with --profile=<name>) is untried: verifying it is part of FEAT.264.

## Handoff / resume

Updated: 2026-11-12, ThinkPad live-windows worker
Commit: branch fix/live-windows-1112
Implemented: see Acceptance
Validation: quick_gate + handover_check on arch (see the PLEASE LAND line)
Next action: land; next live check confirms it in the game
Blockers / unverified: no live re-check (no live tests in this package)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 6960254d8 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: 6960254d8 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: sweep: 6960254d8 (2026-11-12) names it, live check still to do; docs/manual/live-play.md
