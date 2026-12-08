---
id: "FIX.879"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "91a2d3c27842 2026-12-05"
asked_user: "2026-12-08 91a2d3c27842 baa0a5a3894d43eb the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.879 — Ways trial 6 weak views: pale square on a deck (pair-down), eyes inside the hill (land-hole-up), no clear opening in dark shell holes
## Goal and scope

The laptop's FIX.795 trial look (storage/caves/fix795-trial6/sheet-way.png: way-openings b8576bf39 plus main 4a9c203e7, eyes aimed at each way with #cam way) shows fine views (651, 7211, 12926, land-climb-down, cave-rope-up, built-stairs-down, shell-stairs/ladder/slope/trapdoor-down) and some weak ones:
- pair-down: a pale, flat, untextured square on a wooden deck where the way down is: a cover or lid without its material.
- land-hole-up: the eyes stand inside a hill; the opening is not seen (the way's spot under the land, or the capture's eyes).
- shell-hole-down, shell-hole-up (104839), shell-climb-up: dark, no clear opening.
- land-trapdoor-down and 1310-small: the way is a speck far away (the eyes not brought close).

Fact and owner: way.vertical (WayRules), way.lid (WayLid), the drawer RoomWaysBuilder/WayMouth; FEAT.499 #cam way for the eyes

## Acceptance

- Each weak view judged on the combined build bake1204 (it has the branch): a real fault gets its own fix ticket, a capture fault a FEAT.499 fix.
- pair-down's square: drawn with its material or not at all.

## Validation

Captures on the landed build, one view each, close (FEAT.499 #cam way with a shorter distance).

## Decisions and evidence

Caves, 2026-12-04. The laptop's read, not a verifier's. Judged by eye from the sheet only; no room numbers for pair-down, land-hole-up and the shell views beyond trial6's looks.txt.

### Retake on main 570a0b780 (2026-12-04 16:40, eyes 3.5 from the opening; storage/caves/fix879-retake/sheet.png)

Confirmed classes, for round 3:
- A. A stair model over a black pit: 12926 (stairs carved in the soil) and 101290 (a slope cut as steps). The way-kit flight model (StairModel)
  shows its treads as flat slabs with the well's pure-black Dark fill between them, under the open sky. To fix at the well (RoomWaysBuilder:
  a pit under the open sky lined in the way's own material, no black) or at the pool (no open-tread model for a way down in the land).
- B. A pale, untextured wedge on a wooden tree deck: 106703 Creaking Boughs, a slope down (words of the room below) drawn as the bare wedge in
  rock from a deck. A way down from a deck is a ladder or a flight in wood (ADR 0228's deck rule), never a bare rock wedge.
- C. No clear opening in two dark shell views: 104838 hole down, 104839 hole up.
Not faults:
- 12926 with discovery off shows its stairs: its door "darkness" is described openly by the room below's words, so ADR 0145 lays it
  as the door it is.
- The open trapdoor lids standing up (bm-shell, hewn, land-trapdoor views) are @doors open.
- 105508's boulders are the FIX.878 class: a hole on a peeled built plate, plate_fit nowhere.
- 10037: the way up ends in a hill; the eyes see the hill.

### The user's decisions, 2026-12-04 (relayed by the coordinator)
- A (stairs over a black pit): "Cut real holes (Recommended)": the land cuts holes at the near rooms' way openings as
  CaveShellDraw.cut_holes() does, and WayBuilder.throat()'s painting is deleted; its own slice with a package bake, after FIX.905
  (ADR 0247).
- B, the tree deck's way down: "Yes, ladder or rope (Recommended)": ADR 0228 amended, a ladder or a rope beside the deck.

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: after bake1204 lands, retake the six weak views on the landed world and split real faults into tickets
Blockers / unverified: which room each named view is: storage/caves/fix795-trial6/looks.txt

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): Only the pair-down room (106703) was photographed, and it is now fine. The other five weak views named in the ticket have no picture. FIX.905's 104839 views look down with the roof taken off, so no opening shows there either.
Missing view: Use the #cam way eyes, brought close to each way, with light inside caves: 10037 way up (land-hole-up, eyes outside the hill); 104838 way down and 104839 way up (shell-hole), at eye height under or over the opening; 105677 way up (shell-climb-up); 101292 way down (land-trapdoor-down) and 1310 way down (1310-small), eyes close enough that the way is more than a speck.
