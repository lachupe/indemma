# 0209 — The logo screen stays until a character is in; online Play waits until the world can run
Status: accepted, revised in part by 0539
Date: 2026-12-01   Decided by: the user
Tags: start-up, release, ui, launcher   Tickets: FEAT.422, FEAT.436, FEAT.441, FEAT.442, FEAT.424 (launcher)

## The user's words
2026-12-01, on the start-up screen drafts (<storage>/guide-draft):
- "The start up screen, for the launcher too would be then: the logo; indemma written in a nice font and font size;
  short text stating "Quenya for mind-picture—a vision or image transferred directly from one mind to another" ... And
  below a short startup bar."
- "Pick cincel decorative, nr.2. Also write indemma big a above. Quenya version below and smaller. Only the text
  explaining the quenya meaning below, skip the window to mume string."
- "Keep this screen and clean screen all the way up until the user logs in. I am nit yet sure about the shader
  compilation, cache pre-warming etc. may be this should be done before the user logs in, at least to the point that
  the software works"
- On letting the character in while the shaders still compile: "The recommended approach is deadly. Sometimes chars
  enter the game in dangerous conditions. We'd better make sure the game is able to operate. Hold play until shaders
  and may be even pre-filling is ready. Unless it's an offline mode"
- "Ok, and the wizard shall happen before that time, especially on the very first run."

## Context
The start window stands over the map while it loads (StartScreen; docs/current/hud-and-input.md). ShaderWarmup already
compiles on a hidden stage from launch, beside the loader; the held set holds the load (SET_CAP_MS 300 s), the twins
compile after the first view (docs/current/world-streaming.md). A first start on an integrated GPU compiled for about
8 minutes (FEAT.422). A character that MUME puts in the game while the client cannot yet draw or act can die: it may
enter where it rented or fled, in danger.

## Decision
1. **The logo screen** is the backdrop from launch until a character is in the game, or until an offline profile plays:
   INDEMMA large in Cinzel Decorative (OFL), the name in tengwar (docs/brand/indemma-tengwar.png) under it and smaller,
   one line "Quenya for "mind-picture" — a vision or image transferred directly from one mind to another", and a short
   start-up bar. No world, no HUD behind it. The launcher shows the same screen.
2. The start window, the login, the character select and the newcomer guide stand on the logo screen; the world loads
   and its shaders compile hidden behind it.
3. **Online, Play waits until the world can run**: the held shader set compiled and the world around the character's
   last known room built (pre-filled). Until then the character select's Play [name] says how far ("Preparing the world
   · 62 %"); logging in and the character list stay usable (for now
   not while the shaders compile: the connection itself waits, 0539). Anything that would put a character in the game by itself
   waits the same way. **Offline play does not wait.**
4. **The newcomer guide** (FEAT.442) runs on the logo screen during that wait: on the very first run it opens at once
   and is gone through before Play, the Data collection question last; on later runs its pages rotate as a slide show.
5. Ringbearer, the film-logo font, is not used: its licence is private use only and it copies the film logo's lettering.

## Why
A character must never stand in MUME, perhaps in danger, while the client cannot show or act; the wait is spent where
the player is busy anyway (logging in, choosing, reading the guide); offline nothing is at risk.

## Consequences
- FEAT.442's guide shell lives on the logo screen; FEAT.436's loading panel (review page 3) folds into its bar and Details.
- FEAT.422: the warm-up's progress is the logo screen's bar; a "ready" signal gates online Play.
- The launcher (FEAT.424; Release build's answer, 2026-12-01): the launcher is its own small Godot program (launcher.pck,
  Compatibility, its own window and user folder) and draws its own UI; the logo screen becomes its window's backdrop
  around the status line, progress bar and Play. The logo scene and script live in `core` (the only layer the launcher
  may name) and go into the "Launcher" export preset's include filter (tests/test_launcher_export.py), with the fonts
  and the tengwar. The game's own logo screen covers "until a character is in the game", after Play.
- In the game the logo screen comes after Godot's boot splash and, in a release, after ReleasePacks has loaded the
  packs. RendererChoice may restart the first start once (exit 75, MUME3D_RESTARTED=1): the screen and the guide must
  not start twice (check MUME3D_RESTARTED or the saved renderer choice). assets/boot/splash.png becomes the logo
  screen's own picture, so the splash-to-logo step does not flash.
- To check while building: whether MUME's account menu drops an idle connection during a long wait; how MMapper's
  remembered login that enters the game by itself is held.
- Fonts (Release build's answer): Cinzel Decorative and Cormorant Garamond (OFL) are code-pack files: in git under
  assets/fonts/ with the OFL text beside them and a row in data/asset-provenance.json, not the store; the OFL text also
  goes into the release's attribution file (owed before a public release, FEAT.418); the launcher preset includes them.
