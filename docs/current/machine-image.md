---
status: current
checked: 2026-12-30
---
# The machine image

One Docker image with the tools our work needs (FEAT.750): Ubuntu 24.04, Python with numpy and Pillow, static Qt Core, Godot, compilers. The
same image is meant for our machines and as the image a rented machine starts from. It holds no code, no game files, no packs and no keys.

## It does not touch the bake

The user, 2026-12-30: "i do not want this scripts, images etc to affect bake in any way. I mean, if we change them, it is our decision. Bake
does not start from 0 without data, does not rerender everything."

- No bake step reads a file of `tools/image/`, and no bake or landing script names the image. A changed image wakes no step.
- `run.sh` gives a command in the image the workspace read-only. It can write its own worktree, the shared `.git` folder and
  `<storage>/machine-image/`. The kept pieces, the kept runs, the caches of the bake and the worktree's `data/world` stay read-only, and it
  refuses the shared and the landing checkout. This guards against accidents, not against intent: with the host's processes visible, a
  command can reach what the same user can reach outside the image.
- A gate in the image leaves no gate record (`.git/gate-results` is read-only there), so a landing never counts one by mistake.
- Landing bakes run outside the image, as before. Moving them into it is a decision of the user's. Today that would run every step again,
  because a step's record holds the text of the Python version; so it is not done before kept results stay valid across the move.
- What the bake needs of a script is met by the image, not by a change of the script: `tools/headless_gpu_run.sh` belongs to step 8f and
  looks for NVIDIA's Vulkan file in `/usr/share/vulkan/icd.d`, so the image holds a link there.
  The look-ahead (`bake/look_ahead.py`) needs bubblewrap's overlays, which Ubuntu 24.04's version lacks, so the image builds 0.13.1.

*Held by* `tests/test_machine_image.py`.

## Files

| File in `tools/image/` | What it is |
|---|---|
| `Dockerfile` | the image; every download by checksum, every base by digest |
| `apt.list` | the Ubuntu packages, taken from one dated snapshot. apt stays on that date in the finished image: Vast's start script installs packages, and must not raise others. No ssh server: installing one makes private keys, which every copy of the image would share; Vast installs it on the machine |
| `python.lock` | the Python packages with their sums |
| `pins.py` | becomes `sitecustomize.py` of the image's Python, so that every Python process has the pins, also over ssh |
| `fingerprint.py`, `fingerprint.json` | 79 small calculations and what they must give |
| `NOTICE.md` | every part of the image with its licence and its source; the image holds it and the licence texts in `/opt/indemma`, because the image is public |
| `start_check.py` | says processor, graphics card and whether bwrap works, and compares the numbers; exit 1 when one differs |
| `build.sh TAG` | builds, checks and names `indemma-machine:TAG`; never replaces a tag; exit 75 when a package holds the machine at the start (a package may begin beside a running build) |
| `run.sh TAG COMMAND...` | runs a command of a worktree in the image. Each run has a `/tmp` of its own on the disk, gone when it ends: an overlay, which the look-ahead uses, cannot lie on the container's own file system |

## Why the pins

The same packages gave different numbers on two machines: OpenBLAS splits a long sum by its number of threads, and OpenBLAS and numpy take
other code on other processors. `pins.py` holds OpenBLAS to one thread and its Haswell code, and numpy to code for AVX2. With them all 79
calculations were equal on a Ryzen 5 9600X and a Ryzen 9 9950X (2026-12-30, `<keep>/machine-image-1230/image-python-*.json`). A processor without AVX2 and FMA is refused. Another kind of
processor is trusted when `start_check.py` passes on it, not before. That whole bake steps come out equal is not proven by this.

## A new version

Change the files, then `tools/image/build.sh TAG` with a new tag. When the numbers move on purpose, record them with
`python3 /opt/indemma/fingerprint.py` in the new image and commit `fingerprint.json`. The Qt layer comes from the private Linux builder of
the releases (`tools/release/linux/Dockerfile`), so a build elsewhere needs a login to the registry.
