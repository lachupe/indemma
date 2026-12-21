# 0359 — Personal rules are player imports and starter controls are editable
Status: superseded by 0480
Date: 2026-12-14   Decided by: the user
Tags: input, ui, client   Tickets: FEAT.619   Amends: ADR 0148, ADR 0304 item 5

## The user's words
> Split MY config files and DEFAULT config files we want to provide.
> Actually move my files into some folder, where I can import them from as a normal player would.
>
> Why can't we allow rebinding the "fixed" bindings?
> Lets setup a proper and meaningful default settings we actually ship.
> All MY aliases "cma" "a" "qd" - whatever, do not make sense. They are purely my, and my old habits.
> Even my closest friends used different aliases.
>
> So we should not clutter and keep only the most required aliases.
> Or alises that will provide guidance.

> And bindings of course

## Context
The first core and class files used to install one player's shortcuts and automatic reactions. Class keys took
function keys from action bar cells. Several command line and camera controls bypassed the binding editor.

## Decision
Keep personal rule files outside the distribution. A player can import shared rules into core and class rules into
the current character. Retain the three levels and copy-once semantics of ADR 0305. A new starter teaches door
names and group chat. Class examples are movable buttons. The system owns the starter keys and no template
reassigns them or reacts to MUME messages.

List the command line shortcuts and camera gestures with the other bindings. The command line has its own
context so history does not take arrow keys from other text fields. Let players assign function keys and the
shortcut to Settings. Keep typing available and require a mouse button for a drag.

## Why
Two players can have different meanings for the same short word. Each should choose what to import.

## Consequences
This replaces the personal content requirement of ADR 0304 item 5 and the input exceptions of ADR 0148 for these
controls. Player copies already on disk stay theirs. The mouse route to Settings still allows a reset (ADR 0236).
