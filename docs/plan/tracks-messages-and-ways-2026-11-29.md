---
status: history
checked: 2026-11-30
---
# Two tracks: game messages and ways up and down (2026-11-29)

One page for Fable's review. Both come from the user, 2026-11-29. Historical proposal. Follow the ticket records and ADR 0184 for current decisions.

## Track A: game messages and effects (FEAT.419)

The user asked where each message is shown (portrait line, lower right, Log only, a text notification), whether a complete
list exists for effects got, continuing and removed (a wound in a fight, bleeding, cure critic removing some wounds), spell
effects up, refreshed and down, potions, and the game's own replies (stat, score, eating). Survey result: no complete
catalogue.

- MMapper's effect library lists 37 effects; its "Unknown" section names potion, miruvor, invisibility, growth, mandos sleep (stat only) and
  no hunger/thirst down line. CombatLines has 95 line entries, but no line creates a wound, and nothing removes some wounds after
  cure critic (the heal event is ignored); wounds come only from stat or info. rules.json has 1740 log rules routed to
  the log or the screen. Our data/ui/affects.json shows 41 effects.
- Places that show a message today: the portrait row (src/runtime/hud/character_effects.gd; FEAT.412 removes it), the lower-right
  words (effects_strip.gd), fading notices (effect_notices.gd), floats over the figure (effect_bubbles.gd), the Log
  (src/runtime/session/important_log.gd), screen-routed lines (src/runtime/hud/floating_messages.gd), highlight_notice.gd.

Plan, in order (after the 2026-11-30 review): FIX.714 first (the safety fix, no census); census (a), a script over MMapper's
library, CombatLines, rules.json and affects.json; the table design and its review; FEAT.412 as the lower-right step;
MMapper gaps as MMapper tasks (wound created, partial cure, potions; ADR 0123: no invented durations); census (b), the
missing lines from real transcripts or captures only. The table is a new data file (message class x phase x severity),
not an extension of affects.json.
Children: FEAT.412, FEAT.44, FIX.468, FIX.473; 9.7b is superseded.

HARD RULE (FIX.714): in a fight every queued command matters and the client does not interfere. An automatic command
(stat, prac, info, inventory, collector, trade) waits until no fight is in the room and 5 seconds have passed since the
player's last command and its prompt. Today the login stat (src/runtime/session/char_stat_request.gd) and prac
(src/runtime/session/known_skills.gd) have no fight guard, other windows check the fight but not the seconds, and the guards
are separate code (src/runtime/session/session_gate.gd, auto_commands.gd). One gate, old checks deleted.

Questions for review: is 5 seconds right; should the table also decide sound or only text; one file or an extension of affects.json.

## Track B: ways up and down (FEAT.272, raised to P1)

The user: the exits up and down got stale and out of hand. Focus: when and which stairs and ladders apply, fitting age, type,
culture and direction; openings for the exits; exits down from bridges (a ladder beside the bridge is best); proper marks
and connectors from up to down; terrain handling; new connector types, rendered and applied. Exit markers (black
oval, circle, square) must fit the opening and not be plain black.

Today: kinds are chosen in the client (tools/found_gd/ways/room_ways.gd, data/props/ways.json), built in
src/runtime/rooms/room_ways_builder.gd; the dark openings are flat (hole lining, cave_mouth.gd, portal_icon.gd), only cave
mouths have a shaded dark (src/runtime/world/shaders/mouth_dark.gdshader). Models exist for stairs, winding stairs and
scree only; the choice never uses culture or age. ADR 0098 (one narrow stair in the lower room) needs superseding; no ADR
covers the exit marker, connector kinds or culture and age.

Study: S1 census as a script (folds in FIX.512; kind source, culture, age words, bridges, terrain, instance or open land,
drawn versus words); S2 rules (kind from words and situation, culture and age as look modifiers) decided by the bake
(ADR 0041, 0042) with a new ADR over 0098; S3 openings, marks and connectors (merged); S4 bridges down (decided, below);
S6 new connector models (keep/meshy reuse check first; docs/model-requests.md); S7 the exit marker (FIX.715). Then Fable reviews S1-S2 before code, then
the user accepts the rules.

Children: 16 new map edits (978, 1211, 1293, 1285, 1262, 1263, 1291, 1296, 1181, 1165, 1183, 1253, 1213, 1214, 1220, 1221;
sides 980, 982), the bug list in FEAT.272, FIX.715. Stale and kept for S1 to re-check: FIX.232, FIX.246, FEAT.146,
FEAT.186, FEAT.74; FIX.387 superseded by MAPEDIT.270.

Questions for review: should S2's ADR also fix how many ways may stand in one room; is the bake the only place that
chooses the kind, with the client's room_ways.gd reduced to reading the bake's record.

Decided by the user, 2026-11-30: a way down from a bridge is by default a ladder beside the deck, at the end nearer the
lower room, its foot on the bank or a pier (ADR 0108). Through the deck only when the words name a hatch or hole in the
bridge; named stairs become a flight down on the bank. This replaces today's THROUGH_DECK behaviour; an ADR records it
when S2 lands. First steps: Track A FIX.714; Track B the S1 script, then the client half of FIX.715. MAPEDIT.1293, 1285 and
1262 are fixed now, not behind the study.

## Review 2026-11-30 (Fable)

Applied, each in its ticket:
1. Order of track A: FIX.714, census (a), table design and review, FEAT.412, MMapper gaps, census (b). Applied (FEAT.419, above).
2. FIX.714 enforces in the two send points, CommandSink.send_auto() and QuietRead.ask() (about 31 call sites), plus a contract test forbidding any other automatic path; the three different checks today are named. Applied.
3. "No fight in the room" (fight_in_room(), not in_fight_self()); a player click always passes. Applied.
4. The quiet clock restarts on the latest of the player's send, a prompt, fight end, room change, the waiting/bashed flag clearing; an automatic command may interrupt a delayed action (unconfirmed). Applied.
5. A prompt is necessary, not sufficient; the seconds do the work. Applied.
6. Unknown means hold: at login wait for Room.Chars and vitals. Applied.
7. Multi-step requests re-pass the gate per step; each source declares hold-and-retry or drop. Applied.
8. MMapper hole (quiet op waits 8 s for 3 s idle): named in FIX.714 as an MMapper task. Applied.
9. N = 5 s as data, above MMapper's 3 s idle, never below 4 s. Applied.
10. Census split into (a) a script and (b) real transcripts or captures only. Applied.
11. The table is a new data file keyed class x phase x severity; affects.json stays the effect list. Applied.
12. Table rules (one primary place plus the Log, update in place, coalesce, typed replies stay in the terminal, no sound). Applied.
13. Bake-decides split in two halves, with a ratchet test; placement stays for later. Applied (FEAT.272 S2).
14. S1 is a script with the listed columns. Applied.
15. S2 is kind from words and situation, culture and age as look modifiers; small cells become hand entries. Applied.
16. FIX.715: one shared shader include, rim from mesh UV, no night glow, capture first, client and side halves. Applied.
17. Clear bugs not parked (MAPEDIT.1293, 1285, 1262 "fix now"); S3 and S5 merged; S6 starts with the keep/meshy reuse check. Applied.
