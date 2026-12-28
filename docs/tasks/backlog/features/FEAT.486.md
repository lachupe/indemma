---
id: "FEAT.486"
kind: "feature"
status: "done"
priority: "P1"
area: "gameplay/tracking"
renamed_from: []
owner: "unassigned"
landed: "ac2c163d7d86 2026-12-27"
review: {"reviewer": "indemma-reviewer (f84697ff-0f8e-4692-bebf-73d8929686c7)", "model": "inherit", "day": "2026-12-27", "sha": "ac2c163d7d", "verdict": "land", "check": ["track_state_smoke", "pk_switch_smoke", "keeper_card_smoke", "thing_card_smoke", "wave4_dialogs_smoke", "scripts_compile_smoke", "architecture_smoke"], "source": "storage/small-fixes-1225/review-486-client.md", "topic": {}, "recorded_by": "unregistered", "landed": "ac2c163d7d86 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.486 — Hunting: track and pursue, the trail's direction on the map and in 3D, and a pursue key on the HUD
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

Added by the user the same day, exact words: "track!", then: "track and pursue commands are important mume concepts
of hunting". Priority P1 (the coordinator, on the user's word).

Supersedes FEAT.40 (parked 2026-10-15, "Tracks: read the tracks in a room, quick track and pursue"; the user then:
"Keep this as a TODO. For now the tracks lines go to the Log").

### What MUME does (help track, help pursue, help where; https://mume.org/help/track, fetched 2026-12-03)

- `track` is a Ranger skill, a delayed command (cancelled by Return). Better skill finds fainter tracks and tracks
  faster. Tracks fade with time, rain and snow; bleeding prey leaves clearer ones; fish, birds and spirits leave
  none; bad light hurts. Quality scale, best first: apparent, clear, plain, vague, faint.
- `track` alone examines this room and lists who passed. `track <target>` looks for the newest tracks of that
  target; then **moving in the same direction (or `pursue`) keeps tracking automatically** until the target is
  found, the trail is lost, or `track` is typed again. Bare `track` stops.
- `pursue` follows the found trail one room ("will cause you to enter the room in question no matter what danger may
  lie in it"); `pursue <target>` = track with the same delay, then moves. One `pursue` per room.
- `where <target>` is a one-off track of that target in this room, not kept while moving.

### What MUME prints (counted in keep/mume-logs/elvenrunes, 2013-2026)

- `track`: "You carefully examine the ground around you, looking for tracks..." (1,598), then "You see:" and lines
  "   - a plain track of an Orc coming from the south done less than 1 hour ago", "   - two plain tracks of an Orc
  coming from the north ...", "   - a vague track of *a Hobbit* leading up done less than 2 hours ago" (leading
  DIR / coming from the DIR / coming from above), ended by "You stop searching." or "You stop searching, you don't
  recognise any tracks." Also "You fail to find tracks on the stone floor."
- `track <target>` / `pursue <target>`: "You see some [apparent|clear|plain|vague|faint][, bloody] tracks of
  <name> leading <dir>, done less than N hour(s) ago." (about 3,000 lines in all).
- Following: "You follow the tracks east." (1,535; moving the same way), "You FOLLOW the tracks east." (113, after
  `pursue`).
- Ends: "Aha, you have found your victim!", "Hmm... you have lost the track." (37), "You cannot track here and stop
  tracking your prey." (15), "You stop tracking your victim." (428), "You stop tracking.", "Which tracks?" (74:
  `pursue` with no trail).
- Others in the room: "An experienced orkish scout is looking for tracks on the ground.", "<Name> carefully
  examines the ground around him, looking for tracks...".
- Names keep MUME's marks: `*an Orc*` (enemy player race), plain "an Orc" (mob).

### Where it is in Indemma now

Nothing reads it: the lines reach the Log and the Transcript as text (FEAT.40's decision). MMapper does not parse
them (no match in MMapper src/parser). The movement itself is MMapper's usual room tracking.

### Proposal

1. **MMapper reads the lines** into one package, `MMapper.Track` (spec section to write):
   - `{kind:"room", tracks:[{who, enemy:bool, count, quality, bloody, dir, from:bool, age:"less than 1 hour"}]}`
     for a bare `track`; `{kind:"none"}` for no tracks / stone floor;
   - `{kind:"trail", who, quality, bloody, dir, age}` for a target's trail;
   - `{kind:"follow", dir, pursued:bool}`; `{kind:"end", why:"found|lost|cannot|stopped|no-trail"}`.
2. **Client state** TrackState (src/runtime/session/): the target, the active trail's direction and quality, the
   rooms followed (a short history), and "tracking" on/off (MUME's own toggle: `track <target>` on, bare `track` off).
3. **On the map** (minimap and large map): an arrow on the current room toward the trail's exit, its strength
   from the quality word (apparent bold ... faint thin), red when bloody; the followed rooms as a dotted line that
   fades after a few minutes; a bare `track`'s list as small arrows (leading out solid, coming in hollow) per exit.
4. **In 3D**: a short footprint line on the ground from the player's spot to the exit the trail leads to, same
   strength and colour rules; hollow prints at exits "coming from"; gone on the next room unless still tracking.
5. **HUD, the "pursue toggle"**: while tracking is on, a small pill on the fight band / quick strip: "Tracking
   *an Orc* → east · P: Pursue" — a click on "Pursue" (or its key) sends `pursue` once; "×" sends bare `track` to
   stop (MUME's own off switch). A "Track…" entry on a figure's menu sends `track <keyword>`; on an empty room's card
   "Look for tracks" sends `track`.
6. **Key binding**: `pursue` on a default key (proposal: P in the play context, rebindable; check it is free in
   InputBindings.DEFAULTS), `track` on Shift+P. One press, one command (MUME's rules forbid a client that pursues
   by itself: https://mume.org/rules/robots, "automatic scripts which respond to things said or perceived"). The
   delayed command's twiddle is MUME's; Return cancels as MUME says.
7. The Transcript keeps every line (the user: "Probably transcript is out best friend at the moment").

Fact and owner: new fact "track.trail" (the active trail), owner TrackState; add the row (tools/facts.py) in the
branch.

MMapper must change: **yes** (the reader and `MMapper.Track`, TestFrontend cases from the lines above, a golden frame,
the spec section). The client half consumes it end to end (a new package is never silently dropped).

Files: MMapper src/parser/ (a TrackLines reader beside CharFollowers.cpp), src/frontend/ (package),
protocol_vocab.json, tests; Indemma src/runtime/session/protocol.gd, package_router.gd, a new track_state.gd,
src/runtime/hud/minimap.gd and the large map's overlay, a ground decal in src/runtime/rooms/ or render/,
src/runtime/hud/quick_strip.gd or target_bar.gd (the pill), input_bindings.gd, bindings.txt, smokes.

## Acceptance

- After `track`, the map and the ground show which ways the tracks lead and come from, for this room.
- After `track <target>`, the arrow and footprints point the trail's way; each "You follow the tracks DIR." moves
  them on; "lost", "found", "cannot", "stop" clear them and say so on the pill.
- The pill shows while tracking; its Pursue click and key send one `pursue` each; its × sends `track`.
- Nothing is sent by itself.

## Validation

MMapper TestFrontend for every line shape above; Indemma smokes for TrackState and the pill with synthetic packages;
quick_gate; an off-screen picture of the arrow and footprints; the user's live look (a Ranger character).

## Decisions and evidence

- Line counts: <storage>/mume-docs-audit/GAPS.md and this record; rules: GAPS.md, "A rule that shapes every quick
  action".

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: MMapper reader and package (spec section first), then TrackState and the pill, then map and 3D marks
Blockers / unverified: today's wording on a current MUME (the logs end 2026-02); the room-list header "You see:"
also opens other lists, so the reader keys on the line before it

## Refresh 2026-12-22

The pill on the HUD is built (12faf78019, 2026-12-13, src/runtime/hud/track_pill.gd: Pursue, Tracks, dismiss).
No track package is in session/protocol.gd, so the MMapper reader and its package are the next step, then the trail on the map and in 3D.

## Independent review 2026-12-26 · indemma-libs:2b20e05c0492 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:2b20e05c0492
- verdict: land
- check: indemma-libs:TestTrackLines, indemma-libs:TestFrontend, indemma-libs:TestFrontendFrames, indemma-libs:TestSpeech, indemma-libs:TestCommandFlow
- source: storage/small-fixes-1225/review-486-core.md
- recorded_by: unregistered

## Independent review 2026-12-26 · b07c511b41c5 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: b07c511b41c5
- verdict: land
- check: track_state_smoke, architecture_smoke, keeper_card_smoke, thing_card_smoke, wave4_dialogs_smoke, pk_switch_smoke, scripts_compile_smoke
- remaining: user visual look on recaptured screenshots before PLEASE LAND; MMapper bump + protocol_vocab.json sync after indemma-libs push; live Ranger check later
- source: storage/small-fixes-1225/review-486-client.md
- recorded_by: unregistered

## Independent review 2026-12-27 · ac2c163d7d · indemma-reviewer (f84697ff-0f8e-4692-bebf-73d8929686c7)

- reviewer: indemma-reviewer (f84697ff-0f8e-4692-bebf-73d8929686c7)
- model: inherit
- day: 2026-12-27
- sha: ac2c163d7d
- verdict: land
- check: track_state_smoke, pk_switch_smoke, keeper_card_smoke, thing_card_smoke, wave4_dialogs_smoke, scripts_compile_smoke, architecture_smoke
- source: storage/small-fixes-1225/review-486-client.md
- recorded_by: unregistered

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
