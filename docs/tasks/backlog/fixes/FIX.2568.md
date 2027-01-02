---
id: "FIX.2568"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Shader review"
verification: {"test": "test_land_shader.py no longer skips on the test machine and holds size and worst-case reads"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tools/land_shader_size.py --gate fails or refuses loudly on the installed compiler"
deep_check: "Compile the PERF.288 revision and main with one compiler"
track: "Shaders"
stage: "in-progress"
branch: "fix/land-gate-0102"
worktree: "shader-review"
stage_note: "Gate counts with a pinned compiler; worst-case reads beside it"
assignment: {"session": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "name": "Shader review", "machine": "archalpha", "worktree": "shader-review", "branch": "fix/land-gate-0102", "started": "2027-01-02T15:19:52Z"}
implementers: ["Shader review", "c0168a33-56c9-5e61-bb84-9c5f7681ab7a"]
review: {"reviewer": "Independent Claude Sonnet reviewer ac094d1f (read only)", "model": "Claude Sonnet", "day": "2027-01-02", "sha": "748abc9b97", "verdict": "land", "check": ["test_land_shader.py"], "measured": "5,806 at 98484c730e and 5,870 on main with pinned Mesa 26.2.7; 6,100 with the installed 26.3.3; reads at most 548/548/538", "remaining": "The reviewer's five findings were answered in fab9ce4900 (refusals, exit 3 on an unwritable cache, reads of every variant gated, loop end by function, tests); that commit is not independently reviewed", "source": "<storage>/shader-gate-0102/review-FIX.2568.md", "topic": {}, "recorded_by": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a"}
---

# FIX.2568 — The land shader's size gate is off on the test machine and counts size only: enforce it and add a count of work per pixel
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 3 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: the size gate of ADR 0553 runs on the test machine again, and a second number beside it says how much work a pixel does.
Depends on: none.
Constraints: ADR 0553 ("A land shader stays under 6,000 instructions. This is a hard gate."); FIX.1996 and the shader track ("Keep terrain loops dynamic"); 12-21 review finding L2 (no count of varyings, discards, reads in the gate), plan step 5, no ticket until now.

Fact and owner: the gate's owner is `tools/land_shader_size.py`.

## Acceptance

- `tools/land_shader_size.py --gate` fails on a shader over the limit on the test machine as it is installed today, or says loudly that it cannot judge; it never passes silently.
- It is known whether today's main is over 6,000 on the compiler the gate was set with.
- The tool also prints, and the gate holds, a worst-case count of texture reads along the longest path (loops multiplied out), per variant.

## Validation

`tests/test_land_shader.py` (it must no longer skip on the test machine), `tools/land_shader_size.py --gate`.

## Decisions and evidence

Measured 2027-01-02 on the test machine at 3ea7e1d927 (= origin/main), `tools/land_shader_size.py`:

| Variant | Instructions | Static texture instructions |
|---|---|---|
| land, Mobile | 6100 | 108 |
| land_lit, Mobile | 5689 | 108 |
| land, Compatibility | 5640 | 102 |

The machine's Mesa is 26.3.3; the gate is tied to 26.2.7 (`GATE_MESA`, line 22). With another version `--gate` exits 0 (line 100) and `tests/test_land_shader.py:123` skips. So the hard gate has not judged anything since the update, and the one number it would judge reads 6100. The last figure on 26.2.7 was 5806 (PERF.288, 2026-12-28). Whether the 294 more come from the compiler or from source landed since is not known: compile both revisions with one compiler.

What the number means. It is the size of the compiled text, a fair stand-in for compile time (82,241 before PERF.216, 43 s). It says nothing of the work per pixel: `KEEP_LOOP` (`land_body.gdshaderinc:5`, `int(min(cover_strength, 0.0))`) keeps 13 loops from being unrolled, which makes the text smaller and the work no smaller. That is a recorded choice (FIX.1996: "Preserve dynamic bounds where required for compiler size") and stays. Two consequences to write down: the 108 static reads are not the reads a pixel does (up to about 105 along one path, PERF.331), and the macro is only zero while `cover_strength` is not negative; FIX.1996 cured the same trap for the height.

Proposal (Fable's): pin the gate's compiler (a container or a vendored Mesa build with the version in the tool), or make the gate relative: compile main's merge base and the branch with whatever compiler is there and fail on growth past the limit measured on the base. Add the read count as a second gated number.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: compile 98484c730e (PERF.288) and 3ea7e1d927 with Mesa 26.3.3 to split compiler drift from source growth
Blockers / unverified: cause of the 294 instructions unknown

## Independent review 2027-01-02 · 748abc9b97 · Independent Claude Sonnet reviewer ac094d1f (read only)

- reviewer: Independent Claude Sonnet reviewer ac094d1f (read only)
- model: Claude Sonnet
- day: 2027-01-02
- sha: 748abc9b97
- verdict: land
- check: test_land_shader.py
- measured: 5,806 at 98484c730e and 5,870 on main with pinned Mesa 26.2.7; 6,100 with the installed 26.3.3; reads at most 548/548/538
- remaining: The reviewer's five findings were answered in fab9ce4900 (refusals, exit 3 on an unwritable cache, reads of every variant gated, loop end by function, tests); that commit is not independently reviewed
- source: <storage>/shader-gate-0102/review-FIX.2568.md
- recorded_by: c0168a33-56c9-5e61-bb84-9c5f7681ab7a

## Result 2027-01-02

Acceptance 2: main is not over the gate. With the pinned Mesa 26.2.7: 5,806 at 98484c730e (as PERF.288 recorded), 5,870 at 3ea7e1d927. With the installed 26.3.3 the same two read 6,053 and 6,100: the compiler adds about 247, the source 64 since 12-28. Branch fix/land-gate-0102 @ fab9ce4900: pinned compiler from the Arch archive (sha256 checked, unpacked in the user's cache folder, never installed), exit 3 and a failing test when it cannot judge, reads at most gated at 548. The reads gate is set at today's value by the session, not by the user: a change that adds a read needs the user's word or a saving elsewhere. PERF.333 is what the count found (397 of 548 in the hiding test).
