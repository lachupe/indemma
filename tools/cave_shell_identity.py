#!/usr/bin/env python3
"""The cave shell's byte-identity harness (PERF.48 H0): proves a change to the cave shell's code keeps every block it writes, in
minutes rather than a release bake.

    python3 tools/cave_shell_identity.py make  [--frames=SET] [--reference=FILE] [--seed=N] [--jobs=N] [--together] [--force]
    python3 tools/cave_shell_identity.py make  --from-bake=DIR [--reference=FILE] [--force]
    python3 tools/cave_shell_identity.py check [--frames=SET] [--reference=FILE] [--seed=N] [--jobs=N] [--together]
    python3 tools/cave_shell_identity.py show  [--reference=FILE]

`make` bakes each chosen frame alone (bake/cave_shell/step.py run(), one frame a run, one core) and keeps, per frame, the sha256 of
every block it writes, unpacked and packed, named by where the header puts it (storeys/S/tx,tz, secrets/ROOM:WORD, formations/S/tx,tz,
fields), of the header row with each block's offsets replaced by its digest, and of play_zones_cave.json; with the seconds the frame
took (wall and CPU). `check` bakes the same frames on this tree and compares: exit 0 when every digest is equal, 1 naming each frame's
first differing block (an unpacked difference is the geometry's; a packed one alone is zstd's), 2 when the inputs (edge table, map)
differ from the reference's, so the comparison would mean nothing. Make the reference from main before the change, check after it;
when main's cave shell changes the world on purpose (a new file version, new surfaces), make it again on the new main with one
command, `make --force` (the old one is kept beside it as reference.json.old).

SET: `default` (DEFAULT: goblin-town and moria, the two frames that are 61 % of the step, and small ones that cover a vast reach,
hidden ways into shell rooms and out, built rooms), `quick` (DEFAULT without the two large frames), or a comma list of frame names. A
check without --frames takes the reference's frames. The default reference: <storage>/cave-shell-identity/reference.json.

`--jobs`: the cave shell's pool (bake/cave_shell/step.py run(); default 1, in turn on one core, so a frame's CPU seconds compare;
0: BAKE_JOBS lowered by free memory, as the bake runs it). `--together`: all the frames in one run, the pool's whole schedule (its wall
and CPU seconds, and the peak memory of the run and its pool, PSS); a frame's digests are the same as when it is baked alone. `--from-bake
DIR`: a reference from a bake folder (a whole step's run, `python3 -m bake.cave_shell.step --out DIR`, on the same inputs); SET `all`:
every frame of the waves.

The run happens in a child process with PYTHONHASHSEED=--seed (default 0) and one thread for numpy's libraries; `check --seed=1`
against a reference made with seed 0 proves the bytes do not follow the string hash seed. `--env KEY=VALUE` sets the run's
environment, for a code swap behind a switch (a C++ kernel against the Python loop: make with it off, check with it on)."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import struct
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths  # noqa: E402

ROOT = paths.ROOT

BIG = ["space:goblin-town", "space:moria"]
QUICK = ["space:the-old-orc-caves", "space:dark-cave", "space:sloping-corridor", "space:the-zaugurz-outpost",
         "space:the-last-bridge-fortress"]
DEFAULT = BIG + QUICK
SETS = {"default": DEFAULT, "quick": QUICK, "big": BIG}
VERSION = 1


def default_reference():
    return os.path.join(paths.storage(), "cave-shell-identity", "reference.json")


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def file_sha(path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def blocks_of(row, path=""):
    """[(label, [offset, packed size, raw size], (holder, key))] of every block a frame's header row names: any list of three whole
    numbers (offsets are the header's only ones; its measures are floats), labelled by its path in the row (storeys/S/tx,tz,
    secrets/ROOM:WORD, formations/S/tx,tz, fields). Read from the row's shape, not a list of keys, so that a new file version
    (CSH6 and on) is read the same; `holder[key]` is replaced by the digest in the row's own digest."""
    out = []
    items = row.items() if isinstance(row, dict) else enumerate(row)
    for key, value in items:
        label = "%s/%s" % (path, key) if path else str(key)
        if isinstance(value, list) and len(value) == 3 and all(type(v) is int for v in value):
            out.append((label[:-len("/block")] if label.endswith("/block") else label, value, (row, key)))
        elif isinstance(value, (dict, list)):
            out += blocks_of(value, label)
    return out


def digest_file(path):
    """{frame: {"row": sha, "blocks": {label: [raw sha, packed sha, raw size]}}} of a cave_shell.bin."""
    from compression import zstd
    with open(path, "rb") as handle:
        data = handle.read()
    if data[:3] != b"CSH":
        raise ValueError("%s: not a cave shell file" % path)
    (length,) = struct.unpack("<I", data[4:8])
    header = json.loads(data[8:8 + length])
    body = data[8 + length:]
    out = {}
    for frame, row in header["frames"].items():
        row = json.loads(json.dumps(row))      # a copy whose offsets are replaced
        blocks = {}
        for label, (at, size, raw_size), (holder, key) in blocks_of(row):
            packed = body[at:at + size]
            raw = zstd.decompress(packed)
            if len(raw) != raw_size:
                raise ValueError("%s %s: %d bytes unpacked, the header says %d" % (frame, label, len(raw), raw_size))
            blocks[label] = [sha(raw), sha(packed), raw_size]
            holder[key] = blocks[label][0]
        out[frame] = {"row": sha(json.dumps(row, sort_keys=True, separators=(",", ":")).encode()), "blocks": blocks}
    return out


def zones_sha(standing, rooms):
    """The sha256 of play_zones_cave.json as a bake of the frame whose shell rooms are `rooms` alone writes it (zones.write()): the same
    whether the frame was baked alone or with others."""
    mine = {k: v for k, v in standing.items() if k in rooms}
    return sha((json.dumps({"rooms": mine}, separators=(",", ":")) + "\n").encode())


def digest_bake(out):
    """{frame: {"row", "blocks", "zones"}} of a bake folder's cave_shell.bin and play_zones_cave.json; the zones a frame's own."""
    with open(os.path.join(out, "play_zones_cave.json"), encoding="utf-8") as handle:
        standing = json.load(handle)["rooms"]
    with open(os.path.join(out, "cave_shell.bin"), "rb") as handle:
        data = handle.read(8)
        header = json.loads(handle.read(struct.unpack("<I", data[4:8])[0]))
    found = digest_file(os.path.join(out, "cave_shell.bin"))
    claimed = set()
    for frame, row in found.items():
        rooms = set(header["frames"][frame].get("rooms", ()))
        claimed |= rooms
        row["zones"] = zones_sha(standing, rooms)
    stray = sorted(set(standing) - claimed)
    if stray:
        raise ValueError("%s: zones of rooms no frame names: %s" % (out, ", ".join(stray[:5])))
    return found


class Peak:
    """The highest memory (PSS, so shared pages count once) of a process and its children, sampled twice a second."""

    def __init__(self, pid):
        import threading
        self.pid, self.gb, self.stop = pid, 0.0, threading.Event()
        self.thread = threading.Thread(target=self.watch, daemon=True)
        self.thread.start()

    def watch(self):
        import psutil
        while not self.stop.wait(0.5):
            try:
                top = psutil.Process(self.pid)
                total = 0
                for proc in [top] + top.children(recursive=True):
                    try:
                        total += proc.memory_full_info().pss
                    except (psutil.NoSuchProcess, psutil.AccessDenied):
                        pass
                self.gb = max(self.gb, total / 1073741824.0)
            except psutil.NoSuchProcess:
                return

    def end(self):
        self.stop.set()
        self.thread.join()
        return round(self.gb, 2)


def child(args):
    """In the child process: the frames baked (each alone, or --together in one run), digested, timed; the result as JSON to args.result."""
    import resource
    from bake.cave_shell import step
    frames = json.loads(args.frames_json)
    result = {}

    def cpu_now():
        mine, kids = resource.getrusage(resource.RUSAGE_SELF), resource.getrusage(resource.RUSAGE_CHILDREN)
        return mine.ru_utime + mine.ru_stime + kids.ru_utime + kids.ru_stime
    with tempfile.TemporaryDirectory(prefix="cs-identity-", dir=args.scratch) as scratch:
        for group in ([frames] if args.together else [[frame] for frame in frames]):
            out = os.path.join(scratch, "all" if args.together else group[0].replace(":", "_"))
            os.makedirs(out)
            wall, cpu = time.perf_counter(), cpu_now()
            line = step.run(out, group, args.edges, args.map, args.jobs)
            wall, cpu = time.perf_counter() - wall, cpu_now() - cpu
            found = digest_bake(out)
            for frame in group:
                result[frame] = dict(found[frame], seconds=round(wall, 2) if not args.together else None,
                                     cpu=round(cpu, 2) if not args.together else None, line=line)
                if not args.together:
                    print("  %-40s %7.1f s (cpu %7.1f s)  %d blocks" % (frame, wall, cpu, len(found[frame]["blocks"])), flush=True)
            if args.together:
                result["_run"] = {"seconds": round(wall, 2), "cpu": round(cpu, 2), "line": line}
                print("  %d frames together: %.1f s (cpu %.1f s); %s" % (len(group), wall, cpu, line), flush=True)
    with open(args.result, "w") as handle:
        json.dump(result, handle)


def inputs(edges, map_path):
    from bake.shared import map_seed
    return {"edges": file_sha(edges), "map": map_seed.file_digest(map_path, "sha256")}


def stamp():
    import numpy
    return {"python": platform.python_version(), "numpy": numpy.__version__, "glibc": "-".join(platform.libc_ver())}


def git_head():
    run = subprocess.run(["git", "-C", ROOT, "rev-parse", "HEAD"], capture_output=True, text=True)
    dirty = subprocess.run(["git", "-C", ROOT, "status", "--porcelain", "--untracked-files=no"], capture_output=True, text=True).stdout
    return run.stdout.strip() + ("+dirty" if dirty.strip() else "")


def bake_frames(frames, edges, map_path, seed, extra=(), jobs=1, together=False):
    """({frame: digest row}, the run's peak memory in GB) of `frames` baked on this tree in a child process; `extra` ["KEY=VALUE"] set in
    its environment (a kernel switched on or off), so that one reference proves a swap of the code that computes the bytes. `jobs`: the
    cave shell's pool (step.run()); `together`: one run of all the frames (their seconds in the result's "_run")."""
    scratch = paths.scratch()
    env = dict(os.environ, PYTHONHASHSEED=str(seed), OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", MKL_NUM_THREADS="1")
    env.update(dict(item.split("=", 1) for item in extra))
    with tempfile.NamedTemporaryFile(suffix=".json", dir=scratch, delete=False) as handle:
        result = handle.name
    try:
        proc = subprocess.Popen([sys.executable, os.path.abspath(__file__), "_child", "--frames-json", json.dumps(frames), "--edges", edges,
                                 "--map", map_path, "--result", result, "--scratch", scratch, "--jobs", str(jobs)]
                                + (["--together"] if together else []), env=env, cwd=ROOT)
        peak = Peak(proc.pid)
        code = proc.wait()
        gb = peak.end()
        if code != 0:
            raise SystemExit("the bake's child failed (exit %d)" % code)
        with open(result) as handle:
            return json.load(handle), gb
    finally:
        os.unlink(result)


def frames_of(text, reference=None, edges=None, map_path=None):
    if not text:
        return [f for f in reference["frames"]] if reference else DEFAULT
    if text == "all":
        from bake.cave_shell import rooms as room_data, step
        return step.wave_frames(table=room_data.sources(edges, map_path)[0])
    return SETS.get(text) or [f.strip() for f in text.split(",") if f.strip()]


def first_differences(want, got):
    """[(frame, words)] of each frame whose digests differ: the first differing block in the header's order, and how many."""
    out = []
    for frame, ref in want.items():
        row = got.get(frame)
        if row is None:
            out.append((frame, "not baked"))
            continue
        labels = list(ref["blocks"]) + [k for k in row["blocks"] if k not in ref["blocks"]]
        raw = [k for k in labels if ref["blocks"].get(k, [None])[0] != row["blocks"].get(k, [None])[0]]
        packed = [k for k in labels if k not in raw and ref["blocks"][k][1] != row["blocks"][k][1]]
        words = []
        if raw:
            words.append("%d of %d blocks differ unpacked, first %s" % (len(raw), len(labels), raw[0]))
        if packed:
            words.append("%d blocks differ only packed (zstd), first %s" % (len(packed), packed[0]))
        if ref["row"] != row["row"]:
            words.append("the header row differs")
        if ref["zones"] != row["zones"]:
            words.append("play_zones_cave.json differs")
        if words:
            out.append((frame, "; ".join(words)))
    return out


def timing_table(want, got):
    lines = ["  %-40s %9s %9s %7s" % ("frame", "ref cpu s", "now cpu s", "ratio")]
    tr = tn = 0.0
    for frame in want:
        if frame in got and want[frame].get("cpu") is not None and got[frame].get("cpu") is not None:
            a, b = want[frame]["cpu"], got[frame]["cpu"]
            tr, tn = tr + a, tn + b
            lines.append("  %-40s %9.1f %9.1f %7.2f" % (frame, a, b, b / max(a, 1e-9)))
    lines.append("  %-40s %9.1f %9.1f %7.2f" % ("total", tr, tn, tn / max(tr, 1e-9)))
    return "\n".join(lines)


def run_line(ref, got, gb):
    """The whole runs' seconds, the reference's and this one's, and this run's peak memory."""
    a, b = ref.get("_run"), got.get("_run")
    words = []
    if a:
        words.append("reference run %.1f s wall, %.1f s cpu" % (a["seconds"] or 0, a["cpu"] or 0))
    if b:
        words.append("this run %.1f s wall, %.1f s cpu" % (b["seconds"], b["cpu"]))
    else:
        words.append("this run %.1f s wall summed over the frames" % sum(r["seconds"] for r in got.values() if r.get("seconds")))
    return "; ".join(words) + "; peak memory %.2f GB (PSS, the run and its pool)" % gb


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("command", choices=["make", "check", "show", "_child"])
    ap.add_argument("--frames", help="default | quick | big | all (every frame of the waves) | a comma list of frames (check: the reference's)")
    ap.add_argument("--reference", help="the reference file (default <storage>/cave-shell-identity/reference.json)")
    ap.add_argument("--seed", type=int, default=0, help="PYTHONHASHSEED of the run (default 0)")
    ap.add_argument("--edges", default=os.path.join(ROOT, "data", "world", "edges.json.gz"))
    ap.add_argument("--map", help="the map (default: the bake's)")
    ap.add_argument("--force", action="store_true", help="make: overwrite a reference")
    ap.add_argument("--env", action="append", default=[], metavar="KEY=VALUE",
                    help="set in the run's environment (repeatable): e.g. MUME_BAKE_NATIVE=0 for the reference, =1 for the check")
    ap.add_argument("--jobs", type=int, default=1, help="the cave shell's pool (step.run(); default 1: in turn, one core; 0: BAKE_JOBS "
                                                         "lowered by free memory)")
    ap.add_argument("--together", action="store_true", help="bake the frames in one run (the pool's whole schedule), not each alone")
    ap.add_argument("--from-bake", metavar="DIR", help="make: the reference from a bake folder's cave_shell.bin and play_zones_cave.json "
                                                        "(made with this harness's inputs), not from a run here")
    ap.add_argument("--frames-json", help=argparse.SUPPRESS)
    ap.add_argument("--result", help=argparse.SUPPRESS)
    ap.add_argument("--scratch", help=argparse.SUPPRESS)
    args = ap.parse_args()
    if args.command == "_child":
        args.jobs = args.jobs or None
        child(args)
        return 0
    from bake.shared.mapxml import default_map
    map_path = args.map or default_map()
    path = args.reference or default_reference()
    if args.command == "show":
        with open(path) as handle:
            ref = json.load(handle)
        print("reference %s: made %s at %s, seed %s, %s" % (path, ref["made"], ref["head"], ref["seed"], ref["stamp"]))
        for frame, row in ref["frames"].items():
            if not frame.startswith("_"):
                print("  %-40s %s  %4d blocks" % (frame, "%7.1f s cpu" % row["cpu"] if row.get("cpu") is not None else "  (together)",
                                                   len(row["blocks"])))
        if "_run" in ref["frames"]:
            print("  run: %s" % ref["frames"]["_run"])
        return 0
    if args.command == "make":
        if os.path.exists(path) and not args.force:
            print("%s exists: --force to overwrite" % path)
            return 2
        if args.from_bake:
            got, gb = digest_bake(args.from_bake), 0.0
            head = "bake folder %s" % os.path.basename(os.path.normpath(args.from_bake))
        else:
            frames = frames_of(args.frames, edges=args.edges, map_path=map_path)
            print("cave shell identity: baking %d frames for the reference (seed %d, jobs %d%s)" % (
                len(frames), args.seed, args.jobs, ", together" if args.together else ""), flush=True)
            got, gb = bake_frames(frames, args.edges, map_path, args.seed, args.env, args.jobs, args.together)
            head = git_head()
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if os.path.exists(path):
            os.replace(path, path + ".old")
        ref = {"version": VERSION, "made": time.strftime("%Y-%m-%d %H:%M:%S"), "head": head, "seed": args.seed, "env": args.env,
               "jobs": args.jobs, "together": args.together, "peak_gb": gb, "stamp": stamp(), "inputs": inputs(args.edges, map_path), "frames": got}
        with open(path + ".tmp", "w") as handle:
            json.dump(ref, handle, indent=1)
        os.replace(path + ".tmp", path)
        frames = [f for f in got if not f.startswith("_")]
        print("reference written: %s (%d frames, %d blocks)" % (path, len(frames), sum(len(got[f]["blocks"]) for f in frames)))
        return 0
    with open(path) as handle:
        ref = json.load(handle)
    now = inputs(args.edges, map_path)
    if now != ref["inputs"]:
        print("the inputs differ from the reference's (%s): make a new reference from main on these inputs" %
              ", ".join(k for k in now if now[k] != ref["inputs"].get(k)))
        return 2
    if stamp() != ref["stamp"]:
        print("note: the toolchain differs from the reference's (%s against %s): a difference may be the toolchain's" % (stamp(), ref["stamp"]))
    frames = [f for f in frames_of(args.frames, ref, args.edges, map_path) if not f.startswith("_")]
    missing = [f for f in frames if f not in ref["frames"]]
    if missing:
        print("not in the reference: %s" % ", ".join(missing))
        return 2
    print("cave shell identity: checking %d frames against %s (seed %d, jobs %d%s, reference made at %s)" % (
        len(frames), path, args.seed, args.jobs, ", together" if args.together else "", ref["head"]), flush=True)
    got, gb = bake_frames(frames, args.edges, map_path, args.seed, args.env, args.jobs, args.together)
    want = {f: ref["frames"][f] for f in frames}
    print(timing_table(want, got))
    print("  " + run_line(ref["frames"], got, gb))
    differs = first_differences(want, got)
    for frame, words in differs:
        print("DIFFERS %s: %s" % (frame, words))
    if differs:
        return 1
    print("IDENTICAL: %d frames, %d blocks, every unpacked and packed digest, header row and zones equal" % (
        len(frames), sum(len(r["blocks"]) for r in want.values())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
