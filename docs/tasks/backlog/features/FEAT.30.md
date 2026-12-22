---
id: "FEAT.30"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.30"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.30 — Info window: quiet info on opening, Refresh, ability sets, new layout
## Goal and scope

The user (2026-10-14): "The 'info' dialog should execute info on opening, not just present known info and propose
info and score buttons. Also I do not like the layout. Stats should be up there, effects down below. I guess keep
main logic of the info command output, but maybe make it look a bit better."

The "info" dialog is the character sheet (TODO 10.4), opened by the system bar's **Info** button
(`src/runtime/hud/system_buttons.gd:23`, `["Info", &"character.sheet"]`), P / Shift+P (`src/runtime/hud/key_map.gd:95`) or
Game > Character sheet.

- `src/runtime/hud/character_sheet.gd`: the feature. `open()` (~line 95) only shows the sheet: "Opening it sends nothing: it
  shows what the last replies said, each part with a dot for how fresh that is." `ask()` (~line 145) sends a
  button's command echoed through `ctx.commands.send_command(command, true)`.
- `src/runtime/hud/character_sheet_window.gd`: the window. Two columns (`_init`, ~lines 98-108). Left: Who, Pools,
  Fight [Stat], Progress, Purse, Person [Info]. Right: Abilities [Info][Score], Languages and skills [Change language],
  Effects, Wounds, Burden [Info]. Freshness dots per part, a dots legend line, a status line.
- `src/runtime/session/char_sheet.gd`: the data (CharSheet) the window draws, filled from MMapper's packages of the replies.

Wanted:

1. Opening the window asks MUME for `info` (and, as the window draws them, whatever else is needed: `score`/`stat`
   are candidates; confirm with the user rather than inventing more) once per opening.
2. Layout: the stats (abilities, the fight figures, pools) up top; effects (and wounds) down below. Keep the info
   command's content and logic; make it look better.

Not spam: the command goes once per open, never while the window stays open or on its 1 s redraw (`_process`), and
not again on a quick close/reopen while a reply is still fresh (the inventory's pattern:
`src/runtime/hud/inventory.gd` `request_fresh()` / `may_ask()` / `stale()` around lines 556-598, with `ASK_GAP_MS` and
`STALE_MS`). Send it as a client read, not as a typed command: `QuietRead` (`src/runtime/session/quiet_read.gd`, wired in
`src/runtime/app/session_controller.gd:183-189`) sends MMapper.Input.Quiet where MMapper supports it (reply kept out of the
terminal, one request out at a time, a duplicate request dropped), only while this client drives and no trade runs;
it is how CharLevelRequest's `info MMXP` and KnownSkills' `prac` are asked. Check that MMapper lets `info` through
as a quiet read (it refuses non-read commands as `not allowed`); otherwise use the inventory's throttled
unechoed send.

### Merged 2026-10-16 (the user: "Join all info panel tickets and do them")

This is now the one ticket for the Info window. It takes over:

- 10.4's open points (superseded): the look beyond "ugly first"; height, weight, perception, alignment, welcome and
  the alertness' source have no place yet; the two head lines (Who, Progress) do not move their parts' dots; the
  doubt rules (`mark_stale()`) are unchecked live; the sheet and the inventory overlap.
- 6.1's `info`/`whois` bullet: sex, hometown (welcome) and class label (subclass) from the Info sheet.
- The wrapped-line bug is its own fix, FIX.219 (MMapper), and lands first.

Decided with the user (2026-10-16):

1. Opening the window sends one quiet `info` (QuietRead) per opening; nothing else is sent by itself.
2. The Stat, Info and Score buttons give way to one quiet **Refresh** (`info`).
3. Three ability sets, each with its own button, sent quietly, each filling a column beside the current abilities
   (a dash until fetched, with a freshness dot): unmodified `%b`, unaffected `%G`, reference `%B`
   (https://mume.org/help/abilities). MMapper reads the replies (tagged like `info MMXP`, e.g. `info MMAB %b`) and
   publishes them; the client does not parse MUME text. Live replies (user's paste, 2026-10-16), one line each:

       info %b -> Str:18 Int:14 Wis:11 Dex:15 Con:18 Wil:11 Per:10
       info %B -> Str:18 Int:14 Wis:11 Dex:15 Con:18 Wil:11 Per:10
       info %G -> Str:16 Int:14 Wis:15 Dex:10 Con:16 Wil:11 Per:6

4. The Person part shows every head field, one short line each: sex, race, height, weight, perception,
   alertness (with its source), alignment, welcome (wrapping inside the panel), war.
5. One dialog at a time: opening the sheet closes the inventory and the other way round. Wanted, not yet a hard
   rule for every dialog.

## Acceptance

- Each opening while connected and driving sends one quiet `info`; keeping it open and its redraws send nothing more; offline/observing it sends nothing and
  says so in the status line, as the buttons do now.
- The parts redraw when MMapper's package of the reply arrives; the dots turn green.
- Layout: stats on top (abilities and fight figures together), effects/wounds at the bottom; all current info
  content still shown; one Refresh button instead of Stat/Info/Score.
- Three ability-set buttons fill unmodified, unaffected and reference columns from MMapper packages.
- Person shows the head fields of decision 4; opening the sheet closes the inventory and vice versa.
- No new play tooltips; small restrained text; keys unchanged.

## Validation

- Extend the character sheet's smoke (the feature records `sent`): open twice and keep open several seconds; assert
  one `info` request; offline asserts none.
- `tools/quick_gate.sh <character sheet smoke> hud_smoke` (whichever cover the window).
- A screenshot of the new layout only if the user asks for one; live check by the user.

## Decisions and evidence

- Filed 2026-10-14 from the user's request; no code changed. Related: 10.4 (the character sheet), 11.7 (stat, score).

## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: mume3d claude/info-sheet (records abb4b39bd, client 3c93e722e); the mapper db/info-sheet e5c546f6
Implemented: every opening sends one quiet `info` (QuietRead, AutoCommands.SOURCE_CHARACTER_SHEET; refused out
of the game with "Not asked" in the status line); one Refresh replaces Stat/Info/Score; Unmodified, Unaffected and
Reference buttons send `info MMAB <set> %b|%G|%B` quietly and fill a grid beside the current abilities, each column
with its dot (MMapper.Char.Abilities, CharSheet.ability_set()); layout: abilities and fight / pools, progress,
purse on top, who, person / skills, burden in the middle, effects and wounds at the bottom; Person shows sex, race,
age, height, weight, senses, alertness (with its source), alignment, welcome, war; the sheet and the inventory
close each other (group `one_dialog`). Contexts.session.quiet carries the session's QuietRead. Spec: new
MMapper.Char.Abilities section, `char.abilities` hidden kind.
Validation: tools/quick_gate.sh character_sheet_smoke char_sheet_info_smoke PASSED (character_sheet_smoke 93
checks; compile, architecture, overlay_source). MMapper tests as in FIX.219.
Next action: integrator lands both branches together; the user looks at the window live
Blockers / unverified: live look and layout (no screenshot taken); the quiet `info MMAB` lines through a real
MMapper build; inventory.gd touched in open()/_init() only (claude/fix-inventory-dialog also edits that file)
Proposed TODO / changelog text: FEAT.30 the Info window asks MUME quietly for info when opened, has one Refresh,
shows the unmodified, unaffected and reference abilities on request, puts stats on top and effects below, and
closes the inventory (and the other way round). Needs MMapper db/info-sheet. Unverified live.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
