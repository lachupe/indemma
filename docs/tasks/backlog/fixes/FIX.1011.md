---
id: "FIX.1011"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0aa777e74a0a 2026-12-09"
stage: "shots"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1011 — Release 0.1.0 freezes on entering Fornost 3855 (Under the Wall, between the Gates) with four guards: main thread loops in font fallback
## Goal and scope

The user, 2026-12-09: "Installed previous, well, actual release of indemma and it apparently hard crashed on me after i
went into a room with a few mobs", then "Music kept going, the screen froze. Feels like mumecore crash?", then "Went into
the same place and crashed again".

Release 0.1.0 (code-2026.12.06-1), the edit machine, Mobile renderer, Intel ARL. Twice (00:39:37 and 01:05:21) the game
froze the moment the player walked south through the irongate into MUME room 2205711 / map room 3855, "Under the Wall,
between the Gates" (Fornost), holding two "experienced Dúnadan officer" and two "Dúnadan gateguard". The frame after the
room's packages (Room.Chars.Set, MMapper.Room.Contents) never finished; audio played on. Reproducible.

Not mumecore and not a crash: the process stayed alive, the main thread at 100% CPU, every other thread idle.

## Acceptance

- Entering 3855 with those four guards (and any room with repeated mob names) never stops the frames.
- The root cause removed at its source (the loop, and whatever makes text shaping reach fontconfig on the main thread
  per frame), with a check that forbids the pattern; no per-room special case.

## Validation

- Reproduce first: the recorded session (below) fed to the client offline at 3855, on the test machine, with a build
  that names functions (an editor or debug template), until the hang is seen and its GDScript stack read.
- The same replay after the fix: frames keep coming.

## Decisions and evidence

Evidence: `<storage>/readings/fix1011-freeze/` (gdb dump of all threads, both live captures with every package of both
runs, the godot logs and frames.jsonl).

- gdb, main thread: `FcFontMatch` (libfontconfig) at the bottom, under a chain of 9 game frames that repeats at least 6
  times (the release binary is stripped, so the frames have no names). Godot reaches fontconfig when a Font's fallback is
  a SystemFont or the system fallback is asked for a character the font lacks: HudStyle.monospace()
  (src/runtime/hud/hud_style.gd) gives DejaVu Sans Mono a SystemFont fallback (MONOSPACE_FACES).
- The room's own MUME text holds no character outside DejaVu Sans Mono (only "ú"), so the text that reaches fontconfig
  is likely the game's own (a mob card, target bar, crowd label, room card), or the shaping itself runs in a loop
  (a layout feedback: text set, size changes, a signal sets the text again).
- Godot's crash handler output (SIGABRT sent at the user's yes) went to stdout, which the launcher does not keep, and
  godot.log had stopped being written at the freeze: no GDScript stack. FEAT.472 (watchdog) and a kept stdout would
  have named the script.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: reproduce from the recorded packages on the test machine and read the GDScript stack.
Blockers / unverified: which script loops is not known.
