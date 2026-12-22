---
id: "FIX.483"
kind: "fix"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
superseded_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.483 — Grey slab door retired as a default way-in: too big, wrong material, does not open (12780, 13351, 12998, 12864); way-in from door name and both rooms' words

## Goal and scope

Grey slab door class (S3 + S4). The user, angry ("once again"; "I thought the grey doors were gone, I thought the entrances epic went through"). The slab is the plank/default door piece: too big, wrong material, and it does not open.

Evidence:
- 12780 Grassy Field beside the Glanduin, north door "bushypath" into an instance: drawn as a rock outcrop + big grey slab door + stone wall; the words say a dense holly thicket with footprints leading in. Needs a thicket way-in (no door leaf, no rock) and a better instance icon.
- 13351 Toppled Stacks (Ost-in-Edhil library), north door "mirdaindoors", Drawn "plank north: hidden in the stone wall": big grey slab + a mossy stone box. A hidden door in a Noldorin stone wall must read as part of the wall (flush carved elven stone leaf), never the slab. Model wish: elven Mirdain hidden stone door (ruined, carved Tengwar, flush with wall) via the model request file.
- 12998 In Front of a Palisade, south door "door" into space:dunlending-hut: Drawn "plank south: crudely made, blackened" so the "plank" leaf kind draws the big slab (tinted dark). Should be a crude gate of blackened sharpened logs in the palisade (the palisade itself looks great).
- 12864 Near an Encampment: grey slab fallback for space:inside-a-small-stone-dwelling (shown portal); see FIX.484.

S3: every door/gate piece has an open state that follows "open exit" (13351 "open exit" -> Ok., leaf did not move; 12998 same). S4: way-in chosen from the door name + both rooms' words (thicket gap, palisade log gate, flush elven stone, rough stone doorway, cave mouth); slab only where the words say a slab/stone door; size by the room (ties to the entrance size class TW14/TW6/MAPEDIT.330).

## Acceptance

- 12780 thicket way-in, 13351 flush stone leaf, 12998 blackened log gate; none a grey slab.
- Count of slab doors standing on doors whose name/words say bush, path, hedge, grass, hidden/stone wall, elven, palisade, log: before -> 0.
- Every door kind has an open state; "open exit" moves the leaf (a test over all door kinds).

## Validation

Census script/test: slab count by door name and words (ratchet down, see FEAT.275), door-open test over all kinds, `tools/quick_gate.sh`.

## Decisions and evidence

Related: FEAT.274 (S1 resolver), FEAT.275 (S2 census), MAPEDIT.330 (Blue Mountains gate size), FEAT.224 / FEAT.144 (door resolver, entrances), TW13 (cave mouth leaf never opens). Queue: after the cave fix FIX.482, then the unlanded entrance branches in order. Source: HANDOVER-2026-11-13.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: count slab doors by door name/words; fix the open state; replace the default piece by words-first choice
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## Merged in 2026-11-17: MAPEDIT.804 (fucking rock slab door 1n, make sure it goes away)

Request 78253b80cec3ce89ad4fafdf23fbbb84, 2026-11-15T00:33:21Z, viewing room 2263 A Well-tended Plain: "fucking rock slab door 1n, make sure it goes away"

Extra evidence room for the slab class (not in the list above): 2263. Outcome: pending when merged.

## Merged in 2026-11-17: MAPEDIT.734 (also north is a DOOR, not a stonedoor. Why do we have this strange default stone slab stan)

Request 95fa851232aa7e1f0dee6c58c7ab50f6, 2026-11-14T16:10:11Z, viewing room 5098 The Kitchen and Stores (space:the-old-castle-of-the-lone-lands): "also north is a DOOR, not a stonedoor. Why do we have this strange default stone slab standing everywhere as default?"

Extra evidence room for the slab class (not in the list above): 5098. Outcome: pending when merged.

Capture rooms: 12780, 13351, 12998

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): fixed/closed by done ticket MAPEDIT.734,MAPEDIT.804

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.797

The retired grey slab door is a model-per-place case. Closed 2026-12-11 in the Track C triage: duplicate of FIX.797.
