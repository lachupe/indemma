---
id: "FIX.142"
kind: "fix"
status: "superseded"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.142"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1331-1333"
closed: "2026-10-16"
---

# FIX.142 Excessive spam remains in the Log

## Current triage

**Superseded 2026-10-15 by the gag work (FEAT.34 Gag engine, FEAT.35 Gag editor; landed on main with FIX.215).**
The user, 2026-10-15: "FIX 142 should be taken care of by the gag work of other agent". The MMapper default-rule
proposal below is not taken up; the census stays as evidence of which lines are noisy (the login banner, replies to
the player's own look/examine/where, toggle replies, eating and drinking), useful as test lines for the gags.
Remaining noise found after FEAT.34/35 are verified goes to those tasks or a new fix.


Reviewed 2026-10-13 (claude/log-climb-fixes, off main 1e00b9c7); no defect found in the client's boundary,
and the remaining noise needs the user's list before any priority changes.

What was checked:
- The ranking is MMapper's by design (the user, 2026-10-10: "The filtering has to happen in mmapper"; the
  spec's section 37: MMapper applies the rules, the client only edits them). The client shows what
  `MMapper.Log.Line` ranks above 0, floats `route` "screen" lines over the world, and writes none of its own
  lines to the Log tab (a client note goes to Info), so nothing client-side adds to the Log.
- MMapper's shipped defaults (../MMapper, db/frontend-protocol-impl at the commit of 2026-10,
  src/resources/log/rules.json, 1738 rules) were read against the spec's section 37 table. No rule above 0
  names a category the table ranks 0 except the two sanctioned ones: `d.tag.followers` at 4 (the table's
  "group changes ... at 4") and `d.tag.move.group` at 2 (the user's 2026-10-11 decision "a groupmate's [moves]
  at 2"). The situation rules for weather read 1-3 by their notes, and communication stands at the table's
  6-10. After 5df7db64 (2026-10-11: no routine combat, equipment chatter or creatures coming and going)
  there is nothing above 0 that contradicts the table.
- The client's remedy for a noisy line stands: a right-click on the line opens LogRuleEditor, which asks
  MMapper to explain it and sends a rule back (a template with `<N>`/`<O>`/`*`, a priority 0-10, route
  "screen", "Only in a fight"). log_hookup_smoke pins the wiring.

Remaining scope: which lines are still noisy is the user's call, from the live session. The review that
settles it needs the Log's lines from a live play (a capture of MMapper.Log.Line, or the user's marks on the
triage artifact); each one then either gets a default-rule change in MMapper (with TestLogRules) or is left
for the user's own rule. Not done here on purpose: demoting templates by guess would invent policy the user
did not ask for, and unknown lines stay at 2 by decision ("a line no rule knows gets 2, so nothing is lost").

Evidence: ["TODO.md:1331 (live snapshot 2026-10-12)"]

### Census of a live session, 2026-10-15 (night-hud-session)

The user's capture `captures/live/all-2026-10-14-230826.log` (36 minutes of play, Fornost to the coach) carries every
`MMapper.Log.Line` MMapper sent: 141 lines; by priority 1: 10, 2: 106, 3: 20, 4: 5; 135 to the Log, 6 to the screen.
**97 of the 106 at 2 have no rule (`"rule": null`), MMapper's UNKNOWN_PRIORITY (../MMapper src/frontend/LogRules.h:153,
ImportantLog.h:63), all tagged only `text`.** They are what makes the Log noisy, and most are not "lines no rule
knows" in the sense the decision meant:

- **The login banner (~40 lines):** "***  MUME IX  ***", the ASCII castle, the credits, "If you have never played
  MUME before...", "Last login N days ago from ip-...", "Your rent was ...", "Unread message:", "News of Arda".
  MMapper has a `login` tag (src/parser/LineTags.h:46) but tags none of the banner with it.
- **Replies to the player's own look/examine/where (~20 lines):** a horse's, a ranger's, a spider's, a girl's
  descriptions (`examine horse` at 23:20:50: the Char.Command of that command lists exactly these lines as its
  replies), "Melrandir is a level twenty-three ...", the `where` table (4 lines with the dashes).
- **Plain replies to toggles and refusals:** "Ok, you'll try to move silently for a while.", "You stop sneaking.",
  "Ok, from now you'll try to swim.", "You won't climb anymore.", "You cannot use that.", "You can't butcher that.",
  "Nothing.", "You don't see any someone.", "You cannot light a lantern.". The spec's table puts "plain replies such
  as `Ok.`" at 0.
- **Eating and drinking, items decaying:** "You eat a large biscuit." (2), "You are full.", "You drink the water.",
  "A cup is now empty.", "A small piece of meat decays into dust in your hands.".
- The rest (coach arrivals/departures, the moon and sun lines, gate descriptions) are arguably worth a 2-3.

Ruled lines above 0 look right: `d.s.hunger` (10 lines) at 1, `d.s.block_move` (9) at 2, doors and gates at 3, night and day at 3-4.

### Proposed fix (MMapper; not done, needs the user's yes on the policy)

1. Tag MUME's pre-game text (from connect to the first in-game prompt / Char.Name) `login`, and rank `login` 0
   (the banner is never news). This is classification, not new policy.
2. Rank 0 the lines MMapper itself has as a reply of an observed `MMapper.Char.Command` to the player's own
   look/examine/where/inventory/equipment (the spec's "listings" and "plain replies" at 0): the player sees them in the
   console as the reply to what they typed.
3. Default rules at 0 for the toggle replies ("Ok, you'll ...", "You stop ...", "You won't ... anymore.") and at 1 for
   "You eat/drink ...", "You are full.", "... decays into dust ...".
Each with a TestLogRules case in MMapper. The user decides whether 2 and 3 match "a line no rule knows gets 2, so
nothing is lost"; 1 does not touch that decision. No client change is needed: the client shows what MMapper ranks.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1331–1333

- **FIX.142 Excessive spam remains in the Log** *user report, live play, 2026-10-11*.
  Review the remaining noisy messages and their routing/priorities so the important-message Log stays useful.
  Separate this filtering problem from the rent-triggered mode change (FIX.141); see also 9.7b.

## Handoff / resume

Updated: 2026-10-15 (night-hud-session)
Commit: night/hud-session (record only)
Implemented: nothing; census of the user's 2026-10-14 live capture and a proposal above
Validation: none needed (no code)
Next action: the user answers the three proposals; then MMapper's default rules/tagging (its own repo and AGENTS)
Blockers / unverified: the census is one 36-minute session; other settings/logs may differ
Proposed TODO / changelog text: FIX.142 the Log's remaining noise counted: the login banner and replies to the player's own look/examine/where are most of it.
