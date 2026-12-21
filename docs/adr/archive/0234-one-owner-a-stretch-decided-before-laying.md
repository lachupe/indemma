# 0234 — One owner a stretch of a side, decided before laying; a miniature or instance behind a stretch always owns it
Status: superseded by 0505
Date: 2026-12-03   Decided by: the user via the coordinator (option (A); (B) refused per Fable's review); the user (the miniature rule)
Tags: bake, sides, walls, miniatures   Tickets: FIX.793, FIX.799

## The user's words
> It just is a bit more complicated sometimes - there might be a miniature or instance logo behind. In this case the miniatore or instance should always take ownership though

(Said of "one owner for each stretch of a room's side", the design as the coordinator described it.) The work rules behind it:

> Just push for stabilization as hard as possible. CLose unfinished work when needed for stability, fix root causes.

> refactor, not per-case fixes

> I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.

## Context
Two keys on one line (twins on one rectangle, two lone faces back to back, a room drawn inside another's rectangle, a frame's rest) each
laid their whole stretch, so one stretch carried two to six courses (FIX.793; the user on 116335: "Double walls. or actually quadrupple of
walls"). S4a laid every layer, then side_stretches.owned() took the losers' stones away: lay twice, then delete (Fable's review,
2026-12-03), which brings the double wall back with every new layer.

## Decision
- One decision point: side_stretches.plan(), asked before anything is laid. Each stretch of a side's line has ONE owner; every other key
  lays round it. Nothing laid is taken away afterwards by anyone; side_stretches.owners() on the laid pieces only checks (T10).
- (A) candidates, then owners: each key's course is a pure function seeded by its key that returns its candidate stones (after footing,
  water and the mouth trims) without touching the stage's pieces; plan() chooses owners on the candidates' standing cover, and only the
  owners' candidates are laid. city_ring's towers and gates take part in the same plan (a `taken` span where their footprint is known
  before laying, else as candidates).
- How it is built (FIX.793 S4b): side_pieces.prepare() (records, frames, holds), candidates(c, key, given) (pure; its own retries inside;
  it returns its side outputs and writes none), commit() the one writer of a key's pieces. Rings: city_ring.plan_ring() before any key,
  a gate tower's footprint a span the gate rooms' sides lay round (tower_spans()), the gate side keeps its kit door, a stone ring's gate
  side lays no enclosure course; place_rings() decides on the candidates where the ring is a side's closure, beside it, or the side's own
  course already is the town's edge. clear_towers(), the gate's enclosure drop and the unrested pass after laying are deleted.
- One reading of where a key lays, for the plan and its assert: side_stretches.islands() (its stones' cover, a hole shorter than half a
  cell its own course's). plan() owns nothing to a key where its candidates stand nothing (bare()); owners() (T10) reads the same islands.
- A key left with nothing of its own (its candidates stand only on stretches it cedes, or nothing at all while another key lays its line)
  is held `stretch`, proven by covered(): the other keys' islands, the ways across the line, and the spans the key's own gap check counts
  closed (water, a town wall beside it, a mouth's or plot's span, a bridge's way; a canopy's line past its leaves, the drop).
- Precedence, first: a miniature or an instance (a space or place, with its logo or entrance front) standing behind a stretch of a side
  always owns that stretch; the room's wall kit, city_ring, a cave mouth or any other key yields to it. Then a kit wall, a room drawn smaller
  than its cell, a built line before a heap course, a two-face edge before a lone face, the lower key.
- A key with no reason to lay a span owns nothing there: a plot model's or a mouth's span, a free arch's enclosure
  (side_frame.free_arch()), a kit way whose modules cannot stand clear of the ways (side_kits.stands(), the predicate side_kits.lay()
  lays by).
- A side held for "the room's own builders" is no hold: the reasons the room's own builder draws are side_checks.ROOM_DRAWN alone
  (sea_cliff), written into the header as `room_drawn` for the client.

## Why
One owner decided in one place removes the double wall at its source; a check after laying fails, it never mends.

## Consequences
side_stretches.owned() is deleted (facts.json side.stretch_owner forbids it). The client's CLIENT_HELD is deleted (it reads
`room_drawn`). Refines 0041 (the bake decides and draws every side, once).

## Alternatives considered
(B) keep a rule after laying that sees fallen stones (a fallback that lays the loser again, or named failures): refused per Fable's review
(lay twice, then delete).

## Sources
FIX.793, FIX.799; the coordinator's notes, 2026-12-03; Fable's review 2026-12-03.
