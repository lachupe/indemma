# 0433 — The information window is the track, locate and scout window: a background window fed by a table of commands
Status: accepted, revised in part by 0593
Date: 2026-12-19   Decided by: the user (placement, review.md Q9); the worker on FEAT.526 (the rest)
Tags: hud, log, transcript, windows   Tickets: FEAT.526, FEAT.491, FEAT.679

## Evidence
The user on FEAT.526: the window "may cover space between log and stat window and be about as big as 3/4 of standard
log window. Anything popping up, like gtell or tell or ticket creationg or responding comes on tip. This window is
background for high prio windows." FEAT.491, 2026-12-03: "Per default: boards off, stats on, description off".

## Context
The client already had a window for track, locate and scout replies (Wave 4's Field Intel), reading the reply between a
typed command and the next prompt. It was a pop-up over everything, its commands were written in code, and its lines
also passed in the Log. FEAT.525's panel, which FEAT.526 named as the component, is not built.

## Decision
1. The information window is that window (`SkillIntelWindow`, `#window intel`); no second panel is made.
2. Which commands send their reply there is `data/ui/info_commands.json`, read only by `InfoCommands`: a typed word is a
   row's command or a beginning of it no shorter than the row's `shortest`; a cast is matched by its spell, longest first.
3. While the window is shown, a Log line of the reply that MMapper claimed for nothing else (tag `text` alone) is routed
   `info` in `ImportantLog.add_line()`: kept among the Log's entries, not drawn in the Log. A claimed line (a tell, a
   fight line) stays in the Log. The Transcript keeps every line. With the window closed the reply stays in the Log.
4. It is a background window: in the Log's canvas layer, below every pop-up, outside Escape's dialog stack, never taking
   the keyboard. It opens on a command of the table (not in a fight; hunting one quarry keeps to the track pill), stands
   between the Log and the stat corner at 3/4 of the Log's width and height, and hides while the Transcript covers the screen.
5. FEAT.491: boards and viewed texts are left out of the Transcript as shipped; the transcript's switches are kept with
   the played profile (Settings scope `character`).

## Why
One window and one table remove the second way of catching a reply; holding only unclaimed lines keeps a tell from ever
vanishing into a closed window.

## Consequences
Watching from a watch tower has no row until a capture shows its reply. "Show stat" (FEAT.491) needs MMapper to mark a
typed `stat` reply in its terminal filter: FEAT.679, no tick box until then (the coordinator, 2026-12-19). A player's earlier user-file choice of the
transcript's switches is not carried into the profile; the profile starts from the shipped defaults.

## Sources
FEAT.526, FEAT.491; readings/spell-effects-2026-12-05/review.md (Q9) in indemma-knowledge;
docs/current/session-and-protocol.md, "The information window".
