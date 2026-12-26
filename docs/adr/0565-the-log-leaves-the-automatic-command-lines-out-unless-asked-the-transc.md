# 0565 — The Log leaves the automatic command lines out unless asked; the Transcript carries them
Status: accepted
Date: 2026-12-26   Decided by: the user
Tags: hud, log   Tickets: FIX.1970

## Evidence
The user, 2026-12-26, on the Log window: "this messages about auto examines, equipmentauto etc are not needed in this
window". The user, 2026-10-15: "Background looks should not show up in log or popups. I'd like to know they are running
though. Maybe add a line in the log" and "Maybe this log belongs to a special 'filter me out' option later."

## Context
FIX.213 wrote one "(auto: source)" line in the Log for every command the client sends by itself; FEAT.36 added the
switch that leaves them out, off by default; FIX.454 kept them in the Log.

## Decision
The switch is on by default: the Log shows no automatic command line until the player asks for them (Log menu, View,
Settings, all or by source). Each line is also written in the Transcript, where it stays whatever the switch says. A
setting saved before this decision said "all shown" only as the default, so it is not read as a choice.

## Why
The newest words take the lines out of the Log window. The older wish to know what runs is met by the Transcript and by
the switch.

## Consequences
Revises where FIX.213's lines are read, and FIX.454's note that they stay in the Log. The room card's Drawn/Missing
lines are untouched.

## Sources
FIX.1970, FIX.213, FEAT.36, FIX.454.
