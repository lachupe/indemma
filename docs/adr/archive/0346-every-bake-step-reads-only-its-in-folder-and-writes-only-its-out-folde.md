# 0346 — Every bake step reads only its in/ folder and writes only its out/ folder
Status: superseded by 0458
Date: 2026-12-12   Decided by: the user
Tags: bake, architecture, process   Tickets: FEAT.586, FEAT.604

## The user's words
> Take a step, study its inputs, study its outputs. Make it read from input folder of this step and write in output folder of this step ... They NEVER read outside of them, they NEVER write outside of them. no copying of output of step 5 into input of step 3

(2026-12-11.) Derived inputs are made by bake steps, not committed.

## Context
Release steps read and wrote shared folders and each other's scratch, so a step could see a later step's output and a rerun from the middle was not safe.

## Decision
Each release step runs in `<work>/<tag>/` with `in/` (read-only links to the declared files of earlier steps' `out/`), `out/`, `tmp/`, `step.log` and `done.json`. Its reads, writes, store piece kinds and data files are declared once in `bake/recipe.py` (Code) and `bake/folders.json`. `bake/step_folders.py check()` fails the step, naming the file, when it touched anything outside its folder, left an undeclared file, missed a declared one, wrote an undeclared piece kind, or read outside its folder. Each store piece kind has one writer (the ingest or one step). Data only moves forward. A step whose code, knobs, inputs and read kinds are unchanged is kept, not run. Steps 1, 1s, 11 (placing the release into data/world) and 12 (store push) are outside the rule.

## Why
A step's result depends only on what it declares, so any step can be rerun alone and a broken bake resumes from the failed step.

## Consequences
`bake/release.sh` drives every step through `step_folders`. Migration to store pieces and selective recomputation continue.

### Stage 2 boundaries approved on 2026-12-12

For [FEAT.604](../../tasks/backlog/features/FEAT.604.md), the user approved splitting the work after
planes and faces into five steps (board question `53c70abeda44`, answer `8c202cd853e0`).
Step 7 keeps planes and faces together. The five steps that follow are paint (`7p`), ring gates (`7v`),
cover and ground field (`7c`), side pieces (`7s`), and cave shell and play zones (`7k`).
Each has its own run record so a later interruption can reuse earlier work.

## Sources
bake/step_folders.py, bake/recipe.py, bake/folders.json; the bake reshaping track, 2026-12-11/12.
