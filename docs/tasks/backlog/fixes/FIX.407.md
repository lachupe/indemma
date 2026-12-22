---
id: "FIX.407"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.407 — place_by_hand apply refuses a space or line newly added to an already-applied spec (reads it as removed by a hand)
## Goal and scope

`tools/place_by_hand.py apply` cannot add an entry to a spec it has applied before. FIX.256's one rule (`refuses()`): an entry the
layer lacks, once the layer carries the spec's tag, "was removed by a hand", so it is refused and only `--force` takes it; but
`--force` also takes every other refused entry, i.e. overwrites newer hand work elsewhere in the same spec. FIX.256 named this as a
limit ("Re-applying a spec extended since its first apply needs `--force` for the new entries"). Met in FIX.406 (2026-11-08): adding
`space:the-river-bottom` (display instance, MAPEDIT.460) to tools/place_by_hand/tharbad.json was refused, and --force would also have
taken space:the-inner-yard's newer hand work; the entry was written into data/overlays/layout_hand.json by hand in the tool's form
(`check --drift`: none). The same holds for a room line or a room field new to an applied spec.

Class fix: the layer records no history, so the apply must remember what it wrote. Tell "the spec never wrote this" (new: add it)
apart from "the spec wrote it and the layer no longer holds it" (a hand removed it: refuse, as now).

## Acceptance

- A spec extended after its first apply: `apply` adds the new space, room line and room field without `--force`.
- An entry the spec wrote before and a hand removed since is still refused (FIX.256 unchanged), and newer hand work on other
  entries is still kept.
- Specs applied before the fix keep today's behaviour for every entry they hold now (no hand removal re-added by the change).
- Tests on a made-up spec and layer (tests/test_place_by_hand.py): added entry written; removed entry refused; both in one apply.

## Validation

`python3 -m unittest tests.test_place_by_hand`; `place_by_hand.py check --drift` on every spec reports nothing new; the plain quick gate.

## Decisions and evidence

Found in FIX.406 (fix/406-river-bottom, efbb9f208: the layer entry written by hand, its reason in FIX.406's record).

Fix (fix/407-applied-manifest): each apply lists what it wrote in tools/place_by_hand/applied/<spec name>.json ("spaces <id>",
"rooms <room> <field>", in the spec's own ids; one file per spec so that map-edit branches applying different specs never meet in
one file). `refuses()` is unchanged; apply asks it with `applied` true only for an entry an apply wrote (or for every entry where the
spec has no list yet: FIX.256's rule as before). A dry run and `check --drift` write no list. Bootstrap (2026-11-08): the 100 specs
that can be applied each list everything they state today, so a gap that exists now still reads as a hand's removal and nothing a
hand removed comes back; only entries added to a spec after this are new. grey_havens_city.json's three lines without a `room`
(which apply cannot write) are left out of its list.

## Handoff / resume

Landed on main c0cf93eff (checked 2026-11-09 by git log --grep; records pass). A test guards it, so done.

Updated: 2026-11-08 (Europe/Berlin)
Commit: fix/407-applied-manifest
Implemented: the list and its use in apply; tests (1)-(4) in tests/test_place_by_hand.py
Validation: tests.test_place_by_hand 16 OK; check --drift: the branch and main print the same over the 22 specs both runs reached (main reached 95 of 100; drift applies with --force, which never consults the list); grey_havens_city.json now reported "cannot be applied" instead of stopping the run (its lines without a `room`, KeyError)
Next action: none
Blockers / unverified: none
