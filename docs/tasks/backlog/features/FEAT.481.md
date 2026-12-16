---
id: "FEAT.481"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "9acfe24fda24 2026-12-11"
asked_user: "2026-12-16 9acfe24fda24 3aa5a1b38a7be814 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.481 — Transcript mode: a full-screen transcript over the room view, the HUD's fight pieces on top, for intense PK

## Goal and scope

The user, 2026-12-03 (exact words), after FEAT.480 (the fight line as MUME's prompt): "Honestly, this goes in direction,
where i think opening up a full screen transcript and showing just some of the ui goodies will provide the battle interface
everyone always wanted. Without 3d. Haha" -- "It might be trully viable if someone gets into intense PK situation. Old habits
require old solutions. Yes, please. I mean we just need additional transcript mode with full screen below other widgets, but
covering the room view. And may be room info getting reduced, but that later. The slots need to hide, quick actions not show
up, fight prompts goes down to the lowest line text needs space." -- "Are we sure capable of showing walls and walls of
quickly flying text?"

A transcript mode, switched by a key and a menu entry: the transcript (ConsolePanel's main view) fills the screen under the
other widgets and covers the room view; the avatars, the group column, the effects and the lower-right corner stay on top;
the action slots hide, the quick actions don't show, and the fight line (FEAT.480) moves to the lowest line. The 3D view
stops drawing while it is covered (no world cost under the text). Room info reduced: later, not here.

## Acceptance

- One switch in and out; the layout is one HUD mode (Hud's layout owner), not per-widget flags.
- In the mode: the slots and quick actions are hidden, the fight line is the bottom line, the transcript uses the rest.
- The world view is not rendered while covered, and comes back as it was.
- Flood: a measured run of fast coloured text (at least 200 lines a second for 60 s, MUME's colours, a PK-like mix) at
  1920x1080 keeps frames inside the frame budget and memory flat, with today's 1000-line scrollback; the result is
  written down. If it fails, the transcript's append and trim path is fixed first (it appends once a frame and trims with
  remove_paragraph(0); full-width reflow of a RichTextLabel is the suspect).

## Validation

A layout smoke for the mode; the flood run as a perf probe (warns, never a hard red, AGENTS.md principle 2).

## Answer 2026-12-03 (Fable's plan, `<storage>/fable-1203-review/PLAN.md`)

- Ctrl+T: Fable proposed replacing today's opened-up log with Transcript mode. The user: "I'd let the user decide which
  mode he wants to have on Ctrl+T. Is there space for a little toggle in this additional menu left down next to log
  area?" Decided: three views stay (World, the opened-up log, Transcript); Ctrl+T toggles World and the one the user
  picks, with a small toggle in the menu at the lower left beside the log (also in Settings › Keys). `#mode world`,
  `#mode log`, `#mode transcript` set a view directly and can be bound.
- After a restart (the user chose the recommended option): the view the user left, the "Transcript · Ctrl+T" chip
  showing the way back; a view switched on automatically (FEAT.490's PK set later) is never saved.
- Typing in Transcript (the user chose the recommended option): the command line always has the keyboard; letters
  type; only the keypad, F keys and Ctrl/Alt chords act as bindings.
- Fable's other choices (PLAN.md section 3): Escape never leaves the mode; dialogs and the large map open over the
  transcript; holding Ctrl+T peeks the other view (a second slice).

## Answer 2026-12-03: Ctrl+T cycles (the user; FEAT.478's `cycle` binding)

Ctrl+T tapped toggles World and the last other view chosen; Ctrl held with T tapped steps World → opened-up log →
Transcript in a small strip by the log, committed when Ctrl is released. This replaces the toggle by the log as the way
to pick Ctrl+T's partner; that toggle stays optional, as a hint.

## Answer 2026-12-11: what stays on top, what hides (the user, via the coordinator)

The user (exact words): "avatars, group, minimap must stay on top of the maxed transcript. room info is hidden, quick
actions panel is hidden, fight popups is hidden. Settings, important dialogs appear on top". Decided: over the full
transcript the avatars, the group column and the minimap; hidden the room info (this replaces "room info reduced:
later"), the quick actions panel and the fight popups; Settings and the important dialogs over everything.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: measure the flood first (its own slice), then the mode, after the UI package and FEAT.480
Blockers / unverified: the transcript has never been measured under a flood

Slice 1 (branch perf/transcript-flood-481): the flood measured. Probe tools/transcript_flood_probe.gd (warns, never
fails; manual: docs/manual/store-and-machine.md "Probes"): MMapper terminal packages on a fake link through the
session's handler into Main, PK mix in MUME's colours, 200 lines/s for 60 s, 1920x1080 off screen, today's size and
full window, then each handler's share per package and the label's own costs at 1000/5000/10000 lines. Results and
verdict: <storage>/flood/RESULT.md. At the shipped 1000-line scrollback it keeps up: delivery ~0.7 ms a line with
every handler, layout under 1.3 ms p95 a frame even at full width, memory flat over 60 s (static +0.4 MB). Fixed in
passing: render_new() no longer adds up the whole scrollback's paragraph counts on every chunk (TabView.total), and
AnsiText.to_bbcode() takes runs between escapes with find() instead of a character loop (0.02-0.04 ms a package now).
Unverified: absolute frame times (the test machine was loaded all morning, idle frames 44-72 ms). Finding for the next
slice: the label's top trim, remove_paragraph(0), walks the whole label per line in Godot 4.7: ~0.4 ms a line at 1000
lines, ~16 ms a package at 5000, ~85 ms at 10000 -- the larger scrollback settings would sink under a flood; the trim
needs a way that does not cost the label's size per line (writing it whole costs 31/156/496 ms, no better as a hitch).

Slice 2 (branch feat/481-transcript-mode): the mode. Hud.view_mode (world, log, transcript) is the one owner:
set_view_mode(mode, keep) and apply_view() drive the log opened up, the world not drawn (the root viewport's
disable_3d), the ground, the "Transcript · Ctrl+T" chip, the cells, extras, variables line and quick actions held back,
the transcript's layer under the avatars, group and minimap; layout() places the transcript from the top row to over
the fight line, left of the minimap's column. `#mode world|log|transcript`; `#list view=world, log, transcript`; View
menu "Transcript mode"; settings key hud.view (only views the player chose). The opponent marker and the hover card
stand down while the world is not drawn (the fight popups). Smoke: tests/transcript_mode_smoke.gd. Flood
(tools/transcript_flood_probe.gd now switches the real mode for `full`; RTX 3060 Ti, Forward+, 1920x1080, 1000-line
scrollback, 200 lines/s for 60 s, the package bake running beside it): Transcript mode idle p50 5.8 ms / p95 8.3 ms;
flood p50 13.2 ms, p95 22.6 ms, p99 30.7 ms, 72.8 fps, 1242 of 4370 frames over 16.7 ms, one long frame (440 ms);
feed p50 2.7 / p95 8.5 ms a frame, layout p95 0.38 ms; static memory flat (3461 -> 3460 MB). Per package: console.write
0.96 ms, the label's remove_paragraph(0) trim 2.6 ms at 1000 lines, append 0.02 ms. Verdict: within 60 fps on average
but the p95 is over the budget at a 200 lines/s wall; the trim is the largest single cost and is the next slice.
