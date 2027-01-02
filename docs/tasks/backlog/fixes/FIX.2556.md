---
id: "FIX.2556"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-93"
verification: {"scenario": "Opening the inventory doll of a saved character prints no 'read after the Loading step ended' line"}
topic_plan: "self"
fast_check: "kit_load_smoke saved_figures_kept: a saved character's High body asked after the step is no late read"
deep_check: "none: the same KitLoad path serves every kept model"
implementers: ["82397079-f234-57d0-a9fd-4b71b7ada218", "mume-93"]
stage: "handed-over"
branch: "fix/doll-body-preload-0102@3b9e9daa82"
worktree: "mume3d-doll-preload"
stage_note: "ready for coordinator; no bake"
assignment: {"session": "82397079-f234-57d0-a9fd-4b71b7ada218", "name": "mume-93", "machine": "archalpha", "worktree": "mume3d-doll-preload", "branch": "fix/doll-body-preload-0102@3b9e9daa82", "started": "2027-01-02T11:03:50Z"}
---

# FIX.2556 — The character's 4K body for the doll and the roster preview is read after the Loading step ended
## Goal and scope

Request: the user, 2027-01-02, "Small fix" with the warning quoted below.
Outcome: the body of a saved character, as the inventory doll and the roster preview draw it, is in memory when Play opens.
Constraints: ADR 0404 (amended): a model read after the Loading step is a bug; FEAT.102: a preview draws High.
Fact and owner: model.preload_list (src/runtime/render/model_preload.gd:listed)

## Acceptance

- Opening the inventory doll of a saved character prints no "is read after the Loading step ended" line for its body.
- The High copies of bodies no saved character uses are not loaded in the Loading step.

## Validation

kit_load_smoke, profiles_smoke, architecture_smoke

## Request and cause 2027-01-02

The user pasted the warning for characters/high/creatures/tripo/players/Man_Cleric_Male_Tripo.glb ('Small fix'). Cause: BodyStage draws the High copy, ModelPreload.listed() leaves texture tiers out. Fix: the Loading step also keeps the High copy of each saved character's body (ProfilesController.keep_figures). Not all 74 High copies: about 0.8 GB of video memory. Still read on demand, with the warning: a body first picked in the profile editor or examined on another player. Validation: kit_load_smoke, profiles_smoke, architecture_smoke.

## Request and cause 2027-01-02

The user pasted the warning for characters/high/creatures/tripo/players/Man_Cleric_Male_Tripo.glb ('Small fix'). Cause: BodyStage draws the High copy, ModelPreload.listed() leaves texture tiers out. Fix: the Loading step also keeps the High copy of each saved character's body (ProfilesController.keep_figures). Not all 74 High copies: about 0.8 GB of video memory. Still read on demand, with the warning: a body first picked in the profile editor or examined on another player. Validation: kit_load_smoke, profiles_smoke, architecture_smoke.

## State 2027-01-02

Branch fix/doll-body-preload-0102 @ 3b9e9daa82, pushed. kit_load_smoke, profiles_smoke, architecture_smoke passed (partial gate). Fresh review: land; findings in <storage>/doll-preload-0102/review.md. The smoke calls keep_figures() itself, so it does not guard the call in StartupWatch. Left, waiting for the run freeze to end: quick_gate --landing on the tip, one real start opening the doll, then PLEASE LAND. No bake needed.

## Proof 2027-01-02

Real headless start with a saved cleric (<storage>/doll-preload-0102/doll_probe.gd, probe.log): High body kept, 0 late reads when the preview stands it; control body of no saved character: 1 late read. Landing gate on 3b9e9daa82: red only in old_kit_smoke, room 101801 (MAPEDIT.1857, known on main); 16 Python modules passed. Independent review: land.
