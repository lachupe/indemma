# 0309 — Every MUME character has a profile; MUME's data is its base
Status: superseded by 0486
Date: 2026-12-09   Decided by: the user
Tags: ui, profile, start-up, client   Tickets: FIX.1015

## The user's words
> "I just started release. I get this window above to either login mume or play offline.
>
> When i log in mume, i somehow skip profile dialog. So there is no profile and this is not correct.
>
> Mume character should be linked with profile. Mume characters data should be base for the profile - side, sex, class to an extent.
> Then settings on our side.
> If player logs in with some char, he needs a profile for it, with cleint settings (align with Builtin Client session on this)
>
> If i first create an offline char and add some settings, they should be overridden,m when this char logs in mume later."

## Decision
- A character in the game always plays its own profile, the one with its name (ADR 0307). Whichever way the login
  went (the client's character select, MMapper's remembered login, a session already playing), once MUME names the
  character its profile is played; a profile of another name is left.
- Where the character has no profile, one is made from what MUME says: the name, the race and with it the side, the
  subrace, and the class where the account list gave it. From the character select the creation form still opens
  first, filled from the character's row, for what is ours (body, picture, way of playing, what to copy). On a login
  that never passed the select no form interrupts the game: the profile is made at once and one line says so.
- What MUME says wins over what the profile holds. A profile made offline with another race, side or class is
  corrected when its character logs in, and its body follows where the old one is not of the new race. A race that
  fits MUME's word stays (MUME calls both Men and Black Númenóreans "Man").
- The sex is MUME's too, since MUME's news of 2026-12-09 ("Added `sex` as a field to GMCP Char.StatusVars to better
  enable portraits"; the user the same evening: "GMCP now supports \"sex\" to better support portraits"): the profile
  takes it and its body is chosen again for it. Where MUME sends none, the profile's own stays.
- What MUME does not say stays ours: the picture, the way of playing and every client setting kept in the profile.
- Client settings of the character level (ADR 0305) hang on the same name.

## Consequences
- The line "Profile X: MUME calls the character Y. Not acted on yet." is gone; so is "No profile plays X".
- The name MUME gave counts from the moment it is said until the character leaves the game (the account menu, rent,
  quit, MUME or the link gone), so a name remembered from the last character switches nothing.
- `--no-profile` still plays without any profile.
