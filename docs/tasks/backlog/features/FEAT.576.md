---
id: "FEAT.576"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["first_setup_smoke", "rules_choice_smoke", "rule_editor_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md; the user looked at the windows and said 'Yes, land it' (relayed)", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:08Z"}
---

# FEAT.576 — Profile setup: a new character picks a template; the Keys window shows the layers and where each rule comes from
## Goal and scope

The user, 2026-12-09: "How the user creates profile, where he selects his config - UI part".

Design section "Setup in the interface". ProfileScreen's creation view gains a "Setup" field listing the templates with a
line of description each, preselected from class and race. The Keys and aliases window gains the layer header
(System, Template with a chooser, Core, Character), shows for each rule the layer it comes from, writes an edit to Character
or Core, overrides a shipped row instead of editing it, and offers "Copy into my character", "Open the config folder" and
"Manual".

Fact and owner: client.config_layers (FEAT.575); the template a character plays on: its `#template` line, one owner

## Acceptance

- A new character plays at once on the template chosen; changing the template in the Keys window changes the keys without a restart.
- Every row of the Keys window names its layer; a shipped row cannot be edited in place.

## Validation

Rule tests on a made profile and made templates; the user looks at both windows.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.575
Blockers / unverified: FEAT.575

### 2026-12-09 (ADR 0304)

Changed by ADR 0304 items 6-7 (the user's words there). First setup: the proposed setup explained once by the template's sections; then "Use Azazello's" (copies core and one player file), "Bring my own" (the prompt and manual, then Import, which makes the files the player's core and player), or "Start empty". Editors: a tab a kind, the whole effective list sortable by name, key or file, a "From" column, a file filter, in-place edit of the player's own line, an override in "Save to" for a system line, "Open file". Design section 6 as rewritten.

### 2026-12-09 (ADR 0305)

Setup copies core and one character template into the new character's file; Import takes a core and character files.

### 2026-12-12 (UX Track 5a, spec 5.2, branch feat/ux-track5a-settings-ui)

Done: Settings regrouped into seven rail categories in three groups (Look & Play: Interface & HUD, Log & Transcript,
Graphics & Camera, Sound & Alerts, Gameplay & Discovery with the Comfort rows; Built-in client: Client Settings; Account:
Profiles & Data). Client Settings is master-detail with six sub-tabs (Bindings, Aliases, Actions, Log, Gags & Marks,
Variables, Slots & Quick), the layer filter All / character / Core, each row's layer, inline ON/OFF for labelled actions and
gags, a multi-line command editor (saved `;`-joined until 5.1's `{}` blocks) and a live syntax check that holds Save.
Slots & Quick replaces the SkillPicker popup (deleted). The window head has `SettingsWindow.head_actions` for 5.3's
"Copy / Reset Char…". Test: tests/client_settings_smoke.gd.

Not done here: the template chooser and the layer header (System, Template, Core, Character) of this ticket's first scope;
the "From" column sort by key or file; Marks (no line marks exist before the Line Engine, Track 6); the camera rows still
stand under Interface & HUD (Graphics & Camera is the Graphics page, which takes no registry rows yet).

Open questions (recommended first):
1. Camera rows (High view, Third person, Walking camera, …): (a) let a page category also draw its registry rows under
   the page and move the View group into Graphics & Camera; (b) keep them under Interface & HUD and rename the category
   back to Graphics.
2. Buttons tab (`#button`, buttons.txt) is gone from the editor, its lines move into cells once (ActionBar): (a) retire
   `#button` for `#slot` in the client language (ticket); (b) bring a Buttons list back inside Slots & Quick.

## Carried over from FEAT.411 (2026-12-21)

The user, 2026-11-29: "When user is created, when profile is clicked - there should be some proper and easy ways to select users settings profile." Acceptance to add: clicking a profile shows and changes the same choice without typing a command.

## Refresh 2026-12-22

The block is over: FEAT.575 and FEAT.577 are done. Next: the chooser for a new character and the layer shown in the Keys window.

## New lead 2026-12-22

Taken over from the session "Client" by the session "UX & UI track: finish and land" (edit machine), at the word of the user. The work is on merge/client-1222 @ cd504c9ae9, not final; 407759b05b is not to be landed. Fresh reviews per ticket run now; the full Godot run follows about 16:00.

## Tested 2026-12-22

On merge/client-1222 @ a5b0c00eb3 the touched smokes are green (line_fates, log_hookup, rule_save, fight_sounds, reactions, first_setup, client_settings, architecture, scripts_compile and 21 more; logs in <storage>/client-1222/touched). Open: the full Godot run at the word of the coordinator, a last look at the final commit, PLEASE LAND.

## Asked by the user 2026-12-22

The user asked whether the profile creation form was reworked, as a screenshot looked like the older one. Checked: main still has the form of 2026-12-13; merge/client-1222 adds only the first setup page and the choice of rules, and takes nothing out. new-profile-starter.png of 09:40 looked old because the capture tool drew the form without its window, spread over the screen and under the HUD; the tool is repaired (f5cc2bb702). Retaken with the full run.

## Confirmed by the user 2026-12-22

The user confirmed that the profile form of 2026-12-13 is the good one: "Yes, the screenshot on the left looked ok." What surprised was the place of the form (the map around it), its position and its stretch, all from the capture tool. The retaken picture must show the form in its own window, centred, with nothing of the HUD over it. This is not a verdict on the new setup page.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: first_setup_smoke, rules_choice_smoke, rule_editor_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md; the user looked at the windows and said 'Yes, land it' (relayed)
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
