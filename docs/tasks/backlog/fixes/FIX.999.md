---
id: "FIX.999"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.999 — An unfound secret way down shows nothing readable at its spot (10042: no cover at all, 113197: a small slab beside the marked spot): what should an unfound secret show
## Goal and scope

The user, 2026-12-08, on the FIX.969 redo pictures: "there is a red circle, but apparently it is hidden again". An unfound secret way down is built but its cover is not readable as anything: in 10042 no cover shows at all (buried by land drawn higher; FIX.969's diagnosis), in 113197 the small grey slab lies just below the marked spot and is barely a marker.

This ticket is the question and what follows from it: what should an unfound secret way show? Nothing at all (a secret stays secret), or a readable hint (a trodden patch, a worn slab, a different stone)? The decision is the user's (ADR 0039 says the way is built but invisible and only a cover slab marks the spot). Until it is decided, nothing is built; when decided, the cover is drawn at the way's spot in both cases (never buried), by the one owner of the cover (`RoomExits.hidden_down`, `cover_until_found`).

Fact and owner: the cover of a hidden way, `RoomExits` (`cover_until_found`).

## Acceptance

- The user's decision recorded (an ADR).
- What the user chose shows in 10042, 113197 and a third of the 176 off-plate down stairs, at the way's spot, never buried by the land.

## Validation

Pictures from the shots session (the marked-spot top view and a low view), with the secret unfound; FIX.980's found set-up for the found state.

## Decisions and evidence

- Pictures: `<storage>/fix969/redo/`. Related: FIX.969 (the unheld plate buries a cover: 176 of 395 down front stairs), FIX.980, FIX.795 step 5, ADR 0039.

## The user's answer (2026-12-08)

"Not sure. Cover it with some patch or similar texture?" Taken as the direction until the user judges a picture: an unfound secret way's cover is drawn as a patch of ground or texture that is similar to the land around it (readable on a close look, not a bright marker), at the way's spot and never buried by the land (the cover's top lies above the land there). The cover's look is the user's to judge on pictures after it is built; the choice "nothing at all" is dropped for now. Needs an ADR when built (what an unfound secret shows).

## Answer 2026-12-08

The question: An unfound secret way down: show nothing, or a readable hint at its spot (a worn slab, a trodden patch)?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> It is very mixed. I'd go for not showing anything. In this case, btw, I do not see the exit down at all. Seems like a bug

## Decision 2026-12-11: closed, recorded as ADR 0327

The user's later answer of 2026-12-08 (2309) decides, not the first ("patch"): an unfound secret way down shows nothing in Discovery mode. ADR 0327 records it; no cover is built to be seen. The "no exit down at all" part is a bug of the found / Discovery-off state: FIX.969 and FIX.980 own it. Closed without a new question (trackc-decide-1211).
