---
id: "FEAT.473"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
stage: "gate"
branch: "feat/watchdog-472-473"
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
Commit: branch feat/watchdog-472-473
Implemented: LauncherRun.notice_unclean() takes UncleanExit's marker of a game whose process is gone (offered once);
LauncherWindow shows a notice above the rest: the account (froze / crashed / ended without closing), the time, the
log's path, Open log folder, Copy path, Dismiss. #createticket cannot carry a log (a map request takes only a WebP of
the view and needs a loaded map; the launcher has neither), so only folder and path are offered.
Validation: tests/launcher_unclean_smoke.gd (notice, buttons stubbed, taken once, a running game's marker not offered,
a lost log said without buttons).
Next action: land; a picture of the launcher's notice for the user.
Blockers / unverified: only the release shares user:// between game and launcher; a checkout's game marks
app_userdata/Indemma, which no launcher reads.
