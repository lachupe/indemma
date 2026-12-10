# 0307 — A profile has one name: the character's name in MUME
Status: accepted
Date: 2026-12-09   Decided by: the user
Tags: ui, profile, start-up   Tickets: FIX.1012

## The user's words
On the start list's Role column, which showed "plays Idwar" beside the profile Idwar:
> "what is the "role" on the player selection dialog at the beginning? I see it has "plays Idwar" for Idwar - makes no sense"

After hearing that a profile kept a name of its own and, separately, the MUME character it plays:
> "We should probably simplify this. There is one name - mume name."

## Decision
A profile has one name, and it is the character's name as MUME knows it. The separate `character` field is gone from the
profile, from the form that makes or edits a profile and from the start list, which has no Role column. The name is set
when the profile is made and does not change afterwards: it is what logs the character in.

A profile written before this decision that holds a `character` takes it as its name when it is read, and the field is
dropped on that read (`ProfileStore.one_name`). Its folder keeps its old slug.

## Consequences
- Two profiles cannot share a name; the form refuses a name another profile has.
- Whoever needs the character a profile plays reads `ProfileStore.plays_of(profile)`, which is the name.
- A profile cannot be given a label different from its character ("my scout"). That is intended.
