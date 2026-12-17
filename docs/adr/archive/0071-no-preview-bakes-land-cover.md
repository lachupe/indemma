# 0071 — No preview bakes on the land cover track; the package bakes
Status: superseded by [0073](0073-one-topic-baked-once.md)
Date: 2026-11-17   Decided by: the user
Tags: process, bake

## The user's words
> preview bakes? Why do you need one? They are prone to deadlocking.

## Decision
Looks are iterated with client-only captures against main's bake; bake-side changes go into the package untested in
pictures, and the hand-over says so.

## Why
Preview bakes deadlocked with the package queue, and the user tests the baked look after landing anyway.

## Consequences
The next day the user set one bake per topic, preview included.

## Sources
The coordinator's notes, 2026-11-17.
