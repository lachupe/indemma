# 0486 — Every MUME character has one profile under its MUME name; offline characters are a kind of their own
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-12-09 to 2026-12-12)   Decided by: the user; points marked "worker's call" by the FEAT.595 worker
Tags: ui, profile, start-up, client   Tickets: FIX.1012, FIX.1015, FEAT.595, FIX.1113
Replaces: 0307, 0309, 0333, 0338

## Evidence
- 2026-12-09: "There is one name - mume name." "Mume characters data should be base for the profile - side, sex, class to an extent."
- 2026-12-11: "pure offline chars, which do not cross with the real ones, may be nameless".
- 2026-12-12: "either he imports from other profile or he imports built ins."

## Decision
**MUME characters**
1. A profile has one name, the character's name as MUME knows it, set when it is made and never changed. Two profiles cannot share a name, and no label differs from the character. (from 0307)
2. A character in the game always plays its own profile, whichever way the login went. Once MUME names the character its profile is played and a profile of another name is left. The name counts until the character leaves the game. (from 0309)
3. Where the character has no profile, one is made from what MUME says: name, race with its side, subrace, and class where the account list gave it. From the character select the creation form opens first, filled, for what is ours (body, picture, way of playing, what to copy). On a login that never passed the select no form interrupts the game: the profile is made at once and one line says so. (from 0309)
4. What MUME says wins over what the profile holds, sex included where MUME sends it; the body follows where the old one does not fit. A race that fits MUME's word stays (MUME calls both Men and Black Númenóreans "Man"). What MUME does not say stays ours: the picture, the way of playing, every client setting. Character-level settings hang on the same name. (from 0309)
5. `--no-profile` still plays without a profile. (from 0309)

**Offline characters**

6. A kind of its own with one owner of the answer. Its key is `offline-N`, never made from a name, so it shares no folder, config file or action bar record with a MUME character. It never appears where MUME characters are listed or looked up, and a MUME login never takes or corrects one. (from 0333)
7. It may be nameless, shown as "Nameless". A name is letters only, and two offline characters may not share one. (from 0333)
8. Play offline with no offline character opens the wizard at once; with some, it lists them, with "New offline character…". The wizard asks what profile creation asks (the name optional), then the config step, then plays the character. (from 0333)
9. Playing a MUME character offline stays, behind "MUME characters…" as a separate list with its own heading (worker's call). Profiles made from Play offline before 2026-12-11 are MUME profiles. (from 0333)

**The config step, the same for every new character**

10. "Import from" has two choices: "Built-in templates" (the default) and "Another profile" (any MUME profile or offline character). There is no keys layout selector. The new character's file is `#include core` and its class template. (from 0338)
11. Templates: a class file or none, with ticks for its parts (aliases, bindings, variables, action bar cells). Another profile: ticks for the seven parts and map knowledge. (from 0333)
12. The palette and the window layout are client-wide, so the wizard does not set them; core is shared by every character (worker's call). (from 0333)

## Why
Offline characters "do not cross with the real ones". The extra key layouts confused, and only the shipped default is wanted. (0333, 0338)

## Consequences
The files and templates: ADR 0480. The keys: ADR 0483.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0307 | 1 | Reading an old `character` field once: code detail, in docs/current. |
| 0309 | 2 to 5 | The removed lines "Not acted on yet": done. |
| 0333 | 6 to 9, 11, 12 | Keys layout in the config step, templates warrior or mage only: 0338 and the later starters. |
| 0338 | 10 | "Only the shipped keys": ADR 0483. "No shipped includes": ADR 0480. |
