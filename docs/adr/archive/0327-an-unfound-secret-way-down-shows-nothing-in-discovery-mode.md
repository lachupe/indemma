# 0327 — An unfound secret way down shows nothing in Discovery mode
Status: superseded by 0504
Date: 2026-12-08, 2026-12-11   Decided by: the user
Tags: doors, secrets, discovery, ways   Tickets: FIX.999, FIX.969, FIX.980   Refines: 0039, 0297

## The user's words
> Not sure. Cover it with some patch or similar texture?

(2026-12-08, first answer, taken as a direction until a picture was judged.)

> It is very mixed. I'd go for not showing anything. In this case, btw, I do not see the exit down at all. Seems like a bug

(2026-12-08, tools/accept.py 2026-12-08-2309, after seeing the pictures; this one decides.)

## Context
An unfound secret way down was built but its cover was no readable marker: at 10042 no cover showed (buried by land drawn higher,
FIX.969), at 113197 a small slab lay beside the marked spot. FIX.999 asked what an unfound secret way should show.

## Decision
- With Discovery on, an unfound secret way down shows nothing at its spot: no marker, patch, slab or hint. A secret stays secret.
- The patch idea of the first answer is dropped.
- Once found, and always with Discovery off (ADR 0297), the way is drawn as the way it is, never buried by the land.

## Why
"I'd go for not showing anything." The pictures judged "very mixed".

## Consequences
- No cover is built to be seen for an unfound secret way down; what `RoomExits.hidden_down` / `cover_until_found` draws for it is removed or
  made invisible by the one owner of the cover. Nothing new is built for FIX.999.
- The "no exit down seen at all" part of the answer is a bug of the found or Discovery-off state: FIX.969 (a plate buries a way's top)
  and FIX.980 (the found set-up) own it.
- Refines 0039 (concealed look) and 0297 (Discovery's cover): in Discovery mode the concealment of an unfound way down is total.

## Sources
tools/accept.py 2026-12-08-2309; FIX.999; FIX.969; FIX.980.
