# 0525 — A kept bake result is renewed by the code and data that make it, never by a number or a sample
Status: accepted
Date: 2026-12-22   Decided by: the Bake session, on the user's word
Tags: bake, perf   Tickets: PERF.174, FEAT.586

## Evidence
> Pictures? Hashing them does not work? How would a version number work? (the user, 2026-12-22)

> Ok, your decision on this one, if needed align with fable (the user, 2026-12-22, on how finished pictures are kept)

## Context
The far view (678 tiles), the sides, the caves, the room tiles and the paint are kept from bake to bake. When a code file in the key of such a result
changes, every unit of it is made again. In the week to 2026-12-21 the far view was drawn completely 16 times for that reason. It took 133 minutes, and
no picture changed because of the code. One of the 16 was a new error message. The keys are too wide: 61 scripts count for the far view, 17 draw it.

Three ways out were compared: a version number that somebody raises when the look changes; a sample of about 20 tiles made again after a change of code,
and all of them only when one differs; or a key that holds only the code that really makes the result.

## Decision
1. No version number, no sample, no tolerance. No judgement by hand keeps a result.
2. The key of a kept result holds the code and data that really make it, as ADR 0459 already says, and nothing else. The far view is repaired first
   (PERF.174), then the sides, the caves, the room tiles and the paint.
3. When that code does change, all units are made again. So a complete remake has to be cheap.
4. The question is opened again only if a measurement after PERF.174 shows the need, and then with Fable first.
5. The margin of ADR 0466, decision 4 (the user's word of 2026-12-05: "same holding given threshold and deviations margin") stays as it is. It says when
   two solved heights count as the same in a comparison of two runs. It never keeps a result: what is kept follows 1 and 2.

## Why
- A forgotten number leaves old pictures in the game, and nothing reports it.
- A sample misses what is rare. A change that touches 10 of 678 tiles stays unseen in 74 of 100 samples of 20.
- Either would be one more mechanism beside the 35 that already answer "is this still good?".
- After PERF.174 a complete far view should cost about two minutes (an estimate, not measured).

## Consequences
- Rules 4.1 to 4.4 of `docs/contracts/bake-rules.md` say it for all steps.
- A change of a shader or script that does draw wakes every tile once, even when its author is sure that nothing can look different.
- Six older keys still hold a number raised by hand beside the check of their code. It decides nothing and goes with FEAT.586.

## Alternatives
The sample could follow on top of a narrow key, if a complete remake stays expensive. It is not built now.

## Sources
`<storage>/bake-review-1221/steps/8f.md`, `<storage>/bake-review-1221/STUDY.md` parts 3 and 10, ADR 0350, ADR 0459, ADR 0466, ADR 0472.
