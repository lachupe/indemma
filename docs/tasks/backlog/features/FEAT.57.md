---
id: "FEAT.57"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.57"
owner: "unassigned"
closed: "2026-10-17"
---

# FEAT.57 — Log & Transcript settings: a gear on the prompt line, one dialog, split scrollback
## Goal and scope

The user, 2026-10-16 (/grill-with-docs): "in the lower left corner of the prompt line, add settings button with all
the setting possible for the log / transcript." Plus, in the same session: split scrollback with Shift+PgUp/PgDn, the
big right-click menu on the Log removed, clicks past the text passing through to the game view.

Owned paths: src/runtime/features/console_panel.gd (prompt line, tabs, scrolling), src/session/log_menu.gd (right-click),
a new dialog under src/hud/, src/runtime/app/map_explorer.gd (settings keys), main_menu.gd (View shortcuts), tests.
Terms: CONTEXT.md "Transcript", "Log & Transcript settings", "Split scrollback".

## Decisions with the user (2026-10-16)

1. A small muted gear at the far left of the prompt line, before the mode letters (R C W S H). No key binding.
2. It opens the Log & Transcript dialog: a dialog window (hud.add_popup + DialogStack, like GraphicsDialog) over the
   game view, never over the room info panel; Esc or its x closes it; changes apply at once; stored client-wide in
   map-loader.json. It is the new standard place; View > "Automatic commands in the Log" and View > "Room descriptions
   in the transcript" stay as shortcuts showing the same values.
3. Section "Both" (Log and Transcript): text size (default 11, today TEXT_SIZE), background opacity (default as today,
   HudFade.LOG_ALPHA / READER_ALPHA), scrollback length (default 1000, today SCROLLBACK_LINES), timestamps (optional,
   default OFF; HH:MM:SS local arrival time, muted, at the start of the line; every line keeps its time so turning them
   on shows them for older lines too), the split share (default 2/3 history, 1/3 live).
4. Section "Log": automatic commands, all and per source (log_auto); Gag groups with hit counts; Highlight groups;
   your own commands echoed in the Log (default OFF; same muted colour as the Transcript's echo); Reload rules and
   Open rules folder.
5. Section "Transcript": room descriptions on/off (transcript_descriptions). No other hiding: the Transcript stays raw
   (the user withdrew a "hide automatic commands in the Transcript" switch as confusing).
6. Right-click: the big right-click menu (LogMenu's settings: auto commands, groups, reload, folder) goes. Right-click
   on a line of text keeps a short menu: Gag this line..., Highlight this line..., Rank in MMapper. Any click past the
   end of a line or on empty space in the Log or the Transcript passes through to the game view (mobs, players, rooms),
   as FEAT.48 does for empty panel space.
7. Split scrollback: scrolling up splits the view; the upper part (default 2/3) scrolls back, the lower part stays live
   following new lines under a thin divider; scrolling to the end closes the split. Same in the Log, the Transcript and
   the large reader.
8. Keys: Shift+PgUp / Shift+PgDn scroll the shown stream by a page (Shift+PgUp opens the split), also while typing in
   the prompt line. Esc order: the newest open dialog closes first (DialogStack, FIX.233); with none open, Esc closes
   the split and jumps back to live; otherwise Esc does what it does today.

## Acceptance

- The gear opens the dialog; every setting above is in it and applies at once; values persist across runs and match
  the View shortcuts.
- Right-click on a text line shows only Gag / Highlight / Rank; right-click or left-click past the text reaches the
  game view.
- Split scrollback as in 7 in the Log, the Transcript and the reader; Shift+PgUp/PgDn and Esc as in 8.
- Timestamps off by default; on shows HH:MM:SS for old and new lines.
- No window covers the room info panel.

## Validation

Extend tests/quiet_looks_smoke.gd / log_hookup_smoke.gd and hud_smoke; a new smoke for the dialog (settings round
trip), the split (scroll up splits, new lines land in the live part, end/Esc closes), the keys, timestamps and the
pass-through of clicks past the text; menu_smoke (View stays within its line cap). tools/quick_gate.sh with them. The
look is the user's (docs/revision.md rows).
## Handoff / resume

Updated: 2026-10-16 (Europe, local)
Commit: branch claude/feat-57-log-settings (see the handover message for the final sha)
Implemented: GearButton (src/runtime/hud/gear_button.gd) first on the prompt line; LogSettingsDialog (src/runtime/hud/log_settings_dialog.gd)
on the popup layer in Hud.dialog_region() (the sheet's region: right of the room info panel, above the log), joined to
DialogStack. Its sections are Both (text size, Log and reader background, scrollback, timestamps, split share), Log
(automatic commands all and per source, own commands, Gag and Highlight groups with hits, Reload rules, Open rules
folder) and Transcript (room descriptions). The console keeps the values (view_settings()/restore_view_settings(),
map-loader.json "log_view"). Every line keeps its arrival time (Log: ImportantLog `received`), so turning timestamps on
stamps old lines too. Your own commands are always kept in the Log's lines with the tag "echo", hidden while
echo_in_log is off. Split scrollback: one live label under a 1 px divider, written from the shown tab's newest lines;
reading back (wheel, Shift+PgUp, left bar) opens it, reaching the end or Esc closes it. Esc order is in
CommandRunner.escape_contexts(): newest dialog, then the split, then what Esc did before. LogMenu now has only Gag,
Highlight and Rank, and only on a line of MUME's. PassingText treats space past a line's end as free. The wheel over a
Log that can scroll scrolls it past a short line too (FIX.23 kept).
Validation: tests/log_settings_smoke.gd (new, 67 checks: gear, dialog round trip, View shortcuts, timestamps, echo,
line menu, past-end, split + Shift+PgUp/PgDn + Esc in the Transcript, Log and reader); gag_log, highlight,
quiet_looks, input_layer and gag_editor smokes moved from the menu to the dialog; quick_gate log in the shared notes
(feat57-gate-2026-10-16.log).
Next action: the user's look (docs/revision.md FEAT.57 rows).
Blockers / unverified: the look (gear drawing, dialog layout, divider) has not been seen on screen. Right-clicking a
Transcript (Main) line still opens no menu: its lines carry no Log entry. A wrapped long line counts as text up to
the end of each row.
Proposed TODO / changelog text: see the handover message.

## Closed (2026-10-17)

The user checked it: "Works". It now stands as the Log and Transcript tab of FEAT.59's Settings window (the gear opens
it). Defect filed: FIX.240 (Escape should close the split scrollback before dialogs opened earlier: newest first,
replacing decision 8's order). Any further look finding goes in as a FIX against FEAT.59.
