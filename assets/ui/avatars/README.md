# Portrait pictures (avatars)

The HUD's portraits (the player's hero frame, the group's cards and roster) and the profile screen's picker take
their pictures from the catalogue `index.json` here, never from file names. Each entry has a stable `id`, the
`race`, `subrace`, `sex`, `class`, `variation`, `style` and the `image` path (`<race>/<class>/<sex>-NN.png`). The
reader is `src/runtime/profile/avatar_catalogue.gd`; the drawing is `src/runtime/hud/avatar_portrait.gd` (the whole square inside a
circle, no crop, so tall frames keep the crowns), which `UnitFrame.Portrait` extends.

- The player's portrait is the profile's saved choice (`avatar_id` in profile.json, picked in Game > Profile… > Edit).
  A profile with no choice, or with one that no longer fits its race and sex, keeps the race's silhouette
  (`assets/ui/silhouettes/`).
- A group member has no saved choice: `find_avatar(sex, class, name)` takes the catalogue's best fit for the race,
  sex and class MUME gives (healer prefers cleric art, ranger scout; a half-elf may take man or elf art); with no sex
  known, or nothing that fits, the silhouette stays.

`index.json` lists delivered portraits only. On 2026-10-24 the user kept 37: the 35 picked for the player bodies
(FEAT.110, `data/players/body-plan.json`), Schu's and the orc warrior's own (`orc--warrior--male--03`). The other
161, the earlier `legacy` PNGs among them, are parked in `keep/avatars/parked-2026-10-24/`, and their `prompts.json`
entries say `parked`. After generating more, run `python3 tools/avatar_write_metadata.py`: it writes each PNG's
metadata and sidecar and rebuilds `index.json` (archive: avatar-generation/CONTINUE-PORTRAITS.md (git tag docs-archive-2026-10-21) has the rest). Export
presets include `index.json`.
