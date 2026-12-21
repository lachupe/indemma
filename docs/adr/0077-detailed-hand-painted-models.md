# 0077 — Model prompts ask for stylised, richly detailed hand-painted art, never low-poly
Status: accepted, revised in part by 0454
Date: 2026-11-19   Decided by: the user
Tags: models, art, meshy

## The user's words
> Aren't the trees a bit too lowpoly? Our general style shifted away from it

> Future prompts should drop it

## Context
The old prompt ending ("like a Kenney or Quaternius kit piece", low-poly, flat colours, hard edges) had been copied into
every batch; the first test trees came back faceted.

## Decision
Picture and model prompts ask for stylised, richly detailed hand-painted game art (painted surface detail, natural
silhouettes), still muted, matte and Tolkien-sober, not photoreal; never low-poly, faceted, flat-shaded or a Kenney/Quaternius
kit look. The shared wording is `tools/meshy/family.json` `looks`. Models made before stay unless the user asks.

## Why
The project's general style moved away from low-poly.

## Consequences
Triangle budgets rise to match ([0078](0078-triangle-caps-by-complexity.md)).

## Sources
The coordinator's notes, 2026-11-19; docs/decisions/current-project-decisions.md "Readability, discovery and figures".
