# 0533 — DeepSeek runs check the peak price first
Status: accepted
Date: 2026-12-22   Decided by: the user   Revises in part: 0455
Tags: process, sessions, agents   Tickets: FEAT.734

## Evidence
The user to every session, 2026-12-22:

> Tell all claude sessions to use deepseek and claude sonnet workers for simplier tasks! All!

The user the same day, on DeepSeek's peak hours:

> add helper, add this check into the skill, may be tabullar. table may be checked once daily over the tool / site. And
> then, if it is costly, the skill should check back on the caller and propose to use something else first.

## Context
DeepSeek charges twice as much in its weekday peak hours as at any other time.

## Decision
- Simpler bounded tasks go to Claude Sonnet workers or DeepSeek workers.
- Every DeepSeek run is preceded by `tools/deepseek_price.py` (skill indemma-deepseek). In a peak hour the run does not
  start: the caller is offered something else first, and pays the peak price only by choosing it.
- The skill holds the hours and prices as tables; the tool compares them with the official page once a day.

## Why
The price.

## Consequences
- Lifts ADR 0455's "DeepSeek is not used for now". Codex still only makes images.

## Sources
FEAT.734; skills/session/indemma-deepseek/SKILL.md; the status board, 2026-12-22.
