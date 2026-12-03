---
id: "FEAT.485"
kind: "feature"
status: "open"
priority: "P2"
area: "ui/console"
renamed_from: []
owner: "unassigned"
blocked_on: "user"
---

# FEAT.485 — Timestamps on a key in the Transcript and the Log
## Goal and scope

The user, 2026-12-03 (exact words, the whole request):
> Launch an agent to dig up, check and implement:
> * gmcp group support, grouping support in general (X raises hand -> group him via showing gup button or quick action)
> * someone says and tells "resc" or 'rescue" -> button, or quick action to try "rescue X"
> * news reader, board reader, help files reader -> all about the same, long texts with pager. Plus some interface to select what to read, examine the board or news files. There are a few boards, news and justice at least.
> * May be a filtered reader for communications, with short timestampt.
> * timestampt on keypress in transcript and log
>
> Read the whole mume docs, see if i am missing something!
> Check all commands and what the user can do!

The study behind this ticket: `<storage>/mume-docs-audit/` (COMMANDS.md, GMCP.md, GAPS.md), from MUME's help pages
fetched 2026-12-03 (https://mume.org/help/<topic>, pages generated 2026-11-30) and the community logs in
`keep/mume-logs/elvenrunes`.

This ticket is the fifth bullet: "timestampt on keypress in transcript and log".

What exists: every line keeps its arrival time and shows it while the "Timestamps" setting is on (FEAT.57;
src/runtime/features/console_panel.gd `timestamps`, `stamped()`; the box in Log & Transcript settings,
src/runtime/hud/log_settings_dialog.gd). It applies to the Transcript tabs and the Log alike. There is no key for it.

Proposal (likely meaning first): **while a key is held, every visible line of the Transcript and the Log shows its
time; let go and they hide** (like a chat app's hover time, no setting to visit). Default key: Alt held
(rebindable in Keys and aliases as `timestamps.hold`), and a second action `timestamps.toggle` (no default key)
that flips the setting for those who want them on for a while. Short form "21:04:17" on hold.

Fact and owner: the console's `timestamps` (one owner: ConsolePanel.set_view_setting()); the hold is a view
state over it, not a second setting.

MMapper must change: no.

Files: src/runtime/features/console_panel.gd (a held state that re-renders stamped lines), 
src/runtime/hud/input_bindings.gd (the two actions, defaults), data/profiles/default/bindings.txt, the in-game
help text (src/runtime/app/input_controller.gd help_text()), a console smoke.

## Answer 2026-12-03

The user (exact words): "timestamp of the line in transcript of log outputs. press a key and timestamps blend in on the left
side, release they are gone. Or tick a box in the settings. to show always"
So: holding a key fades each line's time in at the left of the Transcript and the Log, and releasing it fades them out
(a press/release binding, FEAT.478); the existing setting, a tick box, shows them always.

## Acceptance

- (Per the answer.) With the recommended one: holding the key shows times on all shown lines at once, letting go
  hides them, and the setting's own value is unchanged.

## Validation

console smoke (hold and release); quick_gate; the user's look.

## Decisions and evidence

- FEAT.57 built the stored arrival time and the setting; FEAT.472 is about timestamps in the debug log file, not
  this.

## Answer 2026-12-03 (Fable's question)

The user: "use alt, hopefuly wont conflict." Alt held shows the timestamps together with the key hints.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: the user's answer, then build (small)
Blockers / unverified: the question above
