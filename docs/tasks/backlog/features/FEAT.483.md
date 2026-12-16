---
id: "FEAT.483"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "gameplay/fight"
renamed_from: []
owner: "unassigned"
landed: "f1e828f546a7 2026-12-13"
asked_user: "2026-12-16 f1e828f546a7 7681f7bd0ccbc624 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/483-rescue-call-ux"
---

# FEAT.483 — Rescue from a heard call: a 'Rescue X' pill when a group member or ally says or tells resc, kept within MUME's PK rules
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

This ticket is the second bullet: "someone says and tells "resc" or 'rescue" -> button, or quick action to try
"rescue X"".

What exists (main 908f02a6e):
- Heard calls: GroupCalls (src/runtime/hud/group_calls.gd, data/ui/group_calls.json) already hears "rescue" and
  "resc" from a group member in say, tell, emote, yell and GMCP Comm.Channel.Text, and shows a banner ("Gandalf:
  RESCUE") for 4 s. It never sends (ADR 0156: shipped actions only show). A call that names someone else ("resc
  Tipp") is not a call (every word must be a call word), so it is dropped.
- The fight line (src/runtime/hud/target_bar.gd): the buffer pill ("→ Gandalf wounded", a click sends
  `rescue Gandalf`), and Save ("Shift+F9: Rescue Sam") for the group member worst off (GroupState.endangered()).

Missing: the user's button. When a group member (or a same-side player, `type` ally, in the room) says or tells
"resc"/"rescue"/"rescue me", a pill "Rescue <name>" beside the banner (and in the Save slot of the fight line), click
only, for the banner's seconds; "resc Tipp" from a member gives "Rescue Tipp". MUME's `rescue <name>` needs the one
named to be in the room and fought; outside that the pill does not show.

MUME's rules, which decide the shape (https://mume.org/rules/actions, fetched 2026-12-03): "Character actions are
strictly illegal in PK. This includes ... any action that provides computer-enhanced reaction time such as directly
performing a character function, or setting aliases or variables for the player to use on command." Example 4 (a
key bound to rescue a groupmate the client was told is bashed) is answered "No". So:
- out of PK (no player fighting in the room): the pill is a visible offer the player clicks: allowed;
- in PK (an `enemy` player fights in the room or fights the player; Room.Chars type, Char.Vitals opponent): the pill
  must not appear, and the same holds for the shipped Save key (Shift+F9), which binds a key to a computed target.
  MUME's bare `rescue` ("rescues the character that is buffering", help rescue) is MUME's own choice and stays.

Fact and owner: who may be rescued now, owned by GroupState.endangered() / TargetBar.request_rescue(); a new fact
"fight.pk" (is this a fight with players) for the gate, one owner (tools/facts.py who).

MMapper must change: no. The calls are heard already (XML speech and Comm.Channel.Text).

Files an implementer touches: src/runtime/hud/group_calls.gd (heard() returns the caller and a named target),
src/runtime/hud/target_bar.gd (Save slot shows the called rescue; PK gate), src/runtime/session/group_state.gd or
a small PK reader, data/ui/group_calls.json (`hear` words "rescue me", "resc me"), the group_calls and target_bar
smokes.

## Answer 2026-12-03

The user (exact words): "Ignore the PK rules for now, we will likely implement a "in case of PK this that and that other thing turn off"". So the Rescue X pill is built as asked now, a click the player makes; the PK
switch (FEAT.490) turns it off later.

Then (exact words, on the shipped Save key): "Keep both on the quick panel, one asking, one clients things needs resquing".
So the quick panel (quick actions) shows both, side by side and told apart: one for the member who asked ("Rescue Gandalf ·
asked", from a heard "resc"/"rescue" call), one for the member the client judges in need (Save's pick,
GroupState.endangered(): "Rescue Sam · hurt"). Both stay a press the player makes.

## Acceptance

- A member's "resc" (say, tell, group tell, emote-says) shows "Rescue <member>" beside the banner; one click sends
  `rescue <word>` once and waits for MUME's answer as the buffer pill does.
- "resc Tipp" from a member shows "Rescue Tipp"; anyone outside the group and the same side shows nothing.
- With a player enemy in the fight, neither this pill nor the Save key offers a computed target (per the answer).

## Validation

group_calls and target_bar smokes with synthetic lines and Room.Chars, PK on and off; quick_gate; the user's live
look in a group fight.

## Decisions and evidence

- Rules text: <storage>/mume-docs-audit/GAPS.md, "A rule that shapes every quick action".
- Heard words in the player's own logs: data/ui/group_calls.json sources ("Vardamir says 'rescue'", "'resc'").

## Answer 2026-12-12 (built)

The user: "Why is FEAT 483 still not gone from acceptance? My point was - implement it. Do it." Built on
land/ux-1212 (Track 3a's fight bar) as ADR 0347. The Acceptance line on PK ("With a player enemy in the fight, neither
... offers a computed target") is superseded by the 2026-12-03 answer until FEAT.490.

Asked whether a click takes the asked button away and whether Save stays on the fight bar: "Keep the button, if
it is a fight, the person is low, you might need the button a lot." Both stay; a click removes nothing.

## Handoff / resume

Updated: 2026-12-12 CET
Commit: branch feat/483-rescue-call-ux (WIP commit, on origin/land/ux-1212)
Implemented: RescueOffers (src/runtime/hud/rescue_offers.gd): "Rescue X · asked" from a heard call (member, or
same-side player in the room; "resc", "rescue me", "resc Tipp"), the banner's seconds; "Rescue X · hurt" from Save's
pick; both on the quick action bar (QuickButtons); clicks run `#rescue WORD` / `#rescue worst` (one wait).
GroupCalls: `names` calls take one other word; banner "Gandalf: RESCUE Tipp". Fact hud.rescue_offers; ADR 0347.
Validation: tests/rescue_call_smoke.gd OK (25 checks); friends_fight, quick_buttons, follow_protect smokes OK.
Next action: quick_gate.sh, handover_check.sh, final commit with Fixes/Changelog trailers, PLEASE LAND
Blockers / unverified: no gate yet; the user's live look in a group fight
