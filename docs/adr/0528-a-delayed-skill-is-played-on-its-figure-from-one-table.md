# 0528 — A delayed skill is played on its figure from one table
Status: accepted
Date: 2026-12-22   Decided by: the user (the ask); the staging by the session "Skills and animations", open to the user's look
Tags: skills, combat, animations, sound   Tickets: FEAT.524, FEAT.100

## Evidence
The user, 2026-12-22: a backstab's delay is to show "us trying to circle behind the back within like 4 seconds"; "Success is very
important animation of an actual backstab"; "the same applies to a lot of things, a lot of special actions"; and a state with "no
prompt coming, but some text, is often one long action". Lengths and lines: indemma-knowledge `readings/skill-acts-2026-12-22`.

## Context
The parser named five skills and the client drew none of them. A backstab was a thrust from wherever the two stood, after a turn to face
each other.

## Decision
1. `SkillActs` alone plays a delayed skill on a figure, from `data/skills/acts.json`: the pose held, the length, the place it is done at and
   the stages. A new skill is a parser line and a row.
2. The player's own act ends at MUME's word: the result, the next prompt or the break. Another's, whose end MUME often does not tell, ends by
   the length measured in the logs.
3. A backstab circles the victim in the crouched walk while the delay runs and waits at its back. Landed: the thrust from behind, the victim
   hit before it turns, and one killed falls only once the blade is in. The victim keeps its place and its back until then, whatever Room.Chars says meanwhile, and faces the player once the
   player is home. Avoided (rare; the user, 2026-12-22): the thrust, and the victim dodges it. Fully absorbed
   (extremely rare; the user, 2026-12-22, wording from memory: "X fails to backstab you.", in no log): the thrust lands, with no wound and no blood. Noticed: the victim whirls round. Victim gone or a break: back
   to the place. No circling in first person or in the saddle.
4. Sneaking on, the player's figure walks crouched and a step takes up to 0.6 s in place of 0.33 s; hidden, it stays crouched. No fidget breaks a held pose.
   Hidden, the player's figure is 30 % see-through, and so is another while its sneaking walk in or out runs (the ticket's scope; the user,
   2026-12-22, asked whether to build it: "Do it now"). Never more: nobody may be hard to find, so the name stays whole. Another standing in
   hiding is told only by "(hidden)" in the room's text, which is not read: it is drawn whole. Drawn with materials, so every renderer shows it.
5. Corrupt and create focus play in stages, each starting at MUME's own line, never on a clock of the client's. Another's
   corrupt shows from the lightning on: the gesture that opens it opens a focus too (log of 2006-04-19). A stage that names nobody is drawn on nobody.
6. The player's own action that turns the spinner for 2 s with no prompt and no line known is `busy`: the figure looks about. In the logs
   about 1 % of the moves (466 of 43,767) turn it that long, the commonest of them long actions themselves (seeking the path to Rivendell). A `shoot` or `load` command under way is not `busy`:
   MUME prints nothing when one starts, but the command says what the spinner is for.
7. No skill gets a cast ring (the user, 2026-12-05).

8. Bash braces in the guard from the command to the prompt; its length for others is a guess, the logs have no timed sample.

## Why
The delay is most of what a player sees of these skills. One table keeps poses and lengths out of the code and lets the logs correct them.

## Consequences
The stub words of `on_backstab_setup` for the player's own start and `SKILL_STUB_UNTIL` are gone. Stand-ins until better clips are owned: the
blow to the stomach for a stab in the back, the kneeling mechanic for lockpicking, tracking and corpse work.

## Sources
FEAT.524, FEAT.100, FEAT.522; indemma-knowledge `readings/skill-acts-2026-12-22`.
