---
id: "FEAT.442"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.442 — Newcomer guide: an illustrated wizard during the first shader compile, with a few settings, reachable later from the menu
## Goal and scope

The user, 2026-11-30: a wizard for new users that runs while the first start compiles its shaders (minutes on some
GPUs, FEAT.422), or at any other time from the menu. A set of illustrated pages explaining what the game can do and how
things work, some of them offering a setting to change. The project is Indemma (ADR 0192).

The user's outline:
1. What this software is.
2. How it connects to the game, and the options: the built-in core (proxy), a separate MMapper (the special one), a
   link to the repository. The built-in client. The optional link with a classic MUME client.
3. Basics:
   - the main view and its main controls; mouse, WASD and the numpad;
   - left and right click on mobs: examine and options;
   - the 3 camera modes, what is special about each and their controls (Escape, mouse);
   - room info: detailed info, showing and hiding the description;
   - the Log and the Transcript; entering commands; gagging;
   - panels: auto-resize and resizing them; the minimap (big, small) and the tools around it;
   - the slots and the quick panel; the avatar and the status bar beside it; the status panel;
   - the dialogs: shop, guild and the others;
   - inventory: drag and drop, the ground, the room; looting from the ground, corpses and chests;
   - door handling;
   - important shortcuts (group tell, reply, ...); setting a variable.
4. Settings.

Owned paths: a new src/runtime/hud/guide/ (the wizard), its illustrations (in the release store, ADR 0193), the start screen's warm-up (FEAT.422) and the menu.

## Acceptance

- **First start: a wizard.** It opens on its own while the game loads (shaders, drivers) and does not wait on them.
  The player goes through every page in order. The LAST page is the Data collection consent (the capture question),
  answered once; it moves here from the game start (FIX.730) and from the launcher's first-install questions (FEAT.424).
  The warm-up ending never loses the player's page.
- **Later starts: a slide show.** While the game and the drivers load, the pages rotate on their own. There is no
  consent page and no setting to answer.
- The pages also open from the menu at any time.
- **Each page:** a headline; one illustration with arrows pointing at the feature; a footer note describing it; at most
  one setting, where the page offers one. The settings are the
  game's own (the same command and binding system: every key, click or button is a command).
- The pages follow the project's look (muted, Tolkien-like; restrained screen text).

## Validation

A first start from a fresh user folder of a release build (the guide opens and the warm-up goes on behind it); each
page's illustration still true to the game's current UI.

## Decisions and evidence

- 2026-11-30, the user: "Each of the slides should come with an illustration. Not exactly a screenshot, but an
  illustration based on game design." So every page has a drawn illustration in the game's own design (its look,
  panels and models), made for the page, not a raw capture.
- Open, for the user: which settings appear in the guide; whether the guide replaces or joins the launcher's
  first-install questions (FEAT.424: the renderer and preset, the Data collection question once per install); (answered below: the illustrations).
- 2026-11-30, the user: "And arrows pointing at the feature and headline and footer note describing it. The whole
  thing is a wizard. First time you have to come through all pages and at the end the consent for capture comes. After
  that it's just a rotating slide show while the game is loading and drivers are loading." So the Data collection
  question is answered at the end of the first-start wizard. That replaces the launcher as its place (FEAT.424 drops
  it; FIX.730's rule stays: the start never waits on it).
- 2026-11-30, the user: "I'd like the illustrations to be a bit goofy, drawn by you or chatgpt based on the
  screenshots, but very very recognizable." So each illustration starts from a real screenshot of the feature. It is
  redrawn in a light, slightly goofy drawn style (by Claude, or by ChatGPT in the user's bulk image batches), and must
  stay very recognizable: the same panels, layout and controls, so a player finds the feature at once. This style is
  for the guide's illustrations only; the game's own look stays muted and Tolkien-like.
- 2026-12-01, the user (ADR 0209): the guide runs on the logo screen while the world loads and warms, before login and
  before Play; the very first run goes through it first, the Data collection question last; later runs see it as a slide show.

- 2026-12-05, the user, on Fable's second draft (storage guide-draft-2: PITCH.md, DRAFT.md, six pages rendered
  in the "traveller's notebook" style: the real capture inked on a tilted parchment sheet, pencilled notes, wobbly
  ochre arrows, wooden keycaps, a small round traveller in a green cloak as the mascot; printed text plain): "This is
  actually hilarious! I like it." Taken with Fable's recommendations, unless the user says otherwise: the forced first
  walk is chapters I-III (nine pages, about two minutes) ending on the data question, chapter IV the slide show; the
  pictures made by code for all sixteen (remakeable when the UI moves), ChatGPT repaints later for chosen pages; the
  views page carries the starting view and the third-person mouse tick; the data page a sober half-picture with the
  dialog's own words. Settings: MMapper (built in or separate), starting view and mouse camera, room description,
  palette (Westmarch default, Imladris, Gondor), data collection last; no graphics preset.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: none
Validation: none
Next action: slice 1, the guide shell on the logo screen with the sixteen pages of guide-draft-2/DRAFT.md and its code-made pictures (after the ADR 0209 logo screen lands)
Blockers / unverified: FEAT.422 (the warm-up progress) for the timing

Slice 1 (2026-12-06, branch feat/guide-shell-442): the shell and the walk. MapGate's veil is the logo screen; the guide
(src/runtime/hud/guide/) stands on it; pages are data (data/guide/pages.json, the user's order of DRAFT.md sections 7+8,
26 pages; chapters placed by the builder: I Arriving 1-7, II Finding your feet 8-14, III Making it yours 15-18, IV Good
to know 19-26); six pictures cut from render2.py's pages (assets/guide/), the rest an empty frame or their listed lines.
Settings are registry entries (palette, room description, third-person mouse tick, Game › Proxy new for the link).
First start walks every page before the start window; the data question (page 7) asked once per install; the walk
resumes at its page; later starts the slide show; Game › Guide…. Fact guide.walk; tests/guide_smoke.gd.
Open: the views page's "Start in" (question to Fable, <storage>/guide-draft-2/QUESTION-FABLE.md: today the profile
decides the start view); the logo screen's own bar stays hidden in the game (the loading line is the one bar until
FEAT.436 folds it in); the palette page's picture shows three palettes that are not in the game yet (FEAT.493).

Finish (2026-12-06, same branch; the user: "finish the wizard, we will place it in next test release and check it out.
As one currently complete version."): every page has a picture in the traveller's notebook style, drawn by code over the
game's own captures (<storage>/guide-final/render3.py beside render2.py; the captures it reads are named at its top);
the palette page shows the two palettes the game has (Claude, Classic). A page with both a picture and its own lines
shows them side by side. A page may carry several settings ("settings": [...]); the views page has New characters start
in and the third-person mouse tick. The slide show's column reaches to the start window's left edge (measured each
frame), its text in the HUD's plain face, larger and brighter. Fact view.new_character (owner
ProfilesController.restore_view_prefs).
- Decided by the release train session, 2026-12-06 (the guide worker's option A of QUESTION-FABLE.md): Settings ›
  Interface › New characters start in (High view, Third person, First person; High view as shipped), kept in the user
  file; a profile with no view of its own takes it (a new profile is made without one); profiles with a view keep it.
- Decided by the guide worker, 2026-12-06: the start window stays where every window stands (WindowPlace); the slide
  show takes the room left of it rather than moving it, so the column is as wide as the screen allows beside it.
- Decided by the guide worker, 2026-12-06: the stat panel page says C, W, S and R all click (ModeLetters sends climb,
  swim, sneak, ride/lead): DRAFT.md's "only ride exists today" was read wrong.
- Decided by the guide worker, 2026-12-06: FEAT.533 (the client guide for AI) is not built, so the words page says
  "ask an AI, and paste it the #help page" and names no guide file; link it there once FEAT.533 lands.

## Current work 2026-12-15

The completed wizard merged in `a7938237c2`. Check the first walk, returning slide show and menu entry in the test release with the user.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (tools/accept.py, 2026-12-17-2313.json):

> done, close
