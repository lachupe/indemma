# 0280 — New libraries are Qt-free; text work moves towards one engine, after the language core
Status: accepted
Date: 2026-12-06   Decided by: the user
Tags: native, tooling, input, log   Tickets: FEAT.457, FEAT.545, FEAT.541, FEAT.546, FEAT.456

## The user's words
> We should start moving away from Qt. So new libs should not use it per default.
> Lets do 1-3 first and then analyse where and how we put the engine and do the split.
> I guess all text work may be done in this one engine in the end?
> THough mumetext still makes sense for both mmapper and us

Before that, on 2026-12-04 (FEAT.456, on hold): "engine in C++ will requre a rewrite in case we manage to go web, right?
webassembly wont work, right?" Answered on 2026-12-06: a Godot 4 web export runs C++ GDExtensions compiled to
WebAssembly (Emscripten); plain C++ compiles cleanly; Qt Core can too (Qt for WebAssembly) but costs size and fits a
Godot web build badly.

## Context
indemma-libs requires Qt6 Core (its CMakeLists). The client language plan (Fable's client review, 2026-12-06, steps
1-8) put the per-line rule matching in GDScript for step 4 (FEAT.546) and in C++ later under FEAT.456. GDScript is
fine for a few lines a second but risks the 15 ms blocked-frame bound on bursts of hundreds of lines against hundreds
of rules; building the matcher twice goes against "rip out, not migrate".

## Decision
1. **No new library uses Qt by default.** A new C++ library or module (indemma-libs or the client's native code) is
   plain C++ with the standard library; Qt only where an existing Qt type is unavoidable at a boundary, named in its
   ticket. Existing Qt use is not ripped out by this ADR; it is replaced where a ticket touches it.
2. **Order:** the client language steps 1-3 first (FEAT.457 slice 3, the tt++ form; FEAT.545 the language core;
   FEAT.541 `#event`), in GDScript verbs over the C++ tt++ reader. Then, before FEAT.546 (one rule store and one pass),
   a read-only analysis decides where the line engine lives and how it is split: what is C++ (Qt-free), what stays
   GDScript, what Qt the game's parts still need, and the cost against a GDScript pass. FEAT.546 waits for it; the
   matcher is built once.
3. **Direction:** all text work (reading MUME's lines, the player's rules, where a line goes) ends in one engine.
   **mumetext stays a shared library** for MMapper and Indemma; the engine builds on it.

## Why
Moving away from Qt keeps a web build and small release libraries open (ADR 0182 and 0189 link Qt Core statically
today); one engine is ADR 0213's one line engine, reached without building the matcher twice.

## Consequences
- Refines ADR 0213 and 0214 (order and the matcher's home) and FEAT.456's hold: the hold's web reason no longer stands;
  the frame-time reason is the analysis's to answer.
- Open: the analysis (Fable, read-only) after FEAT.541; whether MUME offers a WebSocket for a web build.

## Sources
Fable's client review (<storage>/ui/client-review-fable.md); FEAT.456 "On hold"; indemma-libs CMakeLists.txt;
the user's messages of 2026-12-06 in the spell-effects session.
