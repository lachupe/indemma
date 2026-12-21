# 0034 — One MMapper version everywhere; delete the client's fallbacks for older MMappers
Status: superseded by 0470
Date: 2026-11-03   Decided by: the user
Tags: mmapper, protocol, architecture   Tickets: ARCH.8

## The user's words
> We run the same version of mmapper, this is not really required

## Decision
The client keeps no MUME-text reading "for an older MMapper"; when a package replaces a text reading, the old reading is
deleted in the same change or right after, not gated.

## Why
The user runs one MMapper build everywhere, and two paths side by side break [0019](../0019-remove-bug-class-at-source.md).

## Sources
The coordinator's notes, 2026-11-03.
