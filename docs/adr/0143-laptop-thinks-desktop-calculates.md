# 0143 — The laptop thinks, the desktop calculates; the desktop coordinator carries the queue when the laptop is off
Status: accepted in part, superseded in part by [0200](0200-one-coordinator-session-leads-and-lands-either-machine-can-host-it.md) (the landing and coordinator part only; the laptop-thinks, desktop-calculates split stands)
Date: 2026-11-26   Decided by: the user
Tags: process, tooling

## The user's words
> I want main "thinking" here and main "calculation" on arch, which will keep running

## Context
Both machines had run sessions that coordinated, baked and tested. The laptop (ThinkPad) overheats under load and is
often off; the desktop (arch) runs the bakes, Godot and tests.

## Decision
- The laptop is for thinking: reading, deciding, writing tickets, docs and code, and talking to the user.
- The desktop is for calculating: every test, bake, Godot run and capture, as detached jobs that keep running.
- While the laptop is on, the desktop coordinator is the controller of the bakes and landings (it finished batch B itself);
  the laptop's workers hand over branch and SHA. When the laptop is off, the desktop coordinator carries the queue.

## Why
The user's words above.

## Consequences
Refines the machine split already in the workflow docs ([agent workflow](../agent-workflow.md)); with [0140](0140-one-builder-batched-bakes.md)
it makes the desktop the only baker.

## Sources
The user, 2026-11-26 (passed on by the coordinator); the coordinator's notes, 2026-11-26.
