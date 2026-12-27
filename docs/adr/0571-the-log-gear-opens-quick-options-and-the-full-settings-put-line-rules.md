# 0571 — The Log gear opens quick options and the full settings put line rules last
Status: accepted
Date: 2026-12-27   Decided by: the user
Tags: hud, log, settings   Tickets: FEAT.831

## Evidence
The user in the UX & UI review on 2026-12-27 asked for “quick access to options” like the Room Info gear and “the lines gagging down below”.

## Context
The command gear opened a large dialog. The rules table preceded even the full screen transcript switch.

## Decision
Open a compact popup at the command gear in either mode. Apply the common switches immediately. Keep the complete dialog available from the popup and Settings. Put everyday controls first and the line rules last.

## Why
A player can change the way text appears during play without searching through the rules.

## Consequences
Replaces the gear clause of ADR 0491 rule 10. ADR 0554 still governs Ctrl+L and the full screen preference. The popup and full dialog use the same setting owners. ADR 0565 still governs automatic commands.
