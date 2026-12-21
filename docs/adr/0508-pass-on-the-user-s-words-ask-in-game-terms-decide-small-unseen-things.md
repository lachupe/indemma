# 0508 — Pass on the user's words, ask in game terms, decide small unseen things yourself
Status: accepted
Date: merged 2026-12-21; decisions 2026-10-02 to 2026-11-08   Decided by: the user
Tags: process, communication, map-edits, rooms

## Evidence
> I do not understand how we managed to do everything except exactly the thing I wanted from the start. (0006)
> When you tell me FEAT this FIX that, please also drop a line describing it. I do not know all by the ID (2026-10-29, 0030)
> I do not know it. I do not really care until I see it in the game. (2026-10-14, 0015)

## Context
Paraphrase and proxy measures lost the user's intent twice (0006). The user once approved ratchet rises without knowing what
was asked (0030), and was asked about one unseen room about five times (0015).

## Decision
**Passing on an ask**
- A map-edit request goes to the worker verbatim, with a cell-by-cell before/after table checked against the quote. A phrase
  with two readings is asked in one line before building (from 0006).
- A delegated study's conclusion ("X gains little", "keep Y as is") is restated beside the user's original request before it is
  relayed. A gap is flagged, not acted on. "Already looks the same" is a reason to show pictures of both (from 0006).

**Asking the user**
- A decision put to the user says what changes on screen and where, what happens on a no, and a recommendation (from 0030).
- A ticket id always comes with a few words saying what it is. Never ask by check ids or counts (from 0030).
- An old study question is checked against today's main before it is relayed; a stale one is withdrawn (from 0030).
- An earlier yes given in jargon is asked again in plain words before landing (from 0030).

**Deciding without asking**
- For one room's sky, lid or cellar choice, pick the reading that fits its words and neighbours, record why in the commit and
  move on. A room goes to the user only once they have seen it in the game (from 0015).
- No test asserts an individual room whose classification is still moving. Test the rule or the class (from 0015).

## Why
An approval given without understanding is not an approval (0030). Questions about unseen rooms cost the user's attention and
get no useful answer (0015).

## Consequences
Applies to ratchet rises (0032, now ADR 0518). A yes relayed by another session is ADR 0201.

## Replaces
0006, 0015, 0030: carried whole.

## Sources
ADRs 0006, 0015, 0030.
