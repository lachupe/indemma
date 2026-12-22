---
id: "FIX.424"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.424 — A growth way's gap has no growth either side of it in the bake (1552 east), for P2.2
## Goal and scope

FOR P2.2 (FEAT.67, the bake's sides: `bake/side_compose.py`, `bake/side_pieces.py`). Found by the verifier of 2026-11-09 (main e76838d97) in
`tests/growth_doors_smoke.gd`, since removed because it pinned four rooms of today's map; the rule it held is FIX.402's and stays wanted.

In the game: Dense Vegetation (1552), east, "branches" into the Dark Grove, a secret way through growth. Standing at the gap the player sees the
leaves of the door and no growth at all either side of it: the bake laid no thicket, tree, tuft, mound, reed or log pieces on the edge either side
of the gap (0 on each side). The way through the growth reads as a lone bush in bare ground. The other three doors that test held (5174 north,
105399 east, 111768 west) did stand with growth either side on that run; only 1552 east failed.

Likely place: the bake's growth on an edge that is a secret exit ("branches") is dropped, or the kind of the neighbours across the gap is
not read as growth, so the band that should flank the gap is empty.

## Acceptance

- Rule, on any map: where a way through growth (a door or an opening whose family is growth) is drawn by the bake, growth stands on both sides of
  its gap: pieces of growth on the edge either side, the nearest at the gap's edge, the outer reaching past 4.5 units from it, each at least 1.9 tall.
- Rule test for the bake side on synthetic data (a python test beside the other side tests, tests/test_side_*.py): a made-up edge between two
  growth rooms with a secret growth way in the middle (the 1552 shape), one with an open growth way, one with a named door of growth; for each,
  the bake's pieces for the edge hold growth pieces with positive width on both sides of the gap, the nearest within 1.8 of the gap's edge and the
  farthest at least 4.5 out. No room id of the real map in it.

## Validation

The new python test; then the plain quick gate. The bake check on the real map is the landing package's.

## Decisions and evidence

See FIX.402 (the same family of reds), the removed test's last log in .git/verifier/runs/e76838d97/map/growth_doors_smoke.log.

Diagnosis (2026-11-09, fix/67-verifier-reds): no fault in the bake. 1552 east is a way between two frames (the Dark Grove stands in a local
frame), which S4c C1 (bake/side_portals.py) splits into ways of one face each, keyed by the face alone ("1552:east|"); SideDraw finds that
key first (SidePieces.key_of()). The removed smoke read the bake's pieces through tests/baked_side.gd pieces_of(), which looked them up by the
EDGE's key ("a:dir|b:dir") only, so it found none. Read by the face's key, the store's bake (main 2026-11-09) holds 18 growth pieces on the
side, from one corner to the other: enclosure thickets at 6.5, 4.0 and 2.5 units south of the middle and 4.0, 6.3 and 7.5 north of it (most
1.7 to 1.9 tall), two hero thickets 2.9 and 2.2 tall (one about 1 unit from the middle), tufts between. A secret way's run stands whole (the
user's D4: a secret is not framed), so there is no gap to flank; the leaves the room hangs read as a screen in the growth. baked_side.gd now
reads by SidePieces.key_of() (fix/67-verifier-reds), so a smoke reading a face-keyed way sees what SideDraw draws. Left open for the owner:
whether a secret growth way's flanks should reach 1.9 (most enclosure pieces here are 1.7 to 1.9).

## Handoff / resume

Updated: 2026-11-09
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: diagnosis only (the reader's key, tests/baked_side.gd, on fix/67-verifier-reds); no bake change
Validation: the store's side_pieces.bin read by the face key (probe, scratch)
Next action: the owner closes it, or asks for taller flanks on a secret growth way (a bake change)
Blockers / unverified: owner is the P2.2 session

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record: diagnosis only, owner may close; side stage rewritten (FIX.775/793); none found
