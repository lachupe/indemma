---
id: "FEAT.9"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.9"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1108-1113"
closed: "2026-11-02"
---

# FEAT.9 Discovery options: a settings section with dependent checkboxes

## Current triage

Discovery dependent-checkbox options not implemented; user answers needed for scope/defaults.

Evidence: ["TODO.md:1108 (live snapshot 2026-10-12)"]

## Decisions, 2026-10-17 (the user, feature discussion): build it

"Yes, please, add options and also in create profile menu. Also add options for importing setting from other profile
or using default ones (almost empty) or using my profile."

1. A Discovery section, per profile/character: a new **Discovery** tab of FEAT.59's Settings window, and the same
   section in the create-profile dialog. The master switch is Discovery mode (today's per-character switch, also kept
   in the minimap's Map menu); the dependent checkboxes are greyed out while it is off:
   - Show deathtraps anyway: **on**. Death posts (FEAT.11) at deadly exits of rooms you have entered, before the
     deathtrap is known.
   - Minimap: **discovered rooms** by default, as a choice of three: off (no minimap, purist), discovered rooms (on),
     everything (the "total non-purist mode": the whole map, **off by default**). Everything is a deliberate, user-chosen
     exception to "Discovery hides every trace of an unentered room".
   - Secrets in room info early: **off**. Hidden exits and doors listed before they are found (today's "hidden doors
     only once found" switch, inverted, moves here).
   - Exit signs before learning: **off**. FEAT.11's road signs (one-way, climb, no-ride) before that exit was used.
2. Creating a profile starts from a choice: **Defaults** (the shipped, almost empty set), **My profile** (the user's
   Core profile), or **Another profile** (picked from a list). What is copied is shown as groups, all ticked, each
   uncheckable: aliases, bindings, variables, action bar cells, Discovery options (and other per-profile settings).
3. Log, Gag and Highlight rules are **global for the user**, not per profile: never copied, never offered as a group
   (check that they are stored client-wide today; move them if not).

## Handoff, 2026-10-17 (branch feat9-discovery-options-2026-10-17)

Built as decided. What stands:

- **Settings › Discovery** (a seventh tab, after Interface): Discovery mode (the master switch, still also Minimap ›
  Map › Discovery mode) and, greyed while it is off (check boxes and the minimap's drop-down alike): Show deathtraps
  anyway (on), Minimap (Off / Discovered rooms, the default / Everything), Secrets in room info early (off), Exit
  signs before learning (off). Rows registered in `MainMenu.build_discovery_entries()`; ids `discovery.mode`,
  `discovery.deathtraps`, `discovery.minimap.{off,discovered,everything}`, `discovery.secrets_early`,
  `discovery.signs_early`. SettingsWindow now greys a drop-down whose choices are greyed.
- **Stored per profile** in `prefs.discovery` (`src/runtime/profile/discovery_options.gd`, `DiscoveryOptions`: defaults,
  `of()`, `store_in()`); the mode stays the profile's `mode`. The old Map-menu switch "In Discovery mode: hidden
  doors only once found" (`prefs.found_doors_only`) is gone; a profile that had it off reads as Secrets early on,
  and the key is dropped on the next save.
- **API for FEAT.11** on `DiscoveryController` (`explorer.discovery`): `show_deathtraps()`, `exit_signs_early()`,
  `secrets_early()`, `minimap_mode()` (each answers for what is shown now: all yes / "everything" with the mode off),
  plus `options()`, `set_option(key, value)`, `toggle_option(key)`, `apply_options()`. Nothing reads
  `show_deathtraps()`/`exit_signs_early()` yet; FEAT.11's death posts and signs are to.
- **Minimap**: Everything sets `Minimap.show_all` (every room drawn, entered or not; unfound secret doors still drawn
  as walls); Off hides the minimap (and its compass) while Discovery mode is on. With the mode off the whole map, as
  before.
- **Create-profile dialog** (`ProfileScreen`): the Map drop-down is replaced by the same Discovery section
  (`src/runtime/hud/discovery_section.gd`), also in the edit view. "Start from": Defaults (nothing copied), My profile, or
  Another profile (picked from a list). Groups shown ticked and uncheckable: Aliases, Bindings, Variables, Action bar
  cells, Discovery options, Other settings; Another profile also offers Map knowledge (unticked: progress, not a
  setting). Ticking/unticking Discovery options refills the section from the source or the defaults.
  - Rules groups copy the user folder's files (`aliases/bindings/vars/buttons-<char>.txt`) from the source
    character's (My profile: the Core's `aliases.txt` etc.) to the new character's; a file the character already has
    is kept, the Core is never written (`ProfileScreen.copy_rules()`). Bindings also take `keys.json` beside the
    profile. Action bar cells take the profile's `slots` record, rekeyed to the new character.
  - Other settings: the other preferences, `friends`, `group_frames`, `wimpy_share` (`ProfileStore.copy_groups()`).
    Observed data (`xp_floors`, `durations`, `observed`) is not copied. `ProfileStore.import_from()` is replaced.
- **Log, Gag and Highlight rules**: checked, already client-wide (gags.txt, highlights.txt, gags-state.json in the
  user folder; the Log's rules in MMapper). Nothing moved; they are never a group and never copied (the test checks).

Choice made here (open for the user): **My profile** takes the rules groups from the Core profile, and the
per-profile groups (action bar cells, Discovery options, other settings, keys.json) from the profile played now,
else the one played last, since the Core holds no such settings; the dialog says which in one dim line. Copying the
Core's rules into the character's own files freezes them against later Core edits (the Core still applies under
every character either way).

Validation: tests/discovery_options_smoke.gd and tests/profile_creation_smoke.gd (new, fast tier); menu_smoke,
settings_window_smoke, account_profiles_smoke, discovery_smoke (map), found_doors_smoke updated and green;
`tools/quick_gate.sh` run on the branch. Not checked: anything on screen (no window opened) -- the tab's and the
dialog's look and fit at 540 px, and the minimap Off/Everything in live play.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1108–1113

- **FEAT.9 Discovery options: a settings section with dependent checkboxes** (F M · U M · I M · C M) *the user,
  2026-10-07, refine*: "there is definitely a section of 'Discovery mode' and then dependant checkboxes like 'show
  deathtraps anyway' and may be 'show minimap', 'show secrets in room info before learning' - stuff like that. Don't
  know what else might be useful." "RPG" was the user's working name for the settings section. Nothing is built.
  **Open questions:** the section's name and place in the profile; the list of checkboxes (the three named; what
  else); each one's default; whether "show deathtraps anyway" also shows a deathtrap's sign in a room not yet entered.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
