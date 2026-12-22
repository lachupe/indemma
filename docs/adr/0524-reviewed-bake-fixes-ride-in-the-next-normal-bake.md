# 0524 — Reviewed bake fixes ride in the next normal bake
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: process, landing, bake   Tickets: FEAT.586, PERF.166, FIX.1402

## Evidence
> Next bake is for everyone, or if you need experiments just for you - whatever. (the user, 2026-12-22, asked whether bake fixes that should change
> no file may ride in the next normal bake)

## Context
ADR 0515 and rule R3 of docs/COORDINATOR.md let every branch of the bake pipeline land alone, with one cold and one warm bake as its proof. A fix that
saves 30 seconds then cost an hour or more of bakes, and waited for a gap between the packages.

## Decision
- A bake-pipeline branch that is gated and independently reviewed rides in the next normal package with the other branches. It gets no proof bakes of
  its own.
- Its handover names the steps that will run once, and the outputs that must stay the same. After the bake its author compares those and reports.
- The Bake session may ask the coordinator for an experiment bake when neither reading nor one step run alone can answer a question. It never takes a
  window from others and never runs beside a package.
- Landing-tool branches (`tools/land*.sh`, `godot_slot.sh`) still land alone, between packages, with their own proof.

## Why
A bake costs almost the same however many branches it carries (0421). The review and the comparison after the bake replace the proof bakes.

## Consequences
- Revises in part 0515: its clause that bake-pipeline branches land alone.
- R3 in docs/COORDINATOR.md and the mark "lands alone" of `tools/landing_kind.py` follow with the next change of those files on main.

## Sources
ADR 0421, ADR 0515, docs/COORDINATOR.md R3, FEAT.586.
