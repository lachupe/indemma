---
id: "FEAT.715"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.715 — One owner for the channel to MUME: who may send, in what order, and which reply answers which command
## Goal and scope

The user, 2026-12-21, on FIX.1331 (a second trade click can buy twice):

> We need a general whole concept for communication. How to send commands out, how to wait and expect responses, what to do in the meantime.
> Who and how OWNS the communications channel, i.e. If the fight starts, noone should disturb the player with automatic examines, stats, scores etc. 250ms per command already limits the player to 4 commands per second.
> Shall we start an extra session refining on communication in mume in different dialogs and UI in general?
> Mume often responds in unknown, twisted ways. Like just "Ok.", but was this ok for your command or for something player just typed?
> How to "expect" a reaction", how to "check" command landings?

Outcome: one written concept, decided with the user, and then one owner in the code that every typed line, button, dialog and automatic
read goes through. No code before the concept is decided.

Questions to settle: who owns the channel; the order between the player's lines, buttons and automatic reads; what a fight stops, holds or
drops, trade steps included; the pace; how a reply is matched to its line; what a dialog shows while it waits; what happens when the answer
is unclear or never comes; how a command that costs something is checked before it can be sent again.

What exists (read 2026-12-21):
- ADR 0121: multi-step commands and their replies belong to the core. mumeproto/CommandRunner.cpp runs trades and quiet reads one at a time
  and counts the prompts still owed (`m_owed`), but only the quiet reads use the count; `judge` does not (FIX.1331).
- src/runtime/session/session_gate.gd `auto_wait` (FIX.714) holds automatic commands during a fight in the room and for 5 s of quiet after.
- src/runtime/session/command_sink.gd sends the player's lines; quiet_read.gd the reads; trade_state.gd the trades. Three ways out.
- CombatLines, TradeLines, CharFollowers and CharConsider each keep their own queue of what they expect.

Fact and owner: which line a reply answers; owner to be decided here.

## Acceptance

- The concept answers every question above and is recorded as an ADR with the user's decisions.
- Follow-up tickets name each sender and reader that moves to the one owner; FIX.1331 is fixed by it or before it.

## Validation

The user's word on the concept. Recorded sessions with typed lines between a dialog's commands, a fight's rounds and a bare "Ok." as its test cases.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: a session of its own to work the concept out with the user, if the user agrees.
Blockers / unverified: whether MUME ends every reply with exactly one prompt, and what paces commands on MUME's side.

## Taken over from FIX.1331, 2026-12-22

After a refused cast, practise, list or label the next answer must name its own command; CharConsider keeps its target when a stranger`s line and a prompt come first. Shared topic with the session Game UX/UI, which also has the user`s words on it: one ticket, one ADR, no code before the user decided the concept.
