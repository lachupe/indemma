---
id: "FIX.213"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.213"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.213 — The collector's own looks: one (auto) line in the Log, their replies out of the Log and popups
## Goal and scope

The user, 2026-10-15: "Background looks should not show up in log or popups. I'd like to know they are running
though. Maybe add a line in the log — examining X. Sometimes these extra commands might be deadly."

Background looks are the commands the client sends to MUME by itself. Their replies must not reach the Log tab (the
compact view while MMapper ranks lines) or the screen messages (Log.Line route "screen"), and must never bring up
the examine card (FEAT.33). Each such command instead writes one short muted line in the Log when it goes. Related:
FEAT.33 (the examine card; its "not capture mode" reading), FIX.189 (the "X is using:" block in the Log),
docs/collector.md.

Second round (2026-10-15, branch fix/auto-lines). The user, on the first "(auto)" line: "Maybe we need to specify
which automation exactly caused the command (shop dialog, inventory, capture)", and the open question "should quiet
reads and inventory listings also write an (auto) line" read as yes: every command the client sends by itself writes
one muted Log line naming its source. Then: "Maybe this log belongs to a special 'filter me out' option later":
the lines are tagged for a filter; the filter itself is FEAT.36.

## Acceptance

- A collector look writes one line in the Log tab when it is sent, muted grey: `· examining the hardened ranger
  (auto)`, `· looking north (auto)`, `· examining a wooden chest (auto)`.
- None of the MMapper.Log.Lines of its reply is kept (not in the Log tab, not in ImportantLog's ring, so not on the
  screen either), whether they come after the prompt (MMapper's batch) or before it (a window flushed after 250 ms).
  A line of the world's in the same moment (someone arriving, a rooster crowing) stays.
- The examine card does not come up for it.
- A look the player types (`exa ranger`) shows its reply in the Log and brings up the card as before.
- Main, the full transcript, is unchanged: the echo `> examine ranger` and the reply stay there.
- Second round: every command of the inventory below writes `· <command or words> (auto: <source>)`, the source in
  plain words: `· examining the hardened ranger (auto: collector)`, `· inventory (auto: inventory window)`,
  `· list (auto: shop window)`, `· stat (auto: character sheet)`, `· info MMXP (auto: level check)`,
  `· prac (auto: skills)`, `· list (auto: character select)`. A command typed, or one a button or menu verb was
  pressed for, writes none.
- The same line from the same source within 60 s is written once; the next one after the minute carries the count
  (`· inventory ×6 (auto: inventory window)`).
- Each line has a Log entry of its own tagged `auto` and `auto:<source>` (spaces as dashes), `local`, no rule.

## Validation

`tests/quiet_looks_smoke.gd` (new, 27 checks: world scene, fake link, the user's capture of 2026-10-14 23:27:59,
`examine ranger`). Gate: `tools/quick_gate.sh quiet_looks_smoke examine_popup_smoke important_log_smoke
log_hookup_smoke collector_smoke hud_smoke`. Live: online, see Handoff. Second round: the same smoke, 49 checks (every other sender
through its own path: level check, skills, character sheet, inventory window poll and reads, shop, guild and
trophies windows, log off dialog, character select at the rented menu; coalescing with a test clock; a typed
`inventory` and Refresh skills write none), gated with the senders' smokes (see Handoff).

## Decisions and evidence

### Inventory: every command the client sends to MUME by itself (2026-10-15, origin/main 82ed0e2cd)

Automatic (no keystroke or click of the player's for that line):

| Where | What it sends | When | Reply shown today |
|---|---|---|---|
| `src/runtime/features/collector.gd:320` (`Collector.ask()`, through `SessionController.send_to_mume()`, echoed) | `examine <n.word>` at each creature without a description (players never), `look <dir>` along each exit of Room.Info (hidden exits never), `examine <word>` at each object of MMapper.Room.Contents (up to 3 words tried), then `examine <word>` at each carried/worn item | while the collector is on and this client drives; the room quiet 1.5 s, 1.5 s between looks, 2 s after the player's own command, never while anyone fights, asleep, echo off, pager open, a trade runs or the player is typing; one at a time, each target once a session | Main and, before this fix, the Log (MMapper ranks an unknown line 2) |
| `src/runtime/session/known_skills.gd:235` through `QuietRead` (`src/runtime/session/quiet_read.gd:104`) | `prac` | once a session after the first room in the game (and when the player asks, "Refresh skills") | hidden by MMapper (MMapper.Input.Quiet); with an older MMapper typed without echo and printed |
| `src/runtime/session/char_stat_request.gd:56` through `QuietRead` | `stat` | once a session, after the first room | as `prac` |
| `src/runtime/session/char_level_request.gd:89` through `QuietRead` | `info MMXP %l %x %X %t %T` | on entering the game, at a level-up, and after an experience change at most every 45 s, never while fighting | hidden by MMapper whatever asked (spec 36.3) |
| `src/runtime/hud/inventory.gd:458, 469, 566, 572, 581, 638, 858` (`dispatch()`, not echoed) | `inventory`, `equipment`, `look`/`examine` (the room), `look in`/`examine <container>` | only while the Inventory window is open: when a listing is stale (5 s), a 10 s poll of the inventory, the refresh after a drag, after an item is received | Main; the Log ranks the player's own listings and the room display 0, so they are not in it |

Second round, re-checked on origin/main 0a57ccc65: the table above is complete for what it lists, and these are
automatic too (each now writes its line):

| Where | What goes to MUME | When | Log line |
|---|---|---|---|
| `src/runtime/hud/trade_windows.gd` `open_shop()` (MMapper.Trade.Request `shop.list`) | `list` | as the shop window opens (Trade on a keeper's card or the room menu) | `· list (auto: shop window)` |
| `src/runtime/hud/trade_windows.gd` `open_guild()` (`guild.list`) | `prac` | as the guild window opens | `· prac (auto: guild window)` |
| `src/runtime/hud/trade_windows.gd` `open_trophies()` (`char.trophies`) | `trop` | as Character > Trophies opens with none listed | `· trop (auto: trophies window)` |
| `src/runtime/hud/thing_card.gd` `price_on_click()` (`inn.offer`) | `offer` | a left click on an innkeeper (not on Price), once a visit | `· offer (auto: innkeeper card)` |
| `src/runtime/app/log_off_controller.gd` `open()` (`inn.offer`) | `offer` | Character > Log off… at an inn, no offer known | `· offer (auto: log off dialog)` |
| `src/runtime/hud/account_screen.gd` `ask_list()` | `list` | at MUME's account menu (after login, after a rent or quit, FIX.145), and Game > Characters… | `· list (auto: character select)` |
| `src/runtime/hud/account_screen.gd` `answer_page()` | Return | each new page of the list MUME's pager holds (FIX.25) | `· Return (the next page) (auto: character select)` |
| `src/runtime/hud/account_screen.gd` `send_line()`, `send_waiting()` | `q` | MUME's pager waits when the player clicks Refresh, a sort, Play, Info or Create: left first | `· q (leaving the pager) (auto: character select)` |
| `src/runtime/hud/inventory.gd` `look_in()` from `inventory_window.gd` `refresh()` | `look in <c>` / `examine <c>` (echoed) | a container tab opened with nothing listed | `· look in backpack (auto: inventory window)` |

The other rows above: the collector `(auto: collector)`; `prac` once a session `(auto: skills)`; `stat`
`(auto: character sheet)`; `info MMXP ...` `(auto: level check)`, said as `info MMXP`; the Inventory window's
`inventory`, `equipment`, `look`/`examine` (the room), `look in`/`examine <container>` (stale, poll, recovery,
a gift) `(auto: inventory window)`. The shop's `shop.pieces` (a stock row opened) is refused `unsupported` by
MMapper v1 and sends nothing; once MMapper runs it, it is automatic too (the row's opening is not a click for it).

Where the line is drawn: a command is the player's when the player's keystroke or click was for that very command
(typed; a movement key; a menu verb; Buy, Sell, Practise, Offer, Rent, Mend; Look in; the trophies' Refresh; the
character select's Refresh, More, Stop, sorts, Play, Info, Create; Refresh skills; a click on OB/DB/PB, which sends
`stat`; a route of steps from one click on a room, the steps being what was asked for). It is automation when the
client chose to send it: a window's read as it opens (the shop's `list` after Trade: Trade opens a window, the list
is the window's), a timer or poll (the Inventory window's 10 s poll, the level check), a refresh after a change
(after a drag, a gift), a read on entering the game or a menu, a pager answered or left on the player's behalf, a
look the collector chose. The shop's typed filter and its filter chips send `list <filter>` at the player's word:
not automatic.

Sent by the player's own act, so not background (listed for completeness): the movement keys and exit clicks
(`src/runtime/app/navigator.gd:121, 387`, `src/runtime/app/map_explorer.gd:693, 720`), the fight keys (`src/runtime/app/input_controller.gd:136-316`:
flee, escape, bash, attack), the bars and menus (`src/runtime/hud/thing_card.gd:289-309`, `src/runtime/features/container_view.gd:779`,
`src/runtime/hud/character_sheet.gd:149`, group frames, order bar, target bar, mode badges, action buttons), Quit
(`src/runtime/app/log_off_controller.gd:122`), MMapper's trade operations the windows ask for (`src/runtime/hud/trade_windows.gd:138, 152`,
`src/runtime/hud/thing_card.gd:424, 459`), and the command line (`SessionController.run_line()`). The zone scout sends nothing.

### How replies reached the Log, and the fix

MMapper keeps sending every line on MMapper.Terminal.Output (Main) and ranks it for MMapper.Log.Line (spec 37), batched
per prompt window and flushed at the prompt: in the capture `examine ranger` (23:27:59) the four Log.Lines of the
description come right after the prompt, at priority 2 (no rule knows them). MMapper does not know which command a
line answers, and the client sends its looks as ordinary input, so the cut is the client's, keyed to its own command:

- `src/session/auto_looks.gd` (AutoLooks, new): `Collector.asked(target, command)` (new signal, emitted when a look
  went) writes the line through `ConsolePanel.write_log_note()` (new: a Log-tab line with an empty entry, so a right
  click opens no rule) and remembers the command. `swallows(entry)` is asked by `ImportantLog.add_line()` (new
  `swallow` hook) of every Line: a Line whose plain text is a line of that look's reply is not kept. While the reply
  comes it is compared with the capture's text so far (`ExamineCapture.recording()`, new; lines of someone
  arriving or leaving are not taken); after `replied` with the tidied reply, for 3 s. Each line is taken once.
- `Collector.describe(target)`: "looking north"; "examining the hardened ranger" (a creature's Room.Chars name, an
  article made "the", a proper name alone); an object's MMapper name or the subject of its room line; an item's name.
  The gatherers now put `label` on their targets.
- The examine card already skipped them (only `send_examine()` of the player's own examine reaches it); the smoke
  now checks it with the collector's real look.

MMapper does not need to cooperate. A possible later step there (proposal, not needed now): send the collector's
looks as MMapper.Input.Quiet (spec 36.7 allows `look` and `examine` with arguments), which hides the reply from the
terminal and the Log and gives it back whole; the client would then read the reply from MMapper.Input.Reply instead of
ExamineCapture, and Main would lose it too. Not done: `look` that prints a room is refused there, and the whole
collector would change path.

### The (auto: source) lines (second round)

- `src/runtime/session/auto_commands.gd` (AutoLooks renamed AutoCommands, file renamed with its .uid): `note(said, source)`
  is the one call; the SOURCE_* constants hold the labels. Reached as `Contexts.Commands.note_auto(said, source)`
  by features (collector, inventory, trade windows, thing card), `QuietRead.ask(text, on_reply, source, said)` for
  the quiet reads (a request with no source, the player's Refresh skills, writes none), `AccountScreen.note`, and
  `session_controller.auto_commands` (log off). The collector's reply-swallowing is unchanged
  (`expect_reply()` on `Collector.asked`, `swallows()`); the quiet reads' replies are MMapper's to hide.
- Coalescing, chosen: per (source, line), the first is written; repeats within COALESCE_MS (60 s) of the last
  written one are only counted; the next after that is written with `×N`, N the commands sent since the line before
  it, this one included. So the Inventory poll (10 s) writes a line a minute, `· inventory ×6 (auto: inventory
  window)`, and the level check at most one a minute. A different command of the same source is its own line. A
  last burst within the minute with nothing after it stays uncounted in the Log (it is in Main where echoed).
- Filter tag: `ConsolePanel.write_log_note(text, color, entry)` keeps `AutoCommands.entry()` beside the line in
  `log_entries`: `{local: true, route: "log", source, tags: ["auto", "auto:<source-with-dashes>"]}`; a right click
  on a `local` entry opens no rule. FEAT.36 records the filter and the question of where its toggle goes.

### Danger, and switching it off

- MUME's help says look and examine only show something; nothing found in docs/ or the captures says a creature
  attacks when examined (the 2026-10-11 capture's rooster, "He looks at you with glaring eyes", is its description).
  What makes them risky: (1) the collector examines a creature 1.5 s after it arrives and stops only once a fight has
  begun, so it will examine an aggressive creature that is about to attack; the look itself is not the danger, but it
  is a line between the player's commands; (2) a look goes out 2 s or more after the player's last command; MUME answers in
  order, so a command typed just after it is answered after the look's reply (one round trip, about 0.2 s); (3) the
  spec (36.7) notes that a character looked at may be told so; the collector never looks at players; (4) MUME's rules
  forbid "automatic scripts which respond to things said or perceived" (`rules robots`, quoted in docs/action-rules.md
  with the armed action notes); the collector reacts to what the room shows, which is why scouting switches it off
  (`SessionController.scouting()`).
- The off switch exists: Developer > Collect descriptions (`src/runtime/app/main_menu.gd:173`), `collect off` on the command
  line, kept in `user://map-loader.json` as `"collect"`; on by default for a real run. No new control was added.
- (Answered 2026-10-15: yes, every automatic command writes its line, with its source; see the second round.)
  Questions for the user: should the quiet reads (`prac`, `stat`, `info MMXP` every <= 45 s after experience
  changes) and the Inventory window's own listings also write an (auto) line? They read only the character's own
  state and their replies are already out of the Log (hidden by MMapper, or ranked 0), so they write none now; a line
  for `info MMXP` would come often. Should the collector stay on by default, given (1) and (4)?

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: mume3d fix/auto-lines (see the report's SHA); first round fix/quiet-looks, landed 0a57ccc65
Implemented: second round: every automatic command (the inventory above) writes `· <command> (auto: <source>)`
in the Log, tagged `auto`/`auto:<source>` for FEAT.36's filter; identical repeats of a source coalesced per minute
with a count. First round unchanged: the collector's replies kept out of the Log and popups.
Validation: `tests/quiet_looks_smoke.gd` 49 checks ok (10 sources through their own paths, coalescing, a typed
`inventory` and Refresh skills write none). Quick gate: see the branch report.
Next action: the user checks live, online: open the Inventory window and wait a minute (`· inventory (auto: inventory
window)`, then `· inventory ×6 ...`); Trade with a shopkeeper (`· list (auto: shop window)`); enter the game
(`· info MMXP (auto: level check)`, `· prac (auto: skills)`, `· stat (auto: character sheet)`); rent and see
`· list (auto: character select)`; the collector on (Developer > Collect descriptions): `· examining the <creature>
(auto: collector)` and not its description, as before. Type `inventory`: no (auto) line.
Blockers / unverified: the innkeeper card's `offer` line is not covered by the smoke (same call as the others);
live timing; whether ×N per minute is the wanted density (alternative: one line per source per minute without the
command). FIRST ROUND notes below still stand.

First round (2026-10-15, fix/quiet-looks):

Updated: 2026-10-15
Commit: mume3d fix/quiet-looks (see the report's SHA)
Implemented: (auto) line per collector look in the Log; its reply's Log.Lines not kept (Log tab and screen); the
card's skip verified.
Validation: `tests/quiet_looks_smoke.gd` 27 checks ok; quick gate (see the branch report).
Next action: the user checks live, online with the collector on (Developer > Collect descriptions ticked): walk into
a room with a creature the database has no description of (a ranger on the Great East Road, a townsman in Bree): the
Log shows `· examining the <creature> (auto)` and not its description; Main (Ctrl+T) still has `> examine ...` and
the reply; no card comes up. Then type `exa <creature>`: its reply in the Log and the card, as before. An exit look:
`· looking north (auto)` with nothing after it.
Blockers / unverified: live timing of Log.Lines against the prompt (only the capture's order is tested); with an
MMapper without the Log (`log` 0) the compact view is Main and shows everything, as before. The questions above.
Proposed TODO / changelog text: FIX.213 the collector's own looks no longer fill the Log: each writes one grey line,
"· examining the hardened ranger (auto)", and its reply stays in the full transcript only.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
