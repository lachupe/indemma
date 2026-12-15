# 0325 — Standing still the view fills faster, and the arrival's models are read first
Status: accepted; decision 1 for online play superseded by 0364
Date: 2026-12-11   Decided by: the user
Tags: perf, streaming, rooms   Tickets: PERF.95

## The user's words
After a laptop play test, 2026-12-10:
> "What bothers me that notable rendering, like slowly detalizing land textures, even houses at the start of the game - it takes like 10 second until the game starts drawing the room I stand in in high detail"

On 2026-12-11 the user approved these two proposals ("Sounds good"):
> 1. "Frame budget when you stand still: raise it from 4 ms to up to 12 ms, so the view fills about 3 times faster."
> 2. "Preloading the start zone's models: load them up front, so the room you stand in draws in detail sooner."

## Context
ADR 0313 gives the world's streaming one slice a frame: the preset's target held time less the base held time, between
4 ms and 12 ms. On the laptop the slice sat at the 4 ms floor every frame of the start, so about 8 s of room work was
spread over about 80 s. The model files the rooms use were asked by KitWarmer after the ladder had built them, and the
whole kit's sweep (every NatureKit piece) stood in the same queue before the rooms' files: a room built before its
files were in got stand-ins, and each arriving file rebuilt the whole room (StandInRenew), the first-use cost the user
saw as slow detailing.

## Decision
1. While the body stands still (ReachPreload.standing_still(): no step for its walk time, the camera still) the stream
   slice is the cap, 12 ms; walking and stepping keep the paced slice of ADR 0313 unchanged. FrameBudget decides it
   (stream_slice()), the one owner; the window passes the answer to begin_frame(). Nothing waits for the slice: when the
   work runs out the frame is as short as before.
2. The window's model files are read in a fixed order (KitWarmer, the one reader ahead of KitLoad): the rooms' files
   before the whole kit's sweep, and on an arrival (the start, a relocation: a new body room while not walking) the files
   of the body's room and the ring beside it (the first ARRIVAL_ROOMS of the window's pending rooms, nearest first) go to
   the very front, asked in the arrival's own frame, before the ladder reaches their props.

## Consequences
- Standing still on a slow machine a frame may take up to 8 ms more while rooms are still building.
- Fewer stand-ins at the start and after a relocation, so fewer whole-room rebuilds when the files arrive.
- Facts `frame.stream_slice` (the still rule) and `kit.read_order` (new); `frame_budget_smoke` and `kit_warmer_smoke` check them.
