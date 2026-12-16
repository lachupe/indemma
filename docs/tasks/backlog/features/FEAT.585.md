---
id: "FEAT.585"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "e3372ef0ff70 2026-12-10"
asked_user: "2026-12-16 e3372ef0ff70 642420b89f1d2e40 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.585 — Guide: every slide rewritten from the user's review of 2026-12-09, new pictures
## Goal and scope

The first-start guide's slides, rewritten from the user's review of every slide (2026-12-09). Paths: `data/guide/pages.json`, `assets/guide/`. The user's words, by chapter:

Arriving:
> "slide 2 visual way to play mume. it does not explain, that you now mostly move and play as in RPG. This is the goal. to be able to do most stuff via the interface. BUT you can still see mume log with important messages AND full mume transcript, even in full screen if needed. BUT most impoirtantly the goal of this application is to provide a visual, refreshing view on the game, its mechanics and most importantly the WORLD, map terrain, zones. This is the message. Leave you knowledge behind, leave your client and characters behind. Try to relearn and experience new things. Cut it a bit, rewrite in better language and adapt for this or more slides."
> "slide 3 - put more emphasis on description, lore and manual laying out. Note that everyone is very welcome to help, adjust and enrich."
> "slide 4 Places that do not "fit" - cities, villages, dungeons, underground complexes and even small caves. Do not mention the word portal, rather say entrance - cave mount, city "icon", house or trunk "icon""
> "Slide 6: actual terrain, height, elevation, day and night changes, season and weather changes. Proper light, ceilings in the dungeos, houses and cave. Especially in the first person view. Add more slides if needed."

Finding your feet:
> "slide 3 There has to be an emphasis, that keyboard has two modes: visual game: clicking and lots of hotkeys; in the console or client - numpad and your aliases, as old client. For the visual game, especially FPS WASD, QE mean - walk where you look. There is no north button, but forward back and strafes. The same for the third person. With letters showing the way. and minimap assisting with an arrow. For the high view, wasd mean north, west, east, south. However the numpad (or other binds) are of course always available. But i encourage the players to try new walking modes. More slides if needed. On the slide, btw the feet walk into the building."
> "Slide 4 on finding your feet repeats one of the slides from before"
> "slide 5 - mouse slide. Mouse is more than just that. It may be used to loot, click on objects and do known actions. To set target and to set door variables. Right mouse is examine, with equipment. Plus dialogs for most important things."
> "Slides 6 and 7 take screenshots a bit out of context and do not explain the idea. Point was to place test flowing in the same corner we are used to left lower - latest messages. Either prefiltered (most important stuff is drawn by the game) or as full transcript, basically client output of the full game text. And the room info on the top left corner carries the MOST important information, may be beside prompt, which also is represented by your avatar."

Make it yours:
> "built in client: aliases, actions, bindings, highlights, control where the messages go - log, transcript, combat or one of the notification areas (communicate with buildin client session). powwow alike"
> "Slide 2 needs to be extended. It's not where mume words go, its controls when playing in visual mode. Add quick actions panel screenshot. And explain hotkeys, which are disabled when you enter transcript or are prompted to enter tell. ALSO: rebind! r is reply, g is group tell, f is flee -> tell it to the buildin client session! So explain, that when you press G you are prompted to quickly type your text. If you press R you can quickly select name with up/down and type text to reply. Anything may be added as prompting binding. Setting variables, quickly extending some alias or command before sending it etc."
> "Slide 3 is not stat panel, this is "prompt" panel. add a slide about stat panel and explain how it's "text" and "numbers" modes work. Which key to press (bind numpad enter for me!), what happens if you hold it."

Good to know:
> "Skip slide 1 in good to know. Or rather rephrase it with the quick actions panel. We need a way to add quick action through #action! (communicate with builtin session). I did not get why ctrl+6 opens the door btw"
> "slide 2 - explain the actual slot system! That you can place anybinding, command, or just skill in it and assign a key to the SLOT. And that you can replace things in the slots by builtin commands"
> "For the good to know 3 - use an image with actual items in it! mention ground, containers, mobs and players"
> "slide 4 - use proper representation for shop, may be taken live or with sample data"
> "slide 5 - mention autosizing of room info and log. skip slide 6. skip slide 7 for now. Not yet clarified. and skip slide 8 for now"

Fact and owner: none

## Acceptance

- Every page says what the user asked of it; the pages they skipped (quick words, through MMapper, your old client, the repeated interface page) are gone.
- No page says "portal".
- Every page's picture matches its words; the walking picture's feet do not walk into a building; the inventory and shop pictures show real items and wares.
- The keys the pages name are the shipped ones.

## Validation

`tests/guide_smoke.gd`; quick gate; the in-game pages captured (`tools/guide_pictures.gd`) and looked at.

## Decisions and evidence

Fable's calls: three pages for the opening message (RPG play, the fresh look, leave it behind); walking split into two keyboards, walk where you look, and the compass from above; the old stat page keeps its picture as "The prompt panel", a new page covers the stat corner (Keypad Enter held shows MUME's stat text; already shipped). R=reply, F=flee and a quick action from #action were passed to the Builtin Client session; the pages that name them wait for its word.

The user, 2026-12-09, asked which panel "quick actions" is: "I mean the quick action bar. which appears above the slots". The pages call it the quick action bar.

The user, 2026-12-09: "Example: #action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1. Mention this as a separate slide. action puts a name on quick panel bar." The page `actions_make_buttons` holds it; `#quick` is the Builtin Client session's (FEAT.370), not built when the page was written: the page lands with or after it.

## Handoff / resume

Updated: 2026-12-09
Commit: branch feat/guide-words
Implemented: the words of all 28 pages
Validation: see above
Next action: the new pictures (ordered from the laptop), then gate and hand over
Blockers / unverified: seven pictures do not exist yet; R and F are not shipped keys yet
