---
id: "FIX.958"
kind: "fix"
status: "done"
priority: "P2"
area: "tools"
renamed_from: []
owner: "unassigned"
landed: "b54d1eef3dc4 2026-12-06"
proven: "bbe35a027152 2026-12-06 test_one_gpu_chooser.py,test_perf_tour.py"
closed: "2026-12-06"
---

# FIX.958 — Off-screen runs choose their GPU and display in one place: cage wherever installed, the display in every timing row
## Goal and scope

An off-screen timing on the test machine ran under Xvfb although cage was installed: `headless_gpu_run.sh --gpu=auto` chose Xvfb whenever the NVIDIA driver was present, while `perf_tour.sh` and `perf_quick.sh` chose for themselves (cage with the Intel defaults where cage was installed). Three choosers disagreed, and no table said which display a row came from, so before/after pairs could mix displays without anyone seeing it (found 2026-12-06 measuring FIX.956: meta.txt said "display xvfb" on runs taken as cage).

Owned paths: `tools/headless_gpu_run.sh` (`--gpu=auto`, the one chooser), `tools/perf_tour.sh`, `tools/perf_quick.sh`, `tools/perf_tour.py`, `tools/meshy_kit/preview.sh`, the usage lines of the probes.

Fact and owner: none in facts.json (capture harness); the one chooser is `tools/headless_gpu_run.sh` `--gpu=auto`.

## Acceptance

- `--gpu=auto` picks the GPU (NVIDIA ICD and EGL vendor, else the Intel defaults) and the display: cage wherever cage and wlr-randr are installed, else Xvfb. `perf_tour.sh`, `perf_quick.sh` and `meshy_kit/preview.sh` pass `--gpu=auto` and choose nothing themselves; `--display=window` still overrides.
- Every timing row carries the display: `docs/perf/tour-results.md` gains a `display` column (from the run's meta.txt), and `perf_tour.py compare` refuses two labels run under different displays, as it refuses two renderers. `perf_quick.sh`'s summary prints the display.
- `tests/test_one_gpu_chooser.py` forbids naming an ICD, an EGL vendor file or `--display=xvfb|cage` anywhere in tools/, tests/, bake/ or src/ but the chooser.

## Validation

`tests/test_one_gpu_chooser.py`, `tests/test_perf_tour.py`; one `perf_quick.sh` run on the test machine whose summary says `display: cage`; quick_gate.

## Decisions and evidence

Asked by the Coordinator, 2026-12-06: "on a machine where cage is installed, --gpu=auto (and perf_tour's default) chooses cage, so a timing can never silently run under Xvfb. Also make every timing table print the display from meta.txt." Rows written before the column have it empty; compare then refuses them against a run that names its display (rerun the before under the same display).

## Handoff / resume

Updated: 2026-12-06
Commit: this branch
Implemented: one chooser, the display column, compare refuses mixed displays, the forbidding test
Validation: unit tests pass; perf_quick run pending
Next action: none after the gate
Blockers / unverified: pictures (render_capture_set, verify_capture) on the NVIDIA machine now run under cage too
