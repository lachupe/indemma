#!/usr/bin/env python3
"""Godot import cache report, prune and dedupe (FEAT.154, "Performance advisers 2026-10-29": the disk items; O4).

    tools/import_cache.py [--root PATH] report [--all-worktrees] [--json]
    tools/import_cache.py [--root PATH] prune [--dry-run]
    tools/import_cache.py [--root PATH] dedupe --all-worktrees [--apply | --dry-run]
    tools/import_cache.py ready|fill --from MAIN      for tools/worktree_setup.sh (a pruned cache must still count as ready)
    tools/import_cache.py fill --from MAIN [--copy]  fill HARD-LINKS (PERF.51 step 9: 3.5 GB and minutes per new worktree
                                                     before); a file that cannot be linked (another filesystem) is copied

How Godot names the cache (.godot/imported, read from the main checkout and the .import files, 2026-10-29)
    Every importable source (res://assets/x/y.png) has a text file beside it, y.png.import. Its [remap] section names the
    result, `path="res://.godot/imported/y.png-<md5>.ctex"` (`path.s3tc=` and the like for per-platform variants), and
    its [deps] section lists `source_file="res://assets/x/y.png"` and `dest_files=[...]`. The <md5> is the md5 of the
    source's res:// path (not of its content), so one source keeps one name for ever, in every checkout. Beside each
    imported file Godot keeps `y.png-<md5>.md5` (source_md5 and dest_md5 lines); the sidecar belongs to the same
    `<base>-<md5>` prefix as the file it describes. Extensions seen: .ctex, .ctexarray, .scn, .md5.

What is stale (per checkout)
    A file in .godot/imported that no .import file names any more (the asset was renamed or deleted, or its import
    settings now write another file), or that only an .import names whose source_file no longer exists. A `.md5` sidecar
    is stale when no live file shares its `<base>-<md5>` prefix. Godot never reads a stale file; the next scan would
    drop it. One caveat: a source that is missing only because a store pack has not been pulled into the checkout
    (tools/store.sh pull) counts as missing, so run prune on a worktree that is complete (tools/worktree_setup.sh).

Safety rules (hard requirements; each has a test in tests/test_import_cache.py)
    1. Never touch a checkout that has a Godot process running in it: every /proc/<pid> whose executable or first
       argument is a Godot binary is read for its cwd and its arguments (`--path` and any other absolute path); the
       checkout whose root (the deepest one, since .claude/worktrees nest inside main) contains one of them is busy
       and is skipped, with a line saying so. prune refuses; dedupe skips it; report only reads and marks it.
    2. Never delete a file another checkout's .import still names. prune removes names from ONE checkout's own
       .godot/imported only. If that directory (or a file in it) resolves outside the checkout (a shared or symlinked
       cache) the checkout is refused or the file skipped, so another checkout's cache is never reached.
    3. Everything has --dry-run. dedupe is a dry run unless --apply is given; --dry-run overrides --apply.
    4. dedupe links only byte-identical files (equal size and equal content hash) with the same name, on the same
       filesystem, between non-busy checkouts, and only files that are live in their own checkout (stale ones are
       prune's). The link is made under a temporary name and renamed over the old file, so no name is ever missing.
       Godot's editor saves by writing a temporary file and renaming it over the path (safe save, on by default), which
       breaks a link instead of writing through it (fact-check, from the engine source); do not use tools that write
       an imported file in place.
    5. Nothing outside .godot/imported is deleted or modified.
    6. fill links a file only from --from's LIVE files into a name this checkout lacks (it never replaces a name), so a new
       worktree shares main's bytes from the start, as a later dedupe would; rules 2 and 4's safe save keeps them apart
       once either side reimports.
"""
import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import subprocess
import sys

IMPORTED = os.path.join(".godot", "imported")
NAME_RE = re.compile(r'res://\.godot/imported/([^"\]\s,]+)')
SOURCE_RE = re.compile(r'^source_file="res://([^"]*)"', re.M)
PREFIX_RE = re.compile(r"^(.*-[0-9a-f]{32})\.")


# ---------------------------------------------------------------- discovery

def git_toplevel(path="."):
    out = subprocess.run(["git", "-C", path, "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    if out.returncode != 0:
        raise SystemExit("not inside a git checkout: " + path)
    return os.path.realpath(out.stdout.strip())


def list_worktrees(path="."):
    """Real paths of every checkout of this repository (main first), existing directories only."""
    out = subprocess.run(["git", "-C", path, "worktree", "list", "--porcelain"], capture_output=True, text=True)
    if out.returncode != 0:
        raise SystemExit("git worktree list failed: " + out.stderr.strip())
    roots = []
    for line in out.stdout.splitlines():
        if line.startswith("worktree ") and os.path.isdir(line[len("worktree "):]):
            roots.append(os.path.realpath(line[len("worktree "):]))
    return roots


def under(path, root):
    return path == root or path.startswith(root.rstrip(os.sep) + os.sep)


def deepest_root(path, roots):
    best = None
    for r in roots:
        if under(path, r) and (best is None or len(r) > len(best)):
            best = r
    return best


def busy_roots(roots, proc="/proc"):
    """{root: description} of the checkouts with a Godot process in them (cwd, --path or any absolute argument)."""
    busy = {}
    try:
        pids = [p for p in os.listdir(proc) if p.isdigit()]
    except OSError:
        return busy
    for pid in pids:
        d = os.path.join(proc, pid)
        try:
            with open(os.path.join(d, "cmdline"), "rb") as f:
                argv = [a.decode("utf-8", "replace") for a in f.read().split(b"\0") if a]
        except OSError:
            continue
        if not argv:
            continue
        try:
            exe = os.readlink(os.path.join(d, "exe"))
        except OSError:
            exe = ""
        if not any("godot" in os.path.basename(n).lower() for n in (argv[0], exe)):
            continue
        try:
            cwd = os.path.realpath(os.readlink(os.path.join(d, "cwd")))
        except OSError:
            cwd = ""
        paths = [cwd] if cwd else []
        for i, a in enumerate(argv[1:], 1):
            if a.startswith("--path="):
                a = a[len("--path="):]
            if a.startswith("/"):
                paths.append(os.path.realpath(a))
            elif cwd and argv[i - 1] == "--path":
                paths.append(os.path.realpath(os.path.join(cwd, a)))
        for p in paths:
            r = deepest_root(p, roots)
            if r:
                busy.setdefault(r, "pid %s %s" % (pid, os.path.basename(argv[0])))
    return busy


# ---------------------------------------------------------------- the cache of one checkout

def import_files(root, others=()):
    """Every *.import file of a checkout (symlinked folders followed once; nested checkouts and .godot skipped)."""
    others = {os.path.realpath(o) for o in others if os.path.realpath(o) != root}
    seen = set()
    out = []
    for cur, dirs, files in os.walk(root, followlinks=True):
        real = os.path.realpath(cur)
        if real in seen:
            dirs[:] = []
            continue
        seen.add(real)
        keep = []
        for d in dirs:
            p = os.path.join(cur, d)
            rp = os.path.realpath(p)
            if d in (".git", ".godot", ".claude") or rp in others:
                continue
            if rp != root and os.path.exists(os.path.join(p, ".git")):
                continue                                    # a nested checkout
            keep.append(d)
        dirs[:] = keep
        out += [os.path.join(cur, f) for f in files if f.endswith(".import")]
    return out


def live_names(root, others=()):
    """(names, prefixes): the files in .godot/imported that a .import with an existing source names."""
    names, prefixes = set(), set()
    for imp in import_files(root, others):
        try:
            with open(imp, encoding="utf-8", errors="replace") as f:
                text = f.read()
        except OSError:
            continue
        text = text.split("[params]", 1)[0]
        m = SOURCE_RE.search(text)
        if m and not os.path.exists(os.path.join(root, m.group(1))):
            continue                                        # source gone: what it names is stale
        for n in NAME_RE.findall(text):
            names.add(n)
            pm = PREFIX_RE.match(n)
            if pm:
                prefixes.add(pm.group(1))
    return names, prefixes


def is_live(name, names, prefixes):
    if name in names:
        return True
    return name.endswith(".md5") and name[:-4] in prefixes


def scan(root, others=()):
    """{'dir', 'files': [(name, size, (dev, ino), live)]} for one checkout; dir None when it has no cache."""
    d = os.path.join(root, IMPORTED)
    if not os.path.isdir(d):
        return {"dir": None, "files": []}
    names, prefixes = live_names(root, others)
    files = []
    with os.scandir(d) as it:
        for e in it:
            if not e.is_file(follow_symlinks=False):
                continue
            st = e.stat(follow_symlinks=False)
            files.append((e.name, st.st_size, (st.st_dev, st.st_ino), is_live(e.name, names, prefixes)))
    return {"dir": d, "files": files}


def summarize(root, s):
    stale = [f for f in s["files"] if not f[3]]
    return {"root": root, "files": len(s["files"]), "bytes": sum(f[1] for f in s["files"]),
            "stale_files": len(stale), "stale_bytes": sum(f[1] for f in stale), "has_cache": s["dir"] is not None}


# ---------------------------------------------------------------- commands

def human(n):
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024 or unit == "GB":
            return ("%d %s" % (n, unit)) if unit == "B" else ("%.1f %s" % (n, unit))
        n /= 1024.0


def report(roots, allroots):
    busy = busy_roots(allroots)
    rows, inodes, live_keys, stale_keys = [], {}, set(), {}
    for r in roots:
        s = scan(r, allroots)
        row = summarize(r, s)
        row["busy"] = busy.get(r, "")
        rows.append(row)
        for _n, size, key, live in s["files"]:
            inodes[key] = size
            (live_keys.add(key) if live else stale_keys.setdefault(key, size))
    totals = {"checkouts": len(rows), "files": sum(r["files"] for r in rows), "bytes_listed": sum(r["bytes"] for r in rows),
              "bytes_on_disk": sum(inodes.values()), "stale_files": sum(r["stale_files"] for r in rows),
              "stale_bytes_listed": sum(r["stale_bytes"] for r in rows),
              "stale_bytes_freed_by_pruning_all": sum(s for k, s in stale_keys.items() if k not in live_keys)}
    return rows, totals


def cmd_report(args):
    root = git_toplevel(args.root or ".")
    allroots = list_worktrees(root)
    rows, t = report(allroots if args.all_worktrees else [root], allroots)
    if args.json:
        print(json.dumps({"checkouts": rows, "totals": t}, indent=1))
        return 0
    print("%-62s %8s %10s %8s %10s  %s" % ("checkout", "files", "size", "stale", "stale size", "note"))
    for r in rows:
        note = ("BUSY (%s)" % r["busy"]) if r["busy"] else ("" if r["has_cache"] else "no import cache")
        print("%-62s %8d %10s %8d %10s  %s" % (r["root"], r["files"], human(r["bytes"]), r["stale_files"],
                                                 human(r["stale_bytes"]), note))
    print("TOTAL %d checkouts: %d files, %s listed (%s on disk, hard links once); stale %d files, %s listed "
          "(%s really freed by pruning all)" % (t["checkouts"], t["files"], human(t["bytes_listed"]), human(t["bytes_on_disk"]),
                                                t["stale_files"], human(t["stale_bytes_listed"]),
                                                human(t["stale_bytes_freed_by_pruning_all"])))
    return 0


def prune_root(root, allroots, dry_run):
    """Remove the stale files of one checkout. Returns (files, bytes, refusal message)."""
    busy = busy_roots(allroots)
    if root in busy:
        return 0, 0, "refused: a Godot process is running here (%s)" % busy[root]
    imp = os.path.join(root, IMPORTED)
    if not os.path.isdir(imp):
        return 0, 0, "no import cache"
    if not under(os.path.realpath(imp), root):
        return 0, 0, "refused: %s resolves outside the checkout (a shared cache)" % IMPORTED
    n = size = 0
    for name, sz, _key, live in scan(root, allroots)["files"]:
        if live:
            continue
        path = os.path.join(imp, name)
        if not dry_run:
            try:
                os.unlink(path)
            except OSError as e:
                print("  could not remove %s: %s" % (name, e), file=sys.stderr)
                continue
        n += 1
        size += sz
    return n, size, ""


def cmd_prune(args):
    root = git_toplevel(args.root or ".")
    allroots = list_worktrees(root)
    n, size, msg = prune_root(root, allroots, args.dry_run)
    if msg:
        print("%s: %s" % (root, msg), file=sys.stderr)
        return 3
    print("%s: %s %d stale files, %s" % (root, "would remove" if args.dry_run else "removed", n, human(size)))
    return 0


def file_hash(path):
    h = hashlib.blake2b(digest_size=20)
    with open(path, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def plan_dedupe(roots, allroots=None, busy=None):
    """([(canonical, [duplicates], size, inodes_freed)], {skipped root: why}). Identical = same name, size, content hash."""
    allroots = allroots or roots
    busy = busy_roots(allroots) if busy is None else busy
    skipped = {r: busy[r] for r in roots if r in busy}
    use = [r for r in roots if r not in busy]
    by_key = {}
    for r in use:
        imp = os.path.join(r, IMPORTED)
        if not os.path.isdir(imp) or not under(os.path.realpath(imp), r):
            continue
        for name, size, key, live in scan(r, allroots)["files"]:
            if live:
                by_key.setdefault((name, size), []).append((os.path.join(imp, name), key, use.index(r)))
    cands = [(k, items) for k, items in by_key.items() if len({i[1] for i in items}) > 1]
    paths = [i[0] for _k, items in cands for i in items]
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        digest = dict(zip(paths, ex.map(file_hash, paths)))
    groups = []
    for (_name, size), items in cands:
        by_hash = {}
        for it in items:
            by_hash.setdefault(digest[it[0]], []).append(it)
        for same in by_hash.values():
            same.sort(key=lambda i: i[2])
            canon = same[0]
            moved = [i for i in same[1:] if i[1] != canon[1] and i[1][0] == canon[1][0]]
            if moved:
                groups.append((canon[0], [i[0] for i in moved], size, {i[1] for i in moved}))
    return groups, skipped


def cmd_dedupe(args):
    if not args.all_worktrees:
        print("dedupe needs --all-worktrees", file=sys.stderr)
        return 5
    root = git_toplevel(args.root or ".")
    roots = list_worktrees(root)
    apply = args.apply and not args.dry_run
    groups, skipped = plan_dedupe(roots)
    for r, why in skipped.items():
        print("skipped (Godot running, %s): %s" % (why, r))
    saved = nlinks = 0
    for canon, dups, size, inodes in groups:
        saved += size * len(inodes)
        nlinks += len(dups)
        if not apply:
            continue
        for d in dups:
            tmp = d + ".dedupe-tmp"
            try:
                if os.path.getsize(d) != size or os.path.getsize(canon) != size:
                    continue
                os.link(canon, tmp)
                os.replace(tmp, d)
            except OSError as e:
                print("  could not link %s: %s" % (d, e), file=sys.stderr)
                try:
                    os.unlink(tmp)
                except OSError:
                    pass
    print("%s: %d identical files in %d groups to hard-link; %s %s" % (
        "applied" if apply else "dry run", nlinks, len(groups), "saved" if apply else "would save", human(saved)))
    return 0


def live_files(root, allroots):
    return [n for n, _s, _k, live in scan(root, allroots)["files"] if live]


def cmd_ready(args):
    """worktree_setup.sh's readiness count: this checkout's cache against the files LIVE in --from (the main checkout)."""
    here = git_toplevel(args.root or ".")
    src = os.path.realpath(args.source)
    want = set(live_files(src, [src]))
    have = {n for n in os.listdir(os.path.join(here, IMPORTED))} if os.path.isdir(os.path.join(here, IMPORTED)) else set()
    got = len(want & have)
    print("%d of %d" % (got, len(want)))
    return 0 if got * 10 >= len(want) * 9 else 3


def fill_from(here, src, link=True):
    """Bring the files live in src that here's cache lacks (never overwrites; stale files are not brought): a hard link,
    or a copy where linking fails (another filesystem) or link is False. Returns (linked, copied)."""
    import shutil
    dst = os.path.join(here, IMPORTED)
    os.makedirs(dst, exist_ok=True)
    linked = copied = 0
    for name in live_files(src, [src]):
        d = os.path.join(dst, name)
        if os.path.lexists(d):
            continue
        s = os.path.join(src, IMPORTED, name)
        if link:
            try:
                os.link(s, d)
                linked += 1
                continue
            except OSError:
                link = False   # one failure (EXDEV, EPERM) is the filesystem's answer for every file: copy the rest
        shutil.copy2(s, d)
        copied += 1
    return linked, copied


def cmd_fill(args):
    """worktree_setup.sh's fill: link (or with --copy, copy) the files live in --from that this checkout's cache lacks."""
    here = git_toplevel(args.root or ".")
    src = os.path.realpath(args.source)
    linked, copied = fill_from(here, src, link=not args.copy)
    print("linked %d and copied %d live files from %s" % (linked, copied, src))
    return 0


def missing_imports(root, under=()):
    """The .import files (source present) whose imported file is not in .godot/imported: an asset a branch brought that no
    import has run for (the lcplants models of FEAT.290 stood as stand-ins in a capture, 2026-11-16)."""
    have = set(os.listdir(os.path.join(root, IMPORTED))) if os.path.isdir(os.path.join(root, IMPORTED)) else set()
    out = []
    for imp in import_files(root):
        rel = os.path.relpath(imp, root)
        if under and not any(rel.startswith(u.rstrip("/") + "/") for u in under):
            continue
        try:
            with open(imp, encoding="utf-8", errors="replace") as f:
                text = f.read().split("[params]", 1)[0]
        except OSError:
            continue
        m = SOURCE_RE.search(text)
        if not m or not os.path.exists(os.path.join(root, m.group(1))):
            continue
        names = re.findall(r'^path[.\w]*="res://\.godot/imported/([^"]+)"', text, re.M)   # names may hold spaces
        if names and not any(n in have for n in names):
            out.append(rel)
    return out


def cmd_missing(args):
    """List the .import files whose imported file is missing; exit 4 when any is (render_capture_set.sh then imports)."""
    here = git_toplevel(args.root or ".")
    found = missing_imports(here, args.under or ())
    for rel in found[:20]:
        print(rel)
    if len(found) > 20:
        print("... %d in all" % len(found))
    return 4 if found else 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", help="a checkout to start from (default: the current one)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("report", help="size and stale part of each import cache")
    p.add_argument("--all-worktrees", action="store_true")
    p.add_argument("--json", action="store_true")
    p = sub.add_parser("prune", help="remove the stale files of this checkout")
    p.add_argument("--dry-run", action="store_true")
    p = sub.add_parser("dedupe", help="hard-link identical imported files across worktrees (dry run unless --apply)")
    p.add_argument("--all-worktrees", action="store_true")
    p.add_argument("--apply", action="store_true")
    p.add_argument("--dry-run", action="store_true")
    for name, helptext in (("ready", "exit 0 when 90 percent of the files live in --from are here (worktree_setup.sh)"),
                           ("fill", "hard-link (or copy) the files live in --from that are missing here")):
        p = sub.add_parser(name, help=helptext)
        p.add_argument("--from", dest="source", required=True)
        if name == "fill":
            p.add_argument("--copy", action="store_true", help="copy instead of hard-linking")
    p = sub.add_parser("missing", help="the .import files whose imported file is missing (exit 4 when any)")
    p.add_argument("--under", action="append", help="only below this folder (repeatable), e.g. assets")
    args = ap.parse_args(argv)
    command = {"missing": cmd_missing, "report": cmd_report, "prune": cmd_prune,
               "dedupe": cmd_dedupe, "ready": cmd_ready, "fill": cmd_fill}[args.cmd]
    if args.cmd not in ("prune", "dedupe") or args.dry_run or (args.cmd == "dedupe" and not args.apply):
        return command(args)
    import fcntl
    lock = os.environ.get("BAKE_LOCK")
    if not lock:
        tool = os.path.join(os.path.dirname(os.path.abspath(__file__)), "store_paths.py")
        storage = subprocess.check_output([sys.executable, tool, "storage"], text=True).strip()
        lock = os.path.join(storage, "bake.lock")
    with open(lock, "a") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            print("Cache cleanup deferred: bake or package lock held.", file=sys.stderr)
            return 75
        return command(args)


if __name__ == "__main__":
    sys.exit(main())
