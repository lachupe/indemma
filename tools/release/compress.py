#!/usr/bin/env python3
"""Compresses a release's files into standalone zstd chunks for download (FEAT.424 slice 4, ADR 0193).

    python3 tools/release/compress.py OUT_DIR [--manifest OUT_DIR/packs/manifest.json] [--previous OLD_DIR]
        [--level 19] [--jobs N] [--chunk-bytes 134217728]

Every file the manifest names (each pack, each engine file, the launcher) is cut into fixed CHUNK-byte pieces of its
bytes and each piece compressed as one standalone zstd frame (level 19, long matching over the chunk: --long=WINDOW_LOG),
written flat to OUT_DIR/chunks/ as `<flat name>.<sha12>.<size>.zst.<n>`, sha12 the first twelve hex digits of the WHOLE
file's sha256 and <size> the chunk size (128m): a chunk's name never stands for other bytes (the delta on R2 is
cumulative and immutable by key; a version name can repeat across builds made without --previous; and a file cut at
another size gives other chunks under the same file sha). A file that fits in one chunk is one chunk, `.zst.0`.

CHUNK counts RAW bytes, the file's bytes before compression: 128 MiB of input a chunk (the user, 2026-12-05: "For the
next releases, make parts like 100Mb big", after a 27 MB launcher.exe stood beside its twin indemma.exe). Compressed, a
chunk comes out from about 30 % of that (the executables, the code pack) to nearly all of it (already compressed
textures): about 80 MB on a release's average, never more than about 128 MB.

Files with the same bytes (launcher.exe is indemma.exe, launcher.x86_64 is indemma.x86_64) share their chunks: the
second names the first's chunk files, so each is made and uploaded once (the launcher fetches a chunk by its name and
checks its sum; two files may name one chunk of one sum). The file's manifest entry (or its part, for an entry of several
files) gains `chunks: [{file, bytes, sha256, raw_bytes}]`; its own `bytes` and `sha256` keep their meaning (the whole
uncompressed file the launcher installs and checks). The manifest is rewritten in place; sign it afterwards.

The launcher fetches the chunks one by one, checks each chunk's sha256, decompresses it with the known raw size
(Godot's PackedByteArray.decompress, MODE_ZSTD) and appends it to the staged file. Godot's decoder accepts a window of
up to 2^27 (zstd's default limit); a chunk is 2^26 bytes, so the frame's window never passes it (the probe,
tests/zstd_probe_smoke.gd, decompresses one real frame).

--previous names an older release folder: a chunk already made there for the same whole file (its name carries the
file's sha) is copied instead of compressed again. The zstd command line does the work (one process per chunk, --jobs
at once, each single-threaded so the output does not depend on the machine's thread count).
"""
import argparse
import concurrent.futures
import hashlib
import json
import os
import shutil
import subprocess
import sys

CHUNK = 128 << 20  # RAW bytes of input a chunk (see above)
LEVEL = 19
WINDOW_LOG = 27  # 2^27 = CHUNK: the window never needs more than the chunk; Godot's decoder takes up to 2^27
FOLDER = "chunks"


def size_label(chunk):
    """The chunk size in a chunk's name: "128m" for whole mebibytes, else the bytes ("1000b", tests)."""
    return f"{chunk >> 20}m" if chunk % (1 << 20) == 0 else f"{chunk}b"


def chunk_name(file, sha256, index, chunk=CHUNK):
    return f"{os.path.basename(file)}.{sha256[:12]}.{size_label(chunk)}.zst.{index}"


def files_of(manifest):
    """The dicts that stand for one file each (an entry of one file, or each part of an entry of several)."""
    for entry in manifest.get("packs", []):
        if entry.get("parts"):
            yield from entry["parts"]
        else:
            yield entry


def _compress_one(source, offset, size, target, level):
    """Compresses `size` bytes of `source` from `offset` into `target`; returns (bytes, sha256) of the frame."""
    with open(source, "rb") as handle:
        handle.seek(offset)
        data = handle.read(size)
    temporary = target + ".tmp"
    result = subprocess.run(["zstd", f"-{level}", f"--long={WINDOW_LOG}", "-T1", "-q", "-f", "--no-progress",
                             f"--stream-size={len(data)}", "-c"], input=data, capture_output=True)
    if result.returncode != 0:
        raise SystemExit(f"compress.py: zstd failed on {source} at {offset}: {result.stderr.decode(errors='replace')}")
    with open(temporary, "wb") as handle:
        handle.write(result.stdout)
    os.replace(temporary, target)
    return len(result.stdout), hashlib.sha256(result.stdout).hexdigest()


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def compress(out_dir, manifest_path=None, previous=None, level=LEVEL, jobs=None, chunk=CHUNK, say=print):
    """Writes the chunks of every file the manifest names and the manifest with their `chunks`; returns the manifest."""
    manifest_path = manifest_path or os.path.join(out_dir, "packs", "manifest.json")
    with open(manifest_path) as handle:
        manifest = json.load(handle)
    folder = os.path.join(out_dir, FOLDER)
    os.makedirs(folder, exist_ok=True)
    old_folder = os.path.join(previous, FOLDER) if previous else None
    work = []  # (record, source, offset, size, target)
    raw_total = 0
    made = {}  # a whole file's sha256 -> its chunk records: a file of the same bytes names the same chunks
    for item in files_of(manifest):
        source = os.path.join(out_dir, item["file"])
        size = os.path.getsize(source)
        if size != item["bytes"]:
            raise SystemExit(f"compress.py: {item['file']} has {size} bytes, the manifest names {item['bytes']}")
        raw_total += size
        if item["sha256"] in made:
            item["chunks"] = [dict(record) for record in made[item["sha256"]]]
            continue
        records = []
        made[item["sha256"]] = records
        for index, offset in enumerate(range(0, max(size, 1), chunk)):
            piece = min(chunk, size - offset)
            name = chunk_name(item["file"], item["sha256"], index, chunk)
            record = {"file": name, "bytes": -1, "sha256": "", "raw_bytes": piece}
            records.append(record)
            target = os.path.join(folder, name)
            reuse = os.path.join(old_folder, name) if old_folder else ""
            if reuse and os.path.isfile(reuse):
                shutil.copyfile(reuse, target)
                record["bytes"], record["sha256"] = os.path.getsize(target), sha256_file(target)
                continue
            work.append((record, source, offset, piece, target))
        item["chunks"] = records
    with concurrent.futures.ProcessPoolExecutor(max_workers=jobs or os.cpu_count()) as pool:
        futures = {pool.submit(_compress_one, source, offset, size, target, level): record
                   for record, source, offset, size, target in work}
        for future in concurrent.futures.as_completed(futures):
            futures[future]["bytes"], futures[future]["sha256"] = future.result()
    for item in files_of(manifest):  # files sharing another's chunks take their sizes and sums, now known
        first = made[item["sha256"]]
        if item["chunks"] is not first:
            item["chunks"] = [dict(record) for record in first]
    unique = {c["file"]: c["bytes"] for item in files_of(manifest) for c in item["chunks"]}
    packed = sum(unique.values())
    with open(manifest_path, "w") as handle:
        json.dump(manifest, handle, indent="\t")
        handle.write("\n")
    say(f"compress.py: {raw_total / 1e6:.1f} MB in {len(unique)} chunks, "
        f"{packed / 1e6:.1f} MB compressed ({100 * packed / max(raw_total, 1):.0f} %), {len(work)} made")
    return manifest


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("out")
    parser.add_argument("--manifest")
    parser.add_argument("--previous", help="an older release folder whose chunks/ may be reused")
    parser.add_argument("--level", type=int, default=LEVEL)
    parser.add_argument("--jobs", type=int)
    parser.add_argument("--chunk-bytes", type=int, default=CHUNK, help="RAW input bytes a chunk (tests; releases: 128 MiB)")
    args = parser.parse_args(argv)
    if not shutil.which("zstd"):
        raise SystemExit("compress.py: no zstd command (install zstd)")
    compress(args.out, args.manifest, args.previous, args.level, args.jobs, args.chunk_bytes,
             say=lambda line: print(line, file=sys.stderr))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
