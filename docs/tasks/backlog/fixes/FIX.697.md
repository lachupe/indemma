---
id: "FIX.697"
kind: "fix"
status: "done"
priority: "P1"
area: "tools/captures"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.697 — tools/hud_capture.gd --settings types sample rules into the player's real Core profile (eat bread, F5/F6, $door=gate)
## Goal and scope

The user, 2026-11-29: "Do not automatically eat bread - where does this come from??"

`tools/hud_capture.gd` take_settings() (FEAT.367) typed six sample rules with `-core`, and they landed in the player's
real Core profile (user://, the game's own user folder) at 04:31:
- `kk` alias;
- `#var door=gate`;
- `#bind F5=open $door`, which overrode the player's slot 5;
- `#action >hunger You are hungry.=eat bread`;
- a sun gag;
- a tells-to-comms action.

`#bind F6=close $door` was written by the same run. A script run must never write the player's files.
ProfileStore already refuses (`profile_store.gd:54-61`), but InputProfile and the rules files do not.

Done by hand on 2026-11-29: the planted lines were removed from the user's files. A copy of the files as they were is
in `storage/ui-fixes-session/user-rules-backup-1129/`.

Fix at the source:
- One guard for every user:// writer of the rules (InputProfile, actions, gags, include files, the migrations): under
  `--script`, writes to the real user folder are refused, as ProfileStore does.
- The capture tool works in a scratch rules folder, so its sample rows show without touching the player.
- A test: a scripted run typing `#alias -core` leaves the real folder untouched.

## Acceptance

- After `tools/hud_capture.gd --settings`, the real user folder's rules files are byte-identical.

## Validation

The new test, hud_capture --settings run once, quick_gate. No bake.

## Decisions and evidence

- Found 2026-11-29 from the user's report (above). It may also explain FIX.695, since `$door` was preset to "gate".

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/user-rules-guard
Implemented: `ScriptRun` (src/runtime/core/script_run.gd), the one guard: a script run on the real user folder keeps its
rules in a scratch folder of its own (`ScriptRun.players()`: CommandRunner.root, CommandEngine includes, the profile
screen's rules root, the line rules' folder), and every writer of the rules refuses the player's files
(`ScriptRun.refuses()`: InputProfile.save_to and seed_class, RulesMigration.run, LineRuleList.write_file and
save_state). ProfileStore's own check now asks ScriptRun (one check, not two). tools/hud_capture.gd needs no change: it
runs on the scratch folder by itself.
Validation: tests/script_run_guard_smoke.gd; hud_capture --settings once with the real folder's rules hashed before
and after; quick_gate.
Next action: none
Blockers / unverified: none
