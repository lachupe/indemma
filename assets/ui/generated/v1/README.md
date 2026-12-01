# Indemma generated icon library v1

10 October 2026. Built-in imagegen artwork based on the approved HUD glyph style, local MUME help and personal Powwow configuration. New assets are isolated here; existing assets and game UI code are unchanged.

`catalogue.json` contains every entry, help metadata, config references, motif, full prompt and generation status. `effect-observers.json` retains relevant configuration patterns and locations. See `docs/artwork/icon-gallery.html` for visual browsing at 24/32/48 px and `docs/artwork/effects-catalogue.md` for subject/state evidence.

Base images are transparent PNGs. Reuse them for skill slots, character buffs and change notices. Frames, rings, refresh/loss animation, confidence and self/ally/enemy badges belong to runtime UI and the centralized palette. Passive skills are catalogue/sheet art, not new actions. Config-only legacy spells are not verified MUME abilities.

The reference HUD artwork is saved in `reference/hud-style.png`. Individual assets are named by canonical spell/skill/effect IDs; synonym help files share artwork. Original generated outputs remain in the Codex generated-images directory.

## Completed first artwork pass

134 selected assets: 73 spells, 34 skills, 22 extra conditions/effects and 5 unverified config-only legacy entries. All selected files are 1254 × 1254 RGBA PNGs with real transparency. The inspection manifest records alpha and edge checks. Rescue uses `skills/rescue-v2.png`; its first output is preserved for comparison.

The browser gallery was inspected at 24/32/48 px. Complex glyphs lose detail at 24 px; use tooltips/labels and prefer 32/48 px for detailed action slots. Final live-HUD contrast, loading and texture sizing remain implementation work. The spell/effect art is a first visual pass, not proof of every game's observable state.

The effects research retains 75 source patterns and a 33-entry index of spells with lasting/permanent results in the local help. These counts include world/item/follower states. Phase and subject overlays are specified for runtime implementation; these PNGs are static base artwork.
