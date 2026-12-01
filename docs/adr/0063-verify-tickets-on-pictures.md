# 0063 — No ticket reaches the user's acceptance unchecked: a verifier judges its pictures
Status: accepted
Date: 2026-11-14   Decided by: the user
Tags: acceptance, tests, process

## The user's words
> shitload of broken stuff after the checking of done tickets

> add checking if the fix really works

## Decision
After each package, off-screen pictures of the landed tickets are taken (`tools/verify_tickets.py capture`); a verifier agent
looks at every picture against the user's words and writes a verdict; a pass moves the ticket to the user's acceptance page,
a fail back to fixing with the reason and pictures. A map edit is never marked verified from a green gate.

## Why
Tickets marked done were broken when the user checked them.

## Consequences
The verifier judges the whole room ([0064](0064-judge-the-whole-room.md)). AGENTS.md "Integrate".

## Sources
AGENTS.md "Integrate" (the user, 2026-11-14).
