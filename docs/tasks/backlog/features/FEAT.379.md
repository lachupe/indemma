---
id: "FEAT.379"
kind: "feature"
status: "open"
priority: "P3"
area: "code quality"
renamed_from: []
owner: "UI fixes session"
stage: "shots"
branch: "feat/strict-typing-1"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.379 — Strict GDScript typing: untyped and unsafe warnings as errors
## Goal and scope

Make Indemma's GDScript strictly typed: `debug/gdscript/warnings/untyped_declaration` and `unsafe_property_access`,
`unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument` at Error (the user, 2026-11-27, accepting a big diff,
branch conflicts, behaviour changes and more casts for JSON data). Not `inferred_declaration` (`:=` stays).
Plan, counts, risks and package order: [plan-strict-typing-2026-11](../../../current/plan-strict-typing-2026-11.md).
Rolled out folder by folder through `directory_rules`; the user starts the conversion when there is time.

## Acceptance

- `project.godot` holds the five warnings at Error; `directory_rules` excludes no folder of `src/`, `bake/`, `tools/`
  (tests/ per the user's decision in step 7).
- `tests/scripts_compile_smoke.gd` green: every script loads with the rules on.
- Every `@warning_ignore` of an unsafe warning carries a reason and is counted by a ceiling that only falls.
- The ADR recording the user's decision lands with step 0.

## Validation

Per package: the typing-warnings counter (step 0) shows 0 for the folder, `tools/quick_gate.sh` (it runs scripts_compile_smoke when a
`.gd` or `project.godot` changes) plus the folder's own smoke tests by name.

## Decisions and evidence

- 2026-11-27 study (origin/main 15c91e7da, headless editor LSP over all 1,487 scripts): 37,700 target warnings;
  src+bake ~11,700, tools 3,920, tests 22,087. All parameters and returns already typed; 65 untyped declarations.
  ~80 % of src is Variant data reads: `int/float/bool(Variant)` (5,844) and `as` casts from Variant (3,429).
- Typed assignment from Variant is allowed and run-time checked; it refuses strings and null where `float()` did not;
  `Array[T] = json_array` fails at run time (use `.assign()`). Warnings are debug-only: release exports unaffected.
- Speed: -10 to -50 % in micro loops, no visible frame change expected (GPU-bound, hot loops already typed).
- Decided (the user, 2026-11-29, through the coordinator): tests/ are converted too, after src/ (ADR 0173).

## Handoff / resume

Updated: 2026-11-29
Commit: feat/strict-typing-1 (step 1, on feat/strict-typing-0's step 0)
Step 1: `TypedRead` (src/shared/core/typed_read.gd; API and measured semantics in the plan, "Step 1 results": num, int_of,
flag, text, dict, arr, strings, fill and the one-value forms; a read gives what float()/int()/bool() gave and its default
where they were a script error: null, a missing key, bool() of a String). tests/typed_read_smoke.gd (fast). Converted to
0: src/shared/core 66 -> 0, src/shared/profile 9 -> 0, src/runtime/data 72 -> 0, src/runtime/profile 71 -> 0; their
directory_rules entries removed, typing.directory_rules_excluded 23 -> 19. Whole project 36,072 -> 35,857 (the new smoke
+1 in tests, the kept dump_layers.gd 2 in data). No architecture rule for JSON reads: the strict warnings refuse any other
read in a converted folder already (plan). `tools/typing_warnings.py --zero` on the four folders: 0.
Step 1 validation: scripts_compile_smoke, architecture_smoke, typed_read_smoke, creatures, item_classifier, weapons,
avatar_profiles, account_profiles, discovery_options, group_frames, xp_floor, io_queue, profile_creation, vocab_parity,
job_queue, startup_monitor, discovery, saved_store green; found_doors_smoke red on the base too (step 0 without step 1:
"a found hidden door is shown, and still never filled in by a key or by Tab"), not this step's.
Implemented: step 0. project.godot: the five warnings at Error, directory_rules excludes the 23 rollout folders (15
src/runtime and 5 src/shared layers, bake, tools, tests; no data entry: nothing loads data/; the retired dump_layers.gd stays, deleting it would stale a bake input). Godot
4.7.2: the deepest rule wins whatever the order, whole folder names match, a single file cannot be named.
tools/typing_warnings.py (LSP counter on a rules-free copy; `--zero PATHS` for a package's proof). architecture_smoke
check_typing() with ceilings typing.directory_rules_excluded 23 and typing.unsafe_warning_ignores 0. The 65 untyped
declarations typed. ADR 0173.
Validation: scripts_compile_smoke green with the rules on (1,492 scripts); architecture_smoke green, and red on a
planted reasonless `@warning_ignore("unsafe_cast")`; removing one entry (src/shared/profile) makes its script fail to
load; tools/quick_gate.sh before hand-over.
Baseline per folder (tools/typing_warnings.py on 9e971ad37 + step 0; later packages lower it; scripts = with any / all):

```
folder                       excluded scripts warnings  call_argu       cast  method_ac  property_
bake                              yes     6/7      291        102        173         15          1
src/runtime/app                   yes   19/22      201        138         45         18          0
src/runtime/bodies                yes   22/34      189        153         36          0          0
src/runtime/core                  yes    8/13      107         77         29          1          0
src/runtime/data                  yes     3/3       72         46         24          2          0
src/runtime/demo                  yes     5/5      184         28         14         72         70
src/runtime/editor                yes     3/4      114         75         31          7          1
src/runtime/features              yes   29/32      635        342        211         73          9
src/runtime/ground                yes    8/12       82         72          9          1          0
src/runtime/hud                   yes  90/121     1327        920        230         92         85
src/runtime/map                   yes   12/16      213        143         69          1          0
src/runtime/profile               yes     7/9       71         22         37         12          0
src/runtime/render                yes   11/16      220        176         44          0          0
src/runtime/rooms                 yes 130/153     2593       1935        620         38          0
src/runtime/session               yes   54/68      851        486        325         40          0
src/runtime/world                 yes   77/96     1713       1264        372         56         21
src/shared/core                   yes    8/15       66         55          9          2          0
src/shared/ground                 yes     5/6      122         72         50          0          0
src/shared/map                    yes   76/97     2250       1201        900        149          0
src/shared/profile                yes     1/1        9          3          4          2          0
src/shared/rooms                  yes     7/7      256        125        128          3          0
tests                             yes 489/572    20543       7647       1868       4728       6300
tools                             yes 155/183     3963       1742        594        631        996
total                                    1492    36072      16824       5822       5943       7483
```

Next action: land steps 0 and 1; then step 2 (the small quiet folders), each package with TypedRead or typed locals. tools/ and the big src folders go by file list without touching their entry until
the last package (plan, "Step 0 results").
Blockers / unverified: none; tests/ are converted too (decided 2026-11-29), after src/.
