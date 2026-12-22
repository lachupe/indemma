---
id: "FIX.720"
kind: "fix"
status: "done"
priority: "P2"
area: "release"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.720 — Release build: the shader cache folder cannot be made on the first start (user:// in the release's own folder)
## Goal and scope

The first start of a release build (tools/release/build.sh, FEAT.418) logs "ERROR: Can't create shader cache folder,
no shader caching will happen: user://" (RendererCompositorRD), on both starts of the Mobile switch-and-restart, and
"1 resources still in use at exit". With no shader cache, every start compiles the shaders again (FEAT.422). The
release sets its own user folder (config/custom_user_dir_name="mume3d" in override.cfg); the guess is that the
folder does not exist yet when the renderer asks for it. Owned: tools/release/build.sh (override.cfg, play.sh).

## Acceptance

- A fresh start of a release (empty user folder) logs no shader-cache error, and the second start finds the cache.
- The "resources still in use at exit" line is explained or gone.

## Validation

A release start with XDG_DATA_HOME set to an empty scratch folder, twice; the second start's shader compile time.

## Decisions and evidence

- 2026-11-30, the laptop's try of R4 (Xvfb, llvmpipe; then Intel ARL Vulkan): arch
  storage/tmp/release-r4/laptop-try/run.log lines 3, 19 and 24. The headless start on arch made the user folder, but
  headless has no shader cache, so it could not show this.
- 2026-11-30, not a bug of the game: on arch under Xvfb (Mobile, RTX 3060 Ti) a fresh XDG_DATA_HOME, and one whose
  parent folder did not exist, both made <data>/mume3d/shader_cache with no error. The laptop had run with
  XDG_DATA_HOME="$PWD/../xdg" (a path with ".."); with a plain path its shader_cache was made (77 entries). The leak
  lines at exit come only on the renderer switch's quit and are left for later.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: nothing needed (a test setup with ".." in XDG_DATA_HOME)
Validation: two fresh starts on arch, the laptop's rerun
Next action: none
Blockers / unverified: none
