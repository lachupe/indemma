# 0015 — A single unseen room's look is decided from its words, not asked, and kept out of tests
Status: superseded by 0508
Date: 2026-10-14   Decided by: the user
Tags: process, tests, rooms

## The user's words
> I do not know it. I do not really care until I see it in the game. Get it off tests, make it lid, cellar - whatever you want. I do not want it breaking tests every second time.

## Context
The user was asked about the Bear Market (113272) for about the fifth time.

## Decision
For one room's sky, lid or cellar choice, pick the reading that fits its words and neighbours, record why in the
commit, and move on. No test asserts an individual room whose classification is still moving; test the rule or the class.
A room goes to the user only once they have seen it in the game.

## Why
Questions about unseen rooms cost the user's attention and get no useful answer; a test naming one unsettled room goes
red whenever its readings change.

## Consequences
Supports [0021](../0021-tests-guard-rules.md).

## Sources
The coordinator's notes, 2026-10-14.
