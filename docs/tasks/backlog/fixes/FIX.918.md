---
id: "FIX.918"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "19e26ff0c8d7 2026-12-11"
stage: "shots"
branch: "fix/918-profile-fits"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.918 — Profile editor: sections still need scrolling on the user's Windows screen; the form must fit any window down to the minimum size
## Goal and scope

The user, 2026-12-05, on the published v0.0.1 on their Windows machine: "Profile editor still has some strange lower
sections you have to scroll into".

FIX.857 slice 2 (in v0.0.1) made the creation form fit with no scroll at 1280x1040 only. A real screen is often
shorter in Godot's logical pixels (1920x1080 at 125-150 % scaling is 864-720 tall, minus the taskbar and title bar).
Remove the class, not this one size: the profile editor's sections lay out to the window they get (columns beside the
figure preview, a section that folds, or a smaller preview) so nothing hides below the fold, down to the game's
minimum window size. Same rule for every service and start window that scrolls today (check the others, list them).

Fact and owner: new: `ui.window_fits` (a window's content fits its window down to the minimum size), owner the
layout helper the fix adds; drawn_check: the smoke below.

## Acceptance

- At the minimum window size and at 1920x1080 with 125 % and 150 % scaling, the profile editor shows every section
  with no scroll bar.
- A rule test opens each start and service window at the minimum size and fails if its content is taller than the
  window (no per-window numbers).

## Validation

quick_gate; off-screen pictures of the profile editor at the minimum size, 1280x720 and 1536x864.

## Decisions and evidence

- FIX.857 point 4 and slice 2: the earlier fix and its 1280x1040 capture.
- The user's Windows resolution and scaling are not known yet.

## Handoff / resume

Updated: 2026-12-11 CET

Commit: pending on `fix/918-profile-fits`. Git could not create the worktree's index lock on the read-only filesystem.

The profile form used a separate viewport calculation that reserved space for its centre lift and put the form in a
scroller. Creation and edit now use columns beside an expanding figure preview, with the portrait picker under it
and previous and next portrait controls. `WindowPlace.fit_content()` sizes scrollable data panes from measured
content and the window's HUD region. Characters and Play offline no longer calculate their own list heights.
The Shop's item description and repair receipts use the same fitting rule. ADR 0319 records the fit rule.

Scrolling windows audited: Profiles (profile list and editor), Characters (list and MUME's info reply), Play offline
(profile list), Shop (stock, Yours, and Mend and resize), Guild (practice list), and Trophies (trophy list). The editor
and portrait chooser no longer scroll. Long data lists and replies scroll within their panes. Start, Login, and Inn
have no scroller. The smoke also covers the On the ground list.

The fast `start_service_window_fit_smoke` opens the windows at the `UiScale.DESIGN` minimum logical layout size. It
checks each visible section inside its window and checks both profile forms at 1280 × 720 and 1536 × 864.

Validation: the facts registry, generated facts table and smoke tier, and Python contracts.

Next action: commit with `Fixes: FIX.918` and `Co-Authored-By: Codex <noreply@openai.com>` as the last two lines,
then run the smoke, the existing profile and window smokes, and the gate on the test machine.

Unverified: Godot layout, the gate, off-screen pictures, and the user's actual Windows resolution and scaling.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (19e26ff0c8 2026-12-11 Start and service windows fit their window: the profile editor reflows); not re-verified by picture.
