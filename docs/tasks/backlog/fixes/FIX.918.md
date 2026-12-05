---
id: "FIX.918"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/ui-fit-918"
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

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the game's minimum window size and the Windows logical size at common scalings; then the layout rule
Blockers / unverified: the user's screen size and scaling

Slice 1 (2026-12-05, branch fix/ui-fit-918): the shared cause: WindowPlace gave a window at most its class's preferred
width whatever the room, and a window too tall had its scrolling body shortened (fit_bodies()); its content stood in one
column, so the width could not help; the profile form had its own scroll and height rule (FittedScroll). Now one rule:
WindowColumns (a window's sections in columns) and WindowColumns.spread() (one column more while the window is taller
than its room and the room's width holds one more), called by WindowPlace.fit_to()/fill() before any body is shortened
and by the Settings window for its pages. Changed: the profile form (stage / identity / Discovery and start /
portraits; FittedScroll deleted; the stage small in a room shorter than 1.75 large stages), the Graphics dialog's
groups, the Settings pages' groups. Every other window already stands whole without a scroll at the four sizes (no
change needed). The game sets no least window size: the stretch keeps the logical room at least 1280x800. Check:
tests/window_room_rule.gd (run by window_fit_smoke) (every window at 1280x800, 1280x720, 1536x864, 1920x1080). Fact ui.window_fits.
Pictures: <storage>/ui-fit-918/before|after/*.png.

Slice 1, after the user's look (2026-12-05): "Windows - graphics shouldstay as it was - one column". The Graphics dialog is
back to one column (as on main); tests/window_room_rule.gd keeps it out of the scroll check by name (ONE_COLUMN), with
the user's words. The Settings window's columns stay. The profile editor: "still does not take available space on the
screen and packs stuff in a strange way ... There is space left and right of the figure. Figure selector up or below
figure the rest in sections left and right": a Fable adviser reviews its layout (<storage>/ui-fit-918/FABLE-REVIEW.md).

Slice 2 (2026-12-05, the Fable review): the profile editor on WindowStage (src/runtime/hud/window_stage.gd): Character
and Portrait left, the figure in the middle at 8:11 with `< Body n of m >` and the poses under it, Discovery and Start
right, the foot across; size class &"stage" (WindowPlace: the room the HUD gives, up to 1400 wide, the whole height);
the figure scales with the room (275-660 tall), the sides as wide as their content needs (at most 420). Fact ui.window_stage. Check: window_room_rule's
stage_rule() and stage_sizes() (in window_fit_smoke) at 1280x800, 1280x720, 1536x864, 1920x1080, 2560x1440, create and
edit. Pictures: <storage>/ui-fit-918/after-stage-{1536x864,1920x1080,1280x800}/profile-creation.png.

Slice 3 (2026-12-05, the rules "no comments in the code" and "Do not quick fi, solve the root cause"): comments deleted
from every GDScript file the branch changes (the removed text kept at <storage>/ui-fit-918/removed-comments/); what a
reader needs is in docs/current/ui-style.md 8.2 and 8.9. Root cause instead of the 300 px side minimum: the sides'
least is the widest part their content needs (WindowStage.content_width()), the portraits wrap (HFlowContainer) instead
of standing five to a row, so the figure gets what the content leaves. Not run in Godot yet (the coordinator runs it).
