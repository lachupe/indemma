---
id: "FEAT.484"
kind: "feature"
status: "done"
priority: "P2"
area: "ui/console"
renamed_from: []
owner: "unassigned"
landed: "9f12c40c15ba 2026-12-19"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

Updated: 2026-12-19 CET
Commit: slice 1 feat/419-484-comms-1219 @ 1e7c2ac113 (accepted by the coordinator); slice 2 feat/484-comms-chips-1219 @
7a342c21bd (stacked on slice 1: they land together or slice 2 not at all)
Implemented: slice 1: the speaker filter keeps the player's own tells and asks to that speaker (GMCP `destination`, else the
echoed `You tell X '...'`); the switches send `listen tales` / `listen songs` (MUME's help, keep/mume-help/listen.txt).
Slice 2 (the user, 2026-12-19: "On/off chips"): the tabs became on/off chips, several channels at once. "All" stays as a
chip shortcut that turns every channel on (the worker's call: it gives back the full stream in one click and never hides
everything). CommsFeed owns the shown set (`show_command`: CHANNEL flips, `all`, `only CHANNEL`); each chip click runs
`#comms CHANNEL` through the command runner (FEAT.548: any chip can be bound to a key; bare `#comms` toggles the window);
the set is kept per character (Settings section `comms_channels`, CHARACTER scope) and survives a session reset. The quick
reply goes to the one channel shown, else a tell back to the narrowed teller, else a say. FIX.1268's group lines and the
speaker filter work under any chip set. Facts row `hud.comms_channels_shown`.
Validation: wave4_text_core_smoke (chips rule, filter within chips, kept set), log_hookup_smoke (`#comms` run as a binding in
the game, chip clicks, All), wave4_dialogs_smoke (replies and drafts); quick_gate plain on the test machine 5 of 5 PASSED,
handover_check ok.
Next action: landing; the user's look.
Blockers / unverified: not seen live; the switch state and the beep sound wait for MUME's reply lines (FEAT.678).

## Finding: how emotes are marked (2026-12-05)

Answer: MUME does mark them. In XML mode the `emote` command's output arrives in an `<emote>` element, and a social in a
`<social>` element. GMCP has no emote channel as far as its page says. The user's doubt ("I am not sure emote command has
any designation in xml or gmcp") is settled for XML, open for GMCP.

1. XML. MUME's XML help page lists, under communication: `social` ("a social message"), `emote` ("the `emote` command"),
   `narrate`, `pray`, `say`, `shout`, `song`, `tell`, `yell` (https://mume.org/help/xml, fetched 2026-12-05; the page
   gives no more than that one line per tag). MMapper's tag vocabulary has both: EMOTE wire `emote` and SOCIAL wire
   `social`, category communication (MMapper src/frontend/protocol_vocab.json:1290-1298). MMapper's parser reads only
   SOCIAL (src/parser/mumexmlparser.cpp:563-567: "The socials and emotes of others, which MUME marks"), and turns
   it into MMapper.Room.Social; it passes `<emote>` on as a generic element. Indemma's XmlStream already routes `emote`
   with the other speech tags to `speech_heard` (src/runtime/session/xml_stream.gd:29) and the spec lists `<emote>` in
   the covered-line table (docs/specs/mmapper_frontend_protocol_spec.md:4428, :4597).
   UNCONFIRMED: no raw capture with `<emote>` exists in mume3d-knowledge (grep for the literal `<emote`, 2026-12-05: no
   hit), so the exact wrapping is unseen: whether the element holds the whole line, includes the player's own emote
   (its echo), and whether a wrapped long emote is covered on each line (a tell is, spec :4428). One capture settles it:
   `emote tests a mark` in a quiet room, and one from a second character or a friend, with the raw stream.

2. GMCP. Comm.Channel.Text {channel, talker ("you" when sent), destination (sent only), talker-type (npc, ally,
   neutral, enemy; optional), text (may hold ANSI)}; Comm.Channel.List {name, caption, command}, Comm.Channel.Enable
   (client sends a channel name, example "tales") (https://mume.org/help/gmcp_comm.channel, fetched 2026-12-05).
   Names given as examples, not a full list: tells, questions, songs, tales. The page mentions no emote, social or say.
   The module list on https://mume.org/help/gmcp says only "communication channels". It looks like global and private
   channels only (the same set `listen` toggles: tales and songs). UNCONFIRMED: whether an emote ever comes as a
   Comm.Channel.Text; the live Comm.Channel.List is not captured yet (see Next action). Do not rely on GMCP for emotes.

3. Language. `emote` output "is not influenced by the comprehension level of the language that is being used"
   (https://mume.org/help/emote, fetched 2026-12-05), which is why players emote speech. Said that way, the text is
   delivered in `<emote>`, not `<say>`. So an emote that is a disguised say ("X says : ...", the community's `sa` alias,
   data/ui/group_calls.json:7,13-15, heard by everyone in the room, enemies included) is correctly an emote by tag;
   the reader can show it as such, and could give it a "speech" look when the body matches `says`, but the tag is the
   truth.

4. Socials versus free emotes. Different tags: `<social>` for the canned ones (smile, nod, raise), `<emote>` for the free
   `emote`/`,` command (https://mume.org/help/xml; https://mume.org/help/emote: free text vs "a collection of canned
   emotes"). Indemma reads socials by the `<social>` tag through MMapper (MMapper.Room.Social, social_feed.gd:1-8).
   UNCONFIRMED: whether MUME wraps the actor's own social in `<social>` too, and whether a social with a target the
   player sees ("X smiles at you") is `<social>` as well (MMapper's reader assumes so; spec :1338-1343).

5. If a line were ever unmarked (fallbacks, none needed on current evidence):
   - the player's own `emote` command echo: reliable only for the player's own emotes (the typed command is known);
     says nothing of others; low value.
   - a line starting with a visible character's name or "Someone"/"An Orc": unreliable, it catches room text, mob
     actions ("The cityguard looks at you."), combat and every social; never use it to decide a channel.
   - MUME colour settings: no emote-specific colour option is documented on the pages read; UNCONFIRMED and a
     per-player setting, so not usable.
   - position in room output: unreliable; emotes interleave with anything.
   So the tag is the only sound signal; where it is missing, treat the line as plain game text.

## Recommendation for the reader's design

- Channel from the XML tag (`emote`, `social`, `say`, ...) as the ticket already plans; Comm.Channel.Text only adds the
  talker and type for tells/tales/songs/questions. Do not look for emotes in GMCP.
- "Room" chip = say + emote + social (as planned); give emote a sub-flag so a player can show "Say" without the
  mute-language emotes, or see the emotes only. A line from an `emote` that begins "<Name> says" can carry a speech
  icon without changing its channel.
- Speaker for an emote or social: the first word(s) up to the verb is not reliable; use the visible-figure name the
  line starts with only for the speaker click, and accept misses (an NPC article, "Someone").
- Before building, take the one raw capture named in point 1 (own emote, someone else's emote, a long wrapped emote, a
  social, a say) and put it in this ticket; until then the smoke's synthetic `<emote>` text is an assumption.

## The user on the fallback (2026-12-05)

The user, on "the tag is the only reliable sign": "I am afraid there is no other way then. Player name in the beginning
and ascii colour is about the only sure way. Players may also speak out of sneak, so this may be their first line in the
room. No way to march vs player names known in the room".

So: the `<emote>` tag is the primary signal (mume.org/help/xml lists it), to be confirmed by the raw capture. If the
capture shows emotes untagged, the fallback is the user's: the talker's name at the line's start plus the emote colour
(the player's MUME colour setting for emotes), never a match against the names known in the room, because a sneaking
player's first line in the room may be the emote itself.

### 2026-12-06 (Fable client review)

- Fable's client review (<storage>/ui/client-review-fable.md, 4 row 9, 5.4 step 9): this is step 9 of the client-language plan (comms filters and short stamps; a player tab is a later slice), as priced; any time after FEAT.457 slice 3.

## The user's answer 2026-12-19 (tabs or chips)

Asked whether the Communications window keeps single-choice channel tabs (All, Tells, Group, Room, Tales, Songs, Yells, Prayers, Watched) or switches to on/off chips as this ticket asked, the user answered: "On/off chips". Several channels can be shown at once; the follow-up slice replaces the tabs with chips, keeping what FIX.1268 built on the Group tab.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
