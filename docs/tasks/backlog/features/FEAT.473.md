---
id: "FEAT.473"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "2d3d2557f329 2026-12-16"
asked_user: "2026-12-16 2d3d2557f329 276d86fbe034bcce the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.473 — The launcher notices an unclean exit at the next start and offers the log
## Goal and scope

The user's game crashed at 00:53:41 on 2026-12-03 (FIX.818) and its core dump ran until 00:58:27: 4 m 46 s the user saw as a frozen window (Fable's analysis <storage>/fable-1203-crash/ANALYSIS.md, sections 1, 2, 6; the coordinator confirmed in the journal).

The launcher notices the unclean-exit marker (FEAT.472) at the next start and offers the last log: open the folder,
copy the path, or attach it to a #createticket.

## Acceptance

- After a crash, the next launch says so and offers the log once.

## Validation

a launcher smoke with a marker present.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FEAT.472
Blockers / unverified: none

## Branch review 2026-12-16

Branch origin/feat/watchdog-472-473 (reviewed 2026-12-16): same single commit as FEAT.472 (GameLog and the unclean-exit marker are this ticket's part); see FEAT.472 for what is left: rebase by hand and land, then fold FEAT.565's ladder marker in; FEAT.504 depends on it.

## Slice 2026-12-16 (feat/472-watchdog-1216)

The launcher takes the marker of a game that is gone (UncleanExit.take(), once) and shows a notice in its left column
under the status: "The game did not close cleanly last time (TIME UTC): it froze and was stopped: ... / crashed: ... /
ended without closing (stopped by the system, out of memory, or a power cut)." and "Its log: PATH", with Open log folder,
Copy path and Dismiss. Not built: attaching the log to a #createticket (a request carries a view picture only and the
launcher has no map); the player attaches the copied path's file by hand. Test: launcher_unclean_smoke.
