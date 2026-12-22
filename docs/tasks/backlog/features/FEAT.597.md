---
id: "FEAT.597"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.597 — Copy / Reset Char…: copy another character's rules, reset to a class starter or wipe to System + Core, a .bak first; no Open folder or Import buttons
## Goal and scope

UX Track 5a, item 5.3 of the UX lead's plan (storage, ux-ui-2026-12-12/ux-ui-master-spec-and-plan.md, Track 5; plate
client-settings-rework-v2.png). The spec's words:
> "**Remove File-Hunting Clutter & Add `Copy / Reset Char…`:** Remove `Open folder`, `Open file`, and raw `Import` buttons from the Client UI. Add **`Copy / Reset Char…`** popover allowing: (a) Copy from another character (`Woland` → `Idwar`), (b) Reset to a class starter template, or (c) Wipe character overrides to `System + Core` — always writing a `.bak` backup first."

The user, via the coordinator: "you (small arch, release baker) may take UX Tracks 3b (...), 4 (...) and 5a (settings 7-tab regroup) from Neon's plan".

Paths: src/runtime/hud/char_config_copy.gd (the .bak and the rewrite), src/runtime/hud/char_copy_reset_dialog.gd (the popover),
src/runtime/hud/keys_dialog.gd (its footer), src/runtime/hud/log_settings_dialog.gd, src/runtime/app/command_runner.gd.
Must stay compatible with FEAT.595 / ADR 0333 (the new-character wizard): the same starter templates and the same
writer: CharConfigCopy.restart() keeps the .bak, takes the file away and has `ConfigTree.start_character()` write it again.
config_tree.gd itself is not changed (the coordinator, 2026-12-12 17:23: the Track 5b worker owns config_tree.gd,
input_profile.gd and command_engine.gd).

Fact and owner: client.config_layers, owner src/runtime/hud/config_tree.gd (what a character's file starts with, still written there; no new row).

## Acceptance

- The Keys and aliases footer has no "Open the folder" or "Import"; Log settings has no "Open rules folder". Typed `#rules` and `#import` stay.
- "Copy / Reset Char…" opens a popover: Copy from another character (every character with a config file but the played one),
  Reset to a class starter (the wizard's template list, `ConfigTree.template_classes()`), Wipe overrides (the file becomes `#include core`).
- Each writes `characters/NAME.txt.bak` (the file as it was) before replacing the file, then the rules are read again.
- With no character played, nothing in it can be pressed.

## Validation

tests/char_copy_reset_smoke.gd (the .bak, a clean read-back after copy, reset and wipe; the popover's asks; the removed
buttons); tests/log_settings_smoke.gd; quick_gate.

## Decisions and evidence

Worker's calls: one .bak per character, each change overwriting the last one; Export and Reload stay in the footer; the
.bak is never read as a character (only .txt files are). Wipe is the foot's danger button (window convention), not a row.

Open questions for the UX lead / the user (recommended first):
1. Reset drops the character's keys layout `#include` (e.g. keys-classic). Recommended: keep the file's own includes on
   Reset (Wipe drops them); or leave as is.
2. The button sits in the Keys and aliases footer; the plate has it in the Settings head. Recommended: the 5.2 regroup
   moves it there (it is `asked("copy_reset")`).
3. Offline characters show by file name ("Offline 1"), not ProfileStore's label. Recommended: fine for now.

## Handoff / resume

Updated 2026-12-15. The combined settings work in `f0a3dcfaf1` and `386573bf0a` replaced the
original `feat/ux-track5a-copy-reset` branch. The coordinator excluded that branch from integration.
The original worker reported char_copy_reset_smoke and log_settings_smoke passing. No picture was taken.

Verify the current Client Settings dialog, disabled actions without a character, and the backup and
reload behaviour for copy, reset and wipe with disposable settings. Check the reset include question
above against the current design before closure.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (tools/accept.py, 2026-12-17-2313.json):

> done, close
