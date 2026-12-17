---
id: "FIX.469"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.469 — Game menu Keys and mouse opens an old unframed full-screen text dialog
## Goal and scope

☰ › Keys and mouse… opened the old Godot AcceptDialog (no frame, no title, no ×, lines running off the right), not the Settings Keys and aliases tab that `#keys` and Ctrl+Shift+Esc open (FIX.458 said the menu should too). Its text held, besides the key table the Bindings tab lists, help the tab lacked: Escape's three meanings, typed lines, the mouse (figures, first person, minimap, map), the corners. Evidence: `storage-notes/live-checks-2026-11-12/33-keys-from-menu.png`, `storage-notes/live-checks-2026-11-12/32-game-menu.png` (arch).
Files: main_menu.gd, map_explorer.gd, contexts.gd, input_controller.gd, keys_dialog.gd; tests menu_smoke.gd, key_layers_smoke.gd.

## Acceptance

- ☰ › Keys and mouse… opens Settings on the Keys and aliases tab; the AcceptDialog and help_text() are gone.
- KeysDialog's last tab, "Mouse and more", shows the old help (minus the key table) wrapped and read only; the Bindings tab names the profile layers that bind over the defaults under its list.

## Validation

tests/menu_smoke.gd (help_checks: the entry opens the tab; Mouse and more shows the help, no list); tests/key_layers_smoke.gd (the Bindings tab's layer line).

## Decisions and evidence

Decided by Fable, 2026-11-12: the entry keeps its name and opens Settings › Keys and aliases (one way in, one frame); the fixed help becomes a fifth, last tab "Mouse and more" (wrapped, read-only, scrollable); the key-table lines are dropped from it (Bindings is the list); the "From rules: …" layer lines move under the Bindings list, shown only when a layer binds over the defaults; the AcceptDialog and its text-assembly path are deleted, no fallback.

## Handoff / resume

Updated: 2026-11-12, ThinkPad live-windows worker
Commit: branch fix/live-windows-1112
Implemented: see Acceptance
Validation: quick_gate + handover_check on arch (see the PLEASE LAND line)
Next action: land; next live check confirms it in the game
Blockers / unverified: no live re-check (no live tests in this package)

### 2026-11-27: absorbed into FEAT.367

The keys and settings windows are laid out again on the one bindings list of the client-language effort (FEAT.367, after FEAT.365). FEAT.367 checks what is left of this ticket against main first.

### 2026-11-29: covered on main (ui-batch-1129)

Checked against main 58dd15202 (FEAT.367): every way in opens Settings › Keys and aliases. The menu entry `help.keys`
calls `open_settings(SettingsWindow.KEYS)` (main_menu.gd); `#window keys` and Ctrl+Shift+Esc go through
`CommandRunner.open_dialog()`, which calls the same `open_keys` MainMenu sets. The AcceptDialog and help_text() are
gone; the mouse's help stands read only under the Bindings table (KeysFoot, "Fixed inputs and the mouse"), which
FEAT.367 made of the old "Mouse and more" tab. Off-screen picture: storage/ui-batch-1129/FIX.469-keys.png
(hud_capture --windows, 1280x800). No code change.
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
