# 0536 — The shader warm-up always runs before play; only the launcher turns it off
Status: accepted
Date: 2026-12-23   Decided by: the user (the one retry: the session of FIX.1560)
Tags: start-up, render, shaders, graphics   Tickets: FIX.1560, FIX.996

## Evidence
- 2026-12-23: "Can we make sure this setting is MORE sticky. It is crucial that this happens before play."; "Lets NOT drop it, only offer it as an option to turn off in the launcher"

## Context
One start that stopped in the warm-up stored it off for good, so every later start compiled in play.

## Decision
1. The warm-up is on by default. The launcher's Shader warm-up row is the only stored way to turn it off, and its Off is kept.
2. The safe start, the adapter table, the presets and the in-game Graphics window never turn it off; the window has no such row.
3. A start that died in the warm-up is tried once more on the same settings. A second death in a row takes Minimum, then Mobile, then
   Compatibility, with the warm-up on.
4. The setting is `shader_warm_up`; the old `warm_up` is not read, so an off stored by an older version no longer counts.
5. `--warm-up=on|off` still decides for one run.
6. The load waits for the whole pass, however long it takes. It is let go only when no kind was shown and no pipeline asked for 300 s
   (this session's, from the same words: the flat 300 s cut the laptop's first start at 144 of 287 kinds while it was compiling).

## Why
Without it the shaders compile under the player's feet.

## Consequences
- Revises 0478 items 14 (the adapter rows and the Minimum rung) and 15 (the first rung).
- Open: a card that fails in the warm-up itself ends on Compatibility, or its player turns the warm-up off in the launcher. The Radeon
  Pro 5300M (FIX.996) is untested with the warm-up on since its land bake was cut down.

## Sources
FIX.1560; FIX.996; `src/runtime/render/start_ladder.gd`, `start_pick.gd`, `graphics_settings.gd`; docs/renderer-choice.md.
