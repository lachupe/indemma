---
id: "FEAT.484"
kind: "feature"
status: "open"
priority: "P2"
area: "ui/console"
renamed_from: []
owner: "unassigned"
---

# FEAT.484 — Communications reader: tells, group, say, narrate, sing, pray and the rest filtered, with short timestamps and channel switches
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

This ticket is the fourth bullet: "May be a filtered reader for communications, with short timestampt."

What exists (main 908f02a6e): the console's Comms tab (src/runtime/features/console_panel.gd, CHANNELS main, comms,
combat, group, info, log) gets every line MUME's XML marks as speech (src/runtime/session/xml_stream.gd: say, tell,
narrate, shout, yell, song, pray, emote, social), in one stream. Timestamps exist for all tabs at once (FEAT.57, the
"Timestamps" box in Log & Transcript settings), long form. GMCP Comm.Channel.Text {channel, talker, talker-type,
destination, text} is read only for the reply target (last_teller.gd) and heard calls; Comm.Channel.List is read and
unused; Comm.Channel.Enable is never sent.

MUME's channels (help communication, https://mume.org/help/communication, fetched 2026-12-03): say/' (room, IC,
language-filtered), ask and whisper (one in the room), tell/reply (private, anywhere), tell group (the group),
narrate/shout = "tales" (same side), sing = "songs" (same side, OOC), yell (an area), emote/, and socials, pray (to
the Immortals), comment, beep. `listen tales|songs|all|none` switches tales and songs on and off at the server;
`ignore <player>` blocks up to 20 players (list with bare `ignore`).

The reader: the Comms tab becomes filterable.
- A row of channel chips over it: Tells (tell, reply, ask, whisper), Group (tell group), Room (say, emote, socials),
  Tales, Songs, Yells, Prayers; each a toggle of what the tab shows (all on by default). Lines are tagged by the XML
  tag and, where GMCP Comm.Channel.Text gave one, its `channel`.
- Short timestamps always on in this tab, "21:04" muted before each line (the user: "short timestampt"),
  independent of the global Timestamps setting.
- A speaker filter: a click on a name shows only that speaker's lines (and the player's to them); click again for
  all. Enemy talkers (`talker-type` enemy) drawn in the warning colour.
- Two server switches beside the chips, sending MUME's own command on click: "Hear tales" (`listen tales`),
  "Hear songs" (`listen songs`), their state from MUME's answer. And "Ignored…" listing `ignore` (quiet read if
  MMapper's table allows it; else typed).
- A beep from a player (`beep`) plays a soft sound (no MUME text needed beyond its line).
- The Transcript stays the main surface (the user, 2026-12-03: "Probably transcript is out best friend at the
  moment"): Main keeps every line as now.

Fact and owner: a line's channel (owned by XmlStream / the line engine of ADR 0213; check `tools/facts.py who
channel`); the filter state is the console's.

MMapper must change: no for the reader (XML speech and Comm.Channel.Text already arrive). Optional: add `ignore` (bare)
and `listen` (bare, if MUME shows the state) to the quiet-command table (spec 36.7) to read the switches without
the Transcript.

Files: src/runtime/features/console_panel.gd (chips, per-tab stamp format, filter), src/runtime/session/xml_stream.gd
(channel tag on the copied line), src/runtime/session/mume_link.gd (Comm.Channel.List for captions), the Log &
Transcript settings dialog (log_settings_dialog.gd) for defaults, a console smoke.

## Acceptance

- Comms shows HH:MM before every line, and chips that hide and show each channel group without losing lines.
- A click on a speaker narrows to that conversation; the chips and the narrowing survive new lines arriving.
- "Hear tales"/"Hear songs" send `listen tales`/`listen songs` only on click.

## Validation

console_panel smoke with synthetic XML speech of each tag; quick_gate; the user's look.

## Decisions and evidence

- Channel list and switches: <storage>/mume-docs-audit/COMMANDS.md, "Communication".

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: build; check the live Comm.Channel.List for MUME's channel names first
Blockers / unverified: MUME's live channel names beyond tells, questions, songs, tales
