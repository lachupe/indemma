---
id: "FEAT.759"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a HUD smoke: one press of the look button sends one look, nothing sends it by itself; crowd_smoke: a look that changes nothing moves nobody"}
topic_plan: "self"
fast_check: "the button's HUD smoke"
deep_check: "crowd_smoke, combat_smoke"
implementers: ["ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c"]
blocked_on: "user"
---

# FEAT.759 — Look in a fight: a look button, and who fights whom read from its lines
## Goal and scope

Request (the user, 2026-12-24, in the crowd review):
> Look always shows who is fighting whom, this is why I personally often spammed it in the fights.
> It is however dangerous to allow you to spam something in fights.
> So, probably, we just need the same look button and react to look results.

Outcome: a look button at hand in a fight, one `look` a press, never sent by the client itself. What the look says of who fights whom updates the battle line at once.
Depends on: FIX.1640 (a look must not reshuffle the crowd).
Constraints: no automatic look. FEAT.490 (PK switch) and MUME's rules on client-computed actions. MUME text is parsed in the shared C++ libraries only.

Plan: [combat track](../../../plan/combat-track.md)

## Acceptance

- One press sends one `look`; nothing sends it by itself.
- After a look everyone engaged stands by the one he fights.
- A look that changes nothing moves nobody.

## Validation

Not chosen yet: a fast headless smoke on made-up floors per acceptance line, set with tools/task_index.py route at pickup.

## Decisions and evidence

- The user, 2026-12-26: "Look button is pressed by a used, command goes out result comes back. The view is adapted as info comes in, if there are changes". The button sends the look; the view follows Room.Chars. Not proven: that a look makes MUME send what Room.Chars lacks.

- Room.Chars already carries `fighting` for everyone and is what the client uses. The lines "X is here, fighting Y." are not parsed (protocol spec).
- First step: compare the two over a recorded fight. Build the reading of the lines only if Room.Chars proves late or incomplete.
- Keypad 9 sends `look` today.

## Handoff / resume

Updated: 2026-12-24, Europe/Berlin
Commit: none
Implemented: none
Validation: none
Next action: pick up in the order of the plan
Blockers / unverified: the open points above

## Independent review 2026-12-25 · bd251605f890 · indemma-reviewer (fresh context)

- reviewer: indemma-reviewer (fresh context)
- model: opus
- day: 2026-12-25
- sha: bd251605f890
- verdict: land
- check: fight_prompt_smoke, crowd_smoke
- remaining: compare the look lines with Room.Chars over a real recorded fight (tools/look_compare.py on probe/759-look-compare); read the lines only if Room.Chars proves late or incomplete
- source: storage/topics/crowd-review-1224/review-759.md
- recorded_by: ad9bcf0a-1fcb-512e-b5d0-e8c6036e593c

## State 2026-12-26

The button landed 2026-12-25 (7f443584cd, bd251605f8 on feat/759-look-button) and is in the game folder. Open: whether a look tells more of who fights whom than Room.Chars; it needs a real recorded fight and the user's OK to read the recording (asked 2026-12-26). No branch is in work.

## Question for the user

- Press Look a few times in a real fight on the laptop; may a script then read that recording? It sends back counts only, no names and no text.

## The user's answer 2026-12-26

Pressing Look in a real fight: "Not done yet, we will". Ask again before a script reads the recording: the answer does not say so.

## Note 2026-12-30

The user, 2026-12-30, asked whether a script may read one recorded fight (counts only, no names or text): 'I did look in fightbyesterday, laptop might have shipped it. Agronom fighting werewolfs and vines'. So the 29 Dec recording of that fight may be read for counts; find it (the laptop may have sent it).
