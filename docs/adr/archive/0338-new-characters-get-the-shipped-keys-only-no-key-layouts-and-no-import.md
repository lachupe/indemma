# 0338 — A new character imports from the built-in templates or another profile; only the shipped keys exist
Status: superseded by 0486
Date: 2026-12-12   Decided by: the user via the coordinator
Tags: input, ui, profile, client   Tickets: FIX.1113   Amends: ADR 0333 (the config step's keys layout), ADR 0305 (the shipped includes)

## The user's words
> "Keys layout "default" only, i dont know the other options"

> "No, every character has existing selector, either he imports from other profile or he imports built ins. There is an additional selector here though - with default some keypad F3 or something. This one is unnecessary, we only have default shipped settings and shouldnt have more"

## Context
The character setup page offered "Start from" with Defaults, My profile, Another profile and Templates, and a keys
layout selector (the shipped keys, keys-classic, keys-f3-target) whose choice became an `#include` line.

## Decision
- "Import from" has two choices: "Built-in templates" (the default for every new character, online and offline) and
  "Another profile" (any existing MUME profile or offline character).
- There is no keys layout selector. The game ships the default keys only: no shipped include files of other layouts
  (keys-classic and keys-f3-target are deleted). A new character's file is `#include core` and its class template.
- The include mechanism of ADR 0305 stays for the player's own files (`config/include/NAME.txt`).

## Why
Not recorded beyond the user's words: the extra choices confused, and only the shipped default is wanted.

## Consequences
ADR 0333's keys layout in the config step is gone; the rest of 0333 stands. The decision "older direct-combat bindings
belong to keys-classic" no longer holds: those bindings are not shipped.

## Sources
FIX.1113; the coordinator's relay of the user's answer, 2026-12-12.
