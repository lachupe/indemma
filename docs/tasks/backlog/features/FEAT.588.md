---
id: "FEAT.588"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
implementers: ["Log Analysis", "log-analysis"]
landed: "984f820b09a0 2026-12-26"
landed_work: "61ef05864fe7"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.588 — Built-in commands still unfinished: one list (colours, how long a notice stays, the form of #show, scripts)
## Goal and scope

The one list of what the client's own commands cannot do yet (the user, 2026-12-09: "Ok, keep one ticket with
unfinished built in commands. add colours, may be review for the #show command, i am not a fan of just #show notice
... scripts support."). A gap found later is added here, never as a ticket of its own; an entry that has a ticket
keeps it and is only named here.

New here, built under this ticket:

1. Colours. `#print` and the showing command take colour words before the text, the eight names the Highlights use
   (green red yellow blue magenta cyan white orange) and `bold`; the game's palette draws them, in every place. A
   first word that is no colour stays text, so today's lines keep their meaning. Powwow's `attr("blue")` is not read.
2. How long it stays. A notice and a banner go after 4 seconds (HighlightNotice.LIFETIME, GroupCalls.BANNER_SECONDS)
   and the player cannot say otherwise. `-for SECONDS`, as `#quick` has it; `-for 0` stays until the same place is
   cleared by name.
3. The form of `#show ZONE TEXT`. The user is "not a fan of just #show notice ...". To review before 1 and 2 are
   built, since they hang on it. Proposal (Fable's, for the user's look): one command per place a player thinks of,
   `#notice TEXT`, `#banner TEXT`, `#status TEXT`, with `#print` staying the Log's; the console's sorted tabs keep
   `#print -to combat TEXT`. `#show` goes in the same branch, the templates rewritten; no second spelling stays.
4. Places a command cannot reach: the floating tells and the fight band; a lasting player-made value on the HUD (a
   counter such as blinded mobs). The places are the UX/UI session's to name (asked 2026-12-09); the command side
   lands here once they are named.

Named here, built under their own tickets:

- Scripts: FEAT.580 (GDScript from the player's own folder, `#gd` and `#script`, off by default).
- `#if`, expressions, `#in` and `#at`: FEAT.545. The blinded-mobs counter needs these and entry 4.
- `#event`: FEAT.541. `#level`, `#mark` and the one line engine: FEAT.456. `#reaction`: FEAT.547.
- Slots holding anything: FEAT.578. `#quick`: FEAT.370 (built, on its branch).

Fact and owner: client.output_zones stays with `src/runtime/hud/output_zones.gd`; no new row.

## Acceptance

- A coloured line can be printed and shown in each place by a colour word.
- A notice can be told how long to stay.
- One spelling per place; `#show` is in no shipped file.

## Validation

The command smoke tests of the engine; quick gate.

## Decisions and evidence

- 2026-12-09, read in the code: `#show` zones are log, comms, combat, group, info, notice, banner, status
  (`src/runtime/hud/output_zones.gd`); the sorted tabs pass ANSI codes through, which is no player's way to colour.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the user's look at entry 3, then build 1 to 3 in one branch after the config tree lands
Blockers / unverified: entry 3 waits for the user; entry 4 for the UX/UI session

## Carried over from FEAT.590 (2026-12-21)

Entry 4, the user, 2026-12-09: "Can he send a message to the combat looks? Can he sent a message to the where the tells appear on the screen? or group tells appear? Can he add a notification himself? blinded mobs counter?" Proposal: #show zones `tells` and `fight`; #gauge NAME=TEXT; needs the user's yes on the places.

## Decision 2026-12-25

User approved replacing #show ZONE TEXT with #notice, #banner, #status, and #print [-to TAB] and building items 1-3 (colours + bold, -for SECONDS / -for 0 / -clear).

## Decision 2026-12-26

User approved Entry 4 (#tells, #fight, #gauge). Implemented #tells (FloatingMessages), #fight (GroupCalls.show_line), and #gauge (GaugesRow in StatusCorner with one-shot ExpiryTimer); gated on 61ef05864f (10/10 Godot smokes, 19/19 Python).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
