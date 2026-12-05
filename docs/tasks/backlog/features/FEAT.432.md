---
id: "FEAT.432"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.432 — Settings shell: a category rail, the page owns its scrolling, restart notes inline
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Settings has seven horizontal tabs filling the region beside the room information, and Comfort's three controls sit in
the same full-height shell as the long editor pages (review pages 2, 6). Wanted: a reserved-width category rail where it
fits and a compact category selector where it does not; the category title and close fixed; the active page owns its
scrolling and keeps its position; every page laid out the same way (groups, a value column); a change that needs a
restart says so inline and the pending ones are summed up by the heading. Per page (page 6): Graphics (Display and
Preset, Performance, Advanced quality), Interface (layout, readability, world labels), Discovery (the master switch
first with its outcome, its dependants with their disabled reason), Log and Transcript (reading first; Gags and
Highlights one subsection with counts), Comfort (three rows in a reading column), Data and logs (local recording,
shared data, developer tools apart), Keys and aliases (a searchable list with a selection editor; Core versus
Character and inherited or overridden state visible), the log-rule and gag editors (Sample, Match, Priority and
destination, Preview).

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- One shell with a rail or selector, the page scrolling alone, its position kept when switching pages.
- Each page follows the review's grouping; restart-needing changes are marked inline.

## Validation

settings smokes; hud_capture.gd --settings at 1280x800 and 1920x1080; quick_gate.

## Decisions and evidence

Review pages 2 and 6. Related: FEAT.367 (keys and settings windows on the bindings list), FEAT.386 (Settings and Developer menu cleanup): coordinate, do not redo.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: slice 1 feat/settings-shell-432 (91f5f1645); slice 2 branch feat/settings-restart-432
Implemented: slice 1, the shell: a category rail of the seven (180 px reserved) left of the page where the region is at
  least 820 px wide, else one compact selector above it; the tab bar hidden, the title and × fixed; each page its own
  scroll, keeping its place when another is shown. Slice 2, restart notes: the Graphics rows whose change waits for a
  restart (renderer, model, character and full-quality textures, shader warm-up) say "Changed: ..." in the warning
  colour once changed from what the run started with, and a line over the rows sums them ("2 changes waiting for a
  restart: ...").
Validation: settings_window_smoke, graphics_settings_smoke, menu_smoke, the window fit/region/targets smokes
Slice 9 (branch feat/keys-editor-432), the last: Keys and aliases' editor says what it holds: a new entry and the
  profile it goes to; a row of the player's own, its profile (Core or Character) and the inherited binding it is over;
  a row from shipped, a preset or an include, that Save makes the player's own copy over it. A taken input is named under
  the input as it is typed or pressed. The Gag and Highlight editor's rule can be written by hand ("Edit the rule by
  hand", folded away; a click on a word builds it anew).
Landed: slice 9 as f0f38d3a9 (2026-12-01); all nine slices on main.
Next action: none; done
Blockers / unverified: the rail not seen in a capture (the capture runs at 1280 x 800, where the selector shows)

Replaced 2026-12-05 (ADR 0263, on FIX.918's branch): the Settings rail and its compact selector are gone; the seven
categories are tabs along the top at every width (the user: "Shall we go back to tabs above?" - "Yes").
