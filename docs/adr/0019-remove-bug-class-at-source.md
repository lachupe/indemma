# 0019 — Remove a class of bug at its source; never fix one case at a time
Status: accepted
Date: 2026-10-17; restated 2026-11-03, 2026-11-13, 2026-11-22   Decided by: the user
Tags: process, architecture, bugs

## The user's words
> we should work on the actual code and system and harness it to not produce the bugs ... Instead it looks like purely manual - lets look around, find a bug and fix that one specific issue only. And then I start the application and see about 10 obvious cases of blatant issues everywhere.

> Lots and lots of bugs. Please orchestrate fixing of the bugs. Try to dig for the root cause.

> things I've found very likely are not one of a kind, we need systematic fixes, not in place workarounds.

> fix the broken mechanics, so that all of the issues disappear

## Context
Half a weekly budget went on captures, adviser rounds and per-case fixes on top of a half switch (two ground systems side
by side). On 2026-11-13 the same mistakes recurred: culture defaults beating the room's words, blocked sides turned into
rock, fallbacks placing pieces where they cannot stand, water levels from the "highest reach".

## Decision
When a kind of bug appears, find its source and remove it in code: one API, the old path deleted, a contract test that
forbids the old way (ratchet to 0). Never stage a switch so that two systems coexist. Fix one rule per root cause in the
bake, each with a census or verify check, not per-room patches. A hand statement that does not move the bake is a mechanism
fault: find the stage that reads it. Ground and walls classes are fixed by a map-wide detector kept as a ratchet.

## Why
Per-case fixes leave the source alive, and the user finds the next ten.

## Consequences
AGENTS.md principle 1. Old client fallbacks are deleted, not gated ([0034](archive/0034-one-mmapper-version.md)).

## Sources
The coordinator's notes, 2026-10-17, 2026-11-13, 2026-11-22; AGENTS.md "Principles".
