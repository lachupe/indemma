# 0073 — One topic per branch, baked about once, looked at, then tested and merged
Status: superseded by [0080](../0080-one-gate-one-bake.md)
Date: 2026-11-18   Decided by: the user
Tags: process, bake, landing

## The user's words
Not quoted; recorded as the user's working mode of 2026-11-18.

## Decision
Main-stream one topic from one branch: collect its changes, one local quick bake without tests, screenshots, the user
accepts, then tests and fixing tests, the bake tests, then merge. No rebakes and no repeated previews while a topic runs.

## Why
The package bake loop (fail, rebake, repeat) cost hours on 2026-11-18 (one fix took 4 packages, another 3).

## Consequences
Replaced on 2026-11-21 by one gate before one bake, pictures after landing unless the user wants to look first.

## Sources
The coordinator's notes, 2026-11-18.
