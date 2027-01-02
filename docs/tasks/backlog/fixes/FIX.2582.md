---
id: "FIX.2582"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A silver door and the sliding panel open with a metal sound; wooden doors as before"}
topic_plan: "self"
fast_check: "a table test: every door leaf and material the bake writes has a sound row"
deep_check: "heard in the game on a silver door and on the panel"
track: "Sound"
---

# FIX.2582 — Doors of silver or bronze, and the sliding metal panel, open with the sound of a wooden door
## Goal and scope

Request: found by the second review of FIX.2572 (2 January 2027, finding R6); no words of the user's. The architect (Codex 01a2c13c, board
4543b086b0ac): "Record the wood sound separately with audio track if no ticket exists; leave it ... out of this branch."
Outcome: a door whose baked material is a metal other than iron (silver, bronze) and the sliding panel of FIX.2572 open and close with a metal
sound, not the wooden door's.
Depends on: FIX.2572 for the panel's leaf (the silver and bronze doors are on main already).
Constraints: the bake decides a door's look and material, the game its state and its sound from that record; no list of rooms. No bake needed.

Fact and owner: the sound of a door by its leaf and material (src/runtime/audio/thing_sounds.gd, tables LEAVES and STUFF); `tools/facts.py who`.

## Acceptance

- Opening and closing a door whose record says silver or bronze plays a metal door sound.
- The sliding panel (leaf sliding_panel) plays a metal sound fitting a slide, or at the least the metal door's.
- Wooden, stone, cloth and iron-gate doors sound as before.

## Validation

Fast: a test of the table: every leaf and material the bake can write for a door has a sound row, and none falls to wood by default unnoticed.
Deep: heard in the game on one silver door and on the panel. No picture.

## Decisions and evidence

- Read 2 January: thing_sounds.gd lines 34 to 40 and 88: STUFF holds timber, wood, iron, rock, stone, earth, growth, cloth; any other material
  falls to the wooden door. LEAVES holds portcullis, grate, iron_gate, cloth, carpet.
- No existing ticket found for door sounds by material.

## Handoff / resume

Updated: 2027-01-02 CET. Filed only. No owner, no branch.
