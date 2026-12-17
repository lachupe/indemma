---
id: "FEAT.419"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.419 — Game messages: one catalogue and one table of where each is shown
## Goal and scope

The user, 2026-11-29: "We have a few places where we show stuff: avatars line, right lower corner, some land only in log, some may be notification-worth as a text. Do we have a list of messages: getting an effect (wound message in fight), continuing effect (bleeding), removing an effect (e.g. cure critic removes *some* wounds); spell effects up, refreshed, down; other effects; potions? Do we have a comprehensive list? Do we know which effects to put where? The game sends quite some messages itself: stat, score, eat bread etc."

A survey (2026-11-29, read only) found no complete catalogue: MMapper's docs/frontend-affect-library.md has 37 effects up/down/refresh and an "Unknown" section (potion, miruvor, invisibility, growth, mandos sleep seen in stat only, no hunger/thirst down line); MMapper src/parser/CombatLines.cpp g_affectLines[] has 95 entries (77 affect, 14 condition, 4 wound) but no line creates a wound and nothing removes some wounds after cure critic (the "heal" event is ignored, CharAffects.cpp:308); wounds come only from stat/info; nothing for potions or eating. MMapper rules.json holds 1740 log rules (priority and route log or screen, never "screen place"). Our data/ui/affects.json lists 41 effects for display. The places that show a message today: hud/character_effects.gd (row under the portrait; FEAT.412 removes it), hud/effects_strip.gd (lower right words), hud/effect_notices.gd (fading gained/refreshed/lost lines), hud/effect_bubbles.gd (floats over the figure), session/important_log.gd (Log), app/session_controller.gd on_log_line route screen -> hud/floating_messages.gd, hud/highlight_notice.gd, mode_badges and the stats bar (from stat).

THE TRACK (children listed below; one step at a time):
Order (Fable review 2026-11-30):
0. FIX.714 first: the safety fix, needs no census.
1. Census (a), a script: joins MMapper's library, CombatLines, rules.json and affects.json (and combat-powwow-patterns.tsv); lists per message kind what is read and what is not. Kinds: wounds got, continuing, healed partly; spells up, refreshed, down; conditions; potions and miruvor; food and drink; other. stat, score and eat replies are not effects.
2. The table: design and review (Fable) before code. A NEW data file, not an extension of data/ui/affects.json (which stays the effect list). Key: message class x phase (got, continuing, refreshed, partly cured, lost) x severity; place per row. FEAT.412's "important" list becomes a column of this table; one reader, strict typing, no second type. Rules: one primary place plus the Log always (never shown twice); a continuing effect updates in place and never re-notifies; notices coalesce in a fight; a reply to a typed command stays in the terminal only; no sound for now.
3. FEAT.412: icons at the lower right, the portrait row goes (the lower-right step of the table).
4. MMapper gaps as MMapper tasks: wound created, partial wound cure, potions, miruvor, food. No invented durations (ADR 0123: affects are tracked from their messages).
5. Census (b), the missing lines: only from real transcripts or captures (the help files have no wound lines; a model reader would invent them). Every line cites a source or is marked "needs capture"; add a capture of unmatched fight lines.

Children: FEAT.412 (lower-right icons, one table), FEAT.44 (is the BLEEDING line real bleeding? parked, answered by the census), FIX.468 (Hunger lost and Hungry together; needs-verification), FIX.473 (MMapper carries needs in the effects list), FIX.714 (no automatic command during or right after a fight). Related and current: FIX.459, FIX.219. Superseded by this feature: 9.7b (important-log filter). Superseded earlier (kept for the record): 8.2, 8.5, 8.6, 7.10, 11.7, FIX.142, 12.6.

## Acceptance

- A written catalogue of every message kind above, with the lines the game sends, which of them MMapper already reads and which not.
- One data table (a new file) says, per message class, phase and severity, where it is shown; the client reads it in one place and no view decides on its own.
- The user can see each kind where the table says (a wound got in a fight, bleeding continuing, a partial cure, a spell up/refreshed/down, a potion) and nothing twice.
- The MMapper gaps are filed as MMapper tasks with the lines named.

## Validation

Step 1: the census script's output checked against MMapper's library. Step 2: a rule test that every effect in affects.json has a table row and every row names a known place. Steps 4-5: their tickets' smokes. quick_gate; no bake.

## Decisions and evidence

- Hard rule (the user, 2026-11-29): in a fight every queued command matters; the client does not interfere, only a few seconds after the last commands and the fight left behind may it issue stat by itself (FIX.714).
- 9.7b (an important-log filter, 2026-10-10) is superseded by this feature: its classification and channel idea lives on in MMapper's rules.json; the place table here decides what is shown where.
- Plan page: docs/plan/tracks-messages-and-ways-2026-11-29.md.

## Handoff / resume

Updated: 2026-11-30 CET
Owner: UI fixes session.
Commit: docs/feat419-messages-1130 (steps 1-2, data/docs) then feat/message-places-1130 (the code step, stacked on it)
MMapper: https://github.com/lachupe/MMapper.git Indemma 1ffda9565178948e33dc3d7f966e36dbfa86cc7b
Implemented: census (a) tools/messages_census.py; data/ui/effect_timings.json (the Khazdul cockpit table, copied by the user's decision); data/ui/message_places.json (places, classes with state and side, rows per class x phase x severity, every effect's class, `word` for FEAT.412); docs/current/game-messages.md; ADR 0184 (with the coordinator's countdown rule). Code: MessagePlaces, the one reader; CharAffects' side from it (affects.json lost `kind`); EffectNotices asks place_of() (alert beside the frame for critical moments, one line per effect in a fight, needs from CharNeeds.changed_need), its own critical list gone. MMapper (landed, the commit in the MMapper line): 47 community lines in g_affectLines, the census's unread lines down from 65 to 18 (all left on purpose, reasons in CombatLines.cpp and the census).
Validation: tests/test_message_places.py; char_affects_smoke, hud_lower_right_smoke, effects_strip_smoke, effect_bubbles_smoke passed; MMapper TestCombatLines and TestFrontend passed (the coordinator: ctest 39/39).
Next action: FEAT.412 (icons at the lower right, the `word` column, a countdown ring under ADR 0184's rule); then census (b) from captures; the after-effects (winded, haste recovery, faded senses and aura) need one line to give two events in MMapper.
Blockers / unverified: live look by the user (a lost shield's alert, hunger notices); the source conflicts in game-messages.md wait for captures.
