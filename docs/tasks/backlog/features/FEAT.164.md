---
id: "FEAT.164"
kind: "feature"
status: "done"
priority: "P2"
area: "review/bake"
legacy_id: "FEAT.164"
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.164 — BAKE.5 verdict 1 — bridges' arches and held decks: computed once by the bake on the final land, read by the client
## Goal and scope

Verdict 4 of draft BAKE.5 (FEAT.133; indemma-knowledge `proposals/review-2026-10-28/bake/tickets.md`, "Ship verdicts, not
rules"), the first landed: a bridge's arch was a rule on both sides, `bake/settle.py` (computed at the settle, only
counted) and `MapLayout.arch_of()`/`deck_held()` with hand-copied `BRIDGE_CLEARANCE`/`ARCH_LEAST`. Now the bake decides
once, on the final land, and the client reads the verdict.

## Done (branch feat/bake5-arch-verdict)

- `bake/settle.py` `deck_held()`: the rule MapLayout.deck_held() was (a bank across a way of the deck in a space of its
  own, not one anchored on the bridge; or a hand's bridge over a dry room with no room beside it off the river's course; a
  vessel afloat never). `bake/fine_stage.py` writes `river` and `held` into each bridge's heights.json `fixed` entry.
- `settle.arch_verdicts()`, called in `planes_faces_stage.run_in()` just before the held world folder's flush (BAKE.3 step
  2a: heights.json's one final writer): each such bridge's `arch` on the final floors (its fixed floor against its river's
  reach level, else its floor), `BRIDGE_CLEARANCE - clear` where held and short by more than `ARCH_LEAST`, else 0.
- The client: `GroundHeight.deck_arch(id)` reads `fixed[id].arch`; BridgeArch, the room dossier and the walk use it.
  `MapLayout.arch_of()`, `deck_held()`, `BRIDGE_CLEARANCE` and `ARCH_LEAST` are deleted.
- `tests/test_arch_verdicts.py`: the rule on a made-up settle, the arch on final floors, and no copy left in map_layout.gd.

## Ships with the next release

The shipped heights.json has no `arch` yet: until a release bakes it, every deck is drawn level (three bridges arched on
the shipped map: 2434 Hobbiton's Bridge over the Water, 110559, 113774). The release that lands this must be baked from
this code.

## A low arc (branch fix/bridge-arch, 2026-11-12)

The user at 110559 Narrow Stone Bridge ("Bridge arch is like twice higher than it should be"; its words: "describes a low arc"). The
cause: arch = BRIDGE_CLEARANCE (5) less the held deck's clearance, and 110559's deck stands 0.37 over its river's surface (110702's
reach level 0; the bed is about -1.6, not read), so it rose 4.63 on a 16-unit deck. The surface was already the reference; the height
was the constant. Now `settle.arch_rise()`, the one rule (arch_verdicts() and settle_surface()'s count, which read the bed before): toward
BRIDGE_CLEARANCE, at most ARCH_SPAN_SHARE (an eighth) of DECK_SPAN (16), at least what keeps the crown's underside (DECK_UNDERSIDE 0.7)
BRIDGE_CLEARANCE_MIN (1.5) over the water. On the shipped land: 110559 4.63 -> 2.0, 2434 3.24 -> 2.0; 113774 has no river under it in
the shipped heights.json (no verdict, level). tests/test_arch_verdicts.py: the rule over any clearance, and on the shipped world every
arched deck's crown underside clears its water and no land stands in the river under it.

Not this branch: 110559's north and south sides still carry 31 and 26 `block` pieces (side_pieces.bin, edges `110559:north|`,
`110559:south|`, up to 3 over the deck): E1 treats the words' "low walls that rise on either side" as a stated closure, but they are the
deck's parapet, which the bridge prop draws. Proposed: a bridge's sides along its deck are drawn by its prop (as a city draws its own
walls); side pieces lay nothing there.

## Handoff / resume

Updated: 2026-10-29 (Europe)
Validation: trial release bakes from main ac2bdc8c9 and the branch (storage/tmp/arch5): compare.py differs only in
heights.json (`river`, `held`, `arch` added to the 34 bridges over a river, nothing else), planes_faces.json (`arches`,
timings) and manifest.json (code hashes). The runtime on each trial: the old arch_of() on main's gives 2434 3.1084,
110559 4.9539, 113774 2.996; deck_arch() on the branch's gives 3.1084, 4.9539, 2.9984 (113774 +2.4 mm: the bake's river
floor is the room's heights.json floor, the old rule sampled the land at the rect's middle); the branch's code on main's
trial (no verdict) arches none. room_fingerprint --kit (and --around the three bridges) 0 of 3005 / 2817 rooms differ;
space_dump --all 0 differences (the fingerprint does not see BridgeArch's bend). Python deck_held() on the shipped settle
input holds the same 3 of 34 bridges as MapLayout.deck_held() did.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 932432377 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-12: 932432377 (old history, came over with the import aed458f614 of 2026-12-01). The bake settles the arch and the held deck (bake/land/settle.py), the game reads them. Open: an independent review and the named check (tests/bridge_arch_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
