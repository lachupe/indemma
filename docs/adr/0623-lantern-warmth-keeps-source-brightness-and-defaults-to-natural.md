# 0623 — Lantern warmth keeps source brightness and defaults to Natural
Status: accepted
Date: 2027-01-02   Decided by: the user
Tags: graphics, lighting   Tickets: FEAT.949

## Evidence
The user chose “Natural at 15% warmth, with a little amber left” on 2027-01-02 and asked to keep light sources distinct.

## Context
Seven Blue Mountains and Moria views showed an amber cast on stone. Fully neutral light left some wood looking grey.

## Decision
Graphics offers Lantern warmth for the ordinary carried lantern in play and previews. Mix the previous lantern colour with a neutral of equal luminance in linear RGB. Neutral retains 0% of the original tint, Natural 15%, Warm 50% and Classic 100%.

## Why
A little amber distinguishes timber while allowing the underlying stone colours to show.

## Consequences
Missing and invalid settings use Natural. Classic restores the previous colour. Keep other sources, light reach, energy, visibility and materials unchanged.

## Sources
FEAT.949, Blue Mountains and Moria comparison on 3ee9294987.
