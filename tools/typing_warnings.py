#!/usr/bin/env python3
"""Counts the strict-typing warnings (FEAT.379) per folder, as the GDScript language server reports them.

    tools/typing_warnings.py                          every tracked .gd, a table per folder and per warning
    tools/typing_warnings.py res://src/shared/core    only the scripts under these folders (or files); faster
    tools/typing_warnings.py --zero res://src/shared/core
                                                      exit 1 unless the target warnings there are 0 (a package's proof)
    tools/typing_warnings.py --raw=FILE.jsonl         also every diagnostic, one JSON line each
    tools/typing_warnings.py --all-codes              the table counts every warning code, not only the five

How: a headless editor (`--headless --editor --lsp-port`, through tools/godot_slot.sh) serves the language server, and
a small client opens each script and records its diagnostics (the 2026-11-27 study's method, plan-strict-typing-2026-11).
The editor runs on a TEMPORARY PROJECT beside this checkout's scratch: every top-level entry of the checkout linked into
it, `project.godot` a copy without `debug/gdscript/warnings/directory_rules` and with the five warnings at Warn. So a
folder that project.godot still excludes is counted too (an excluded folder reports nothing, not even the default
warnings), and a warning does not become a parse error that hides the ones after it. The checkout's own files are not
changed; the editor's cache (.godot, linked) is the checkout's own.

The editor's start takes minutes (it scans the project; ~4 min on the test machine), the scripts ~100 s for all of
them. Everything runs in the foreground and the editor is stopped at the end, however the run ends.

The "excluded" column says whether project.godot's directory_rules exclude that folder now (0 = excluded).
"""
import argparse
import json
import os
import re
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ("UNTYPED_DECLARATION", "UNSAFE_PROPERTY_ACCESS", "UNSAFE_METHOD_ACCESS", "UNSAFE_CAST",
          "UNSAFE_CALL_ARGUMENT")
CODE = re.compile(r"^\(([A-Z_]+)\):")
RULES_KEY = "gdscript/warnings/directory_rules="


def directory_rules(text: str) -> dict:
    """The directory_rules of a project.godot's text: {res://path: 0|1}."""
    rules = {}
    lines = text.splitlines()
    for i, line in enumerate(lines):
        if line.startswith(RULES_KEY):
            body = line[len(RULES_KEY):]
            j = i
            while not body.rstrip().endswith("}"):
                j += 1
                body += "\n" + lines[j]
            for key, value in re.findall(r'"([^"]+)"\s*:\s*(\d+)', body):
                rules[key.rstrip("/")] = int(value)
    return rules


def strict_free_project(text: str) -> str:
    """project.godot without directory_rules, the five warnings at Warn (1)."""
    out, skipping = [], False
    for line in text.splitlines():
        if skipping:
            skipping = not line.rstrip().endswith("}")
            continue
        if line.startswith(RULES_KEY):
            skipping = not line.rstrip().endswith("}")
            continue
        m = re.match(r"gdscript/warnings/([a-z_]+)=", line)
        if m and m.group(1).upper() in TARGET:
            continue
        out.append(line)
    text = "\n".join(out) + "\n"
    warn = "".join("gdscript/warnings/%s=1\n" % code.lower() for code in TARGET)
    if "\n[debug]\n" in text:
        return text.replace("\n[debug]\n", "\n[debug]\n\n" + warn, 1)
    return text + "\n[debug]\n\n" + warn


def folder_of(path: str) -> str:
    """The rollout folder of a tracked path: src/<side>/<layer>, else its top folder."""
    parts = path.split("/")
    if parts[0] == "src" and len(parts) > 3:
        return "/".join(parts[:3])
    return parts[0] if len(parts) > 1 else "(root)"


def excluded_by(rules: dict, path: str):
    """The deepest rule over a res:// path (Godot 4.7.2: the deepest folder wins, files cannot be named)."""
    best, level = "", None
    for key, value in rules.items():
        if (path == key or path.startswith(key + "/")) and len(key) > len(best):
            best, level = key, value
    return level


class Lsp:
    def __init__(self, port: int, wait_s: float, editor: subprocess.Popen):
        deadline = time.time() + wait_s
        self.sock = None
        while time.time() < deadline:
            if editor.poll() == 75:
                print("typing_warnings: NO SLOT, nothing counted (neither pass nor failure; run it again)", file=sys.stderr)
                sys.exit(75)
            if editor.poll() is not None:
                sys.exit("typing_warnings: the editor ended (exit %s) before its language server answered" % editor.returncode)
            try:
                self.sock = socket.create_connection(("127.0.0.1", port), timeout=5)
                break
            except OSError:
                time.sleep(2)
        if self.sock is None:
            sys.exit("typing_warnings: no language server on port %d after %d s" % (port, wait_s))
        self.sock.settimeout(600)
        self.buf = b""

    def send(self, obj: dict) -> None:
        data = json.dumps(obj).encode()
        self.sock.sendall(b"Content-Length: %d\r\n\r\n" % len(data) + data)

    def recv(self) -> dict:
        while True:
            i = self.buf.find(b"\r\n\r\n")
            if i >= 0:
                header = self.buf[:i].decode()
                n = int([h for h in header.split("\r\n") if h.lower().startswith("content-length")][0].split(":")[1])
                if len(self.buf) >= i + 4 + n:
                    body, self.buf = self.buf[i + 4:i + 4 + n], self.buf[i + 4 + n:]
                    return json.loads(body)
            chunk = self.sock.recv(1 << 20)
            if not chunk:
                raise EOFError("the language server closed the connection")
            self.buf += chunk


def engine() -> str:
    out = subprocess.run(["bash", "-c", 'source tools/machine.sh >/dev/null 2>&1; engine_path'], cwd=ROOT,
                         capture_output=True, text=True, check=True)
    return out.stdout.strip()


def descendants(pid: int) -> list:
    """Every live process under pid, children first. godot_slot.sh runs the engine under `timeout`, which puts it in a
    process group of its own, so stopping the caller's group alone leaves the editor running."""
    parents = defaultdict(list)
    for entry in Path("/proc").iterdir():
        if entry.name.isdigit():
            try:
                stat = (entry / "stat").read_text()
            except OSError:
                continue
            parents[int(stat.rsplit(")", 1)[1].split()[1])].append(int(entry.name))
    out, todo = [], [pid]
    while todo:
        for child in parents.get(todo.pop(), []):
            out.append(child)
            todo.append(child)
    return out


def stop(editor: subprocess.Popen) -> None:
    """Stops the editor and everything godot_slot.sh started for it: TERM, then KILL after 30 s."""
    for sig in (signal.SIGTERM, signal.SIGKILL):
        pids = descendants(editor.pid)[::-1] + [editor.pid]
        for pid in pids:
            try:
                os.kill(pid, sig)
            except ProcessLookupError:
                pass
        deadline = time.time() + 30
        while time.time() < deadline and any(Path("/proc/%d" % p).exists() for p in pids if p != editor.pid):
            time.sleep(0.5)
        try:
            editor.wait(timeout=max(1.0, deadline - time.time()))
        except subprocess.TimeoutExpired:
            continue
        if not any(Path("/proc/%d" % p).exists() for p in pids if p != editor.pid):
            return


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def collect(files: list, wait_s: float) -> list:
    scratch = Path(os.environ.get("TMPDIR") or tempfile.gettempdir())
    if str(scratch) == "/tmp" or not scratch.is_dir():
        scratch = Path(subprocess.run(["bash", "-c", 'source tools/machine.sh >/dev/null 2>&1; echo "$SCRATCH"'],
                                      cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip())
    scratch.mkdir(parents=True, exist_ok=True)
    project = Path(tempfile.mkdtemp(prefix="typing-warnings-", dir=scratch))
    editor = None
    diags = []
    try:
        for entry in ROOT.iterdir():
            if entry.name not in ("project.godot", ".git"):
                (project / entry.name).symlink_to(entry)
        (project / "project.godot").write_text(strict_free_project((ROOT / "project.godot").read_text()))
        port = free_port()
        log = open(project / "editor.log", "w")
        editor = subprocess.Popen([str(ROOT / "tools/godot_slot.sh"), engine(), "--headless", "--editor", "--path",
                                   str(project), "--lsp-port", str(port)], cwd=ROOT, stdout=log,
                                  stderr=subprocess.STDOUT, start_new_session=True)
        began = time.time()
        lsp = Lsp(port, wait_s, editor)
        uri_root = "file://" + str(project)
        lsp.send({"jsonrpc": "2.0", "id": 0, "method": "initialize",
                  "params": {"processId": os.getpid(), "rootUri": uri_root, "rootPath": str(project),
                             "capabilities": {}}})
        while lsp.recv().get("id") != 0:
            pass
        lsp.send({"jsonrpc": "2.0", "method": "initialized", "params": {}})
        print("typing_warnings: language server up after %d s; %d scripts" % (time.time() - began, len(files)),
              file=sys.stderr, flush=True)
        began = time.time()
        for k, rel in enumerate(files):
            uri = uri_root + "/" + rel
            lsp.send({"jsonrpc": "2.0", "method": "textDocument/didOpen",
                      "params": {"textDocument": {"uri": uri, "languageId": "gdscript", "version": 1,
                                                  "text": (ROOT / rel).read_text(encoding="utf-8", errors="replace")}}})
            while True:
                m = lsp.recv()
                if m.get("method") != "textDocument/publishDiagnostics":
                    continue
                got = m["params"]["uri"]
                for d in m["params"]["diagnostics"]:
                    msg = d.get("message", "")
                    code = CODE.match(msg)
                    diags.append({"file": got[len(uri_root) + 1:], "line": d["range"]["start"]["line"] + 1,
                                  "severity": d.get("severity"), "code": code.group(1) if code else "ERROR",
                                  "message": msg})
                if got == uri:
                    break
            lsp.send({"jsonrpc": "2.0", "method": "textDocument/didClose", "params": {"textDocument": {"uri": uri}}})
            if k and k % 200 == 0:
                print("typing_warnings: %d/%d scripts, %d s" % (k, len(files), time.time() - began), file=sys.stderr,
                      flush=True)
    finally:
        if editor is not None:
            stop(editor)
        shutil.rmtree(project, ignore_errors=True)
    return diags


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("paths", nargs="*", help="res:// folders or files (default: every tracked .gd)")
    ap.add_argument("--zero", action="store_true", help="exit 1 unless the target warnings are 0 there")
    ap.add_argument("--raw", help="write every diagnostic to this JSON-lines file")
    ap.add_argument("--all-codes", action="store_true", help="count every warning code, not only the five")
    ap.add_argument("--wait", type=float, default=1800, help="seconds to wait for the language server (1800)")
    args = ap.parse_args()

    tracked = subprocess.run(["git", "ls-files", "*.gd"], cwd=ROOT, capture_output=True, text=True,
                             check=True).stdout.split()
    wanted = [p.removeprefix("res://").rstrip("/") for p in args.paths]
    files = [f for f in tracked if not wanted or any(f == w or f.startswith(w + "/") for w in wanted)]
    if not files:
        sys.exit("typing_warnings: no tracked .gd under %s" % ", ".join(args.paths))
    diags = collect(files, args.wait)
    if args.raw:
        with open(args.raw, "w") as out:
            for d in diags:
                out.write(json.dumps(d) + "\n")

    rules = directory_rules((ROOT / "project.godot").read_text())
    counted = [d for d in diags if args.all_codes or d["code"] in TARGET]
    errors = [d for d in diags if d["severity"] == 1 and d["code"] not in TARGET]
    per_folder = defaultdict(Counter)
    scripts = Counter(folder_of(f) for f in files)
    dirty = defaultdict(set)
    for d in counted:
        per_folder[folder_of(d["file"])][d["code"]] += 1
        dirty[folder_of(d["file"])].add(d["file"])
    codes = sorted({c for f in per_folder.values() for c in f} | set(TARGET)) if args.all_codes else list(TARGET)
    short = {c: c.replace("UNSAFE_", "").replace("_DECLARATION", "").replace("_ACCESS", "").lower()[:9] for c in codes}
    print("%-28s %8s %7s %8s  %s" % ("folder", "excluded", "scripts", "warnings",
                                       "  ".join("%9s" % short[c] for c in codes)))
    total = Counter()
    for folder in sorted(scripts):
        level = excluded_by(rules, "res://" + folder)
        row = per_folder[folder]
        total.update(row)
        print("%-28s %8s %7s %8d  %s" % (folder, "yes" if level == 0 else "no",
                                         "%d/%d" % (len(dirty[folder]), scripts[folder]), sum(row.values()),
                                         "  ".join("%9d" % row[c] for c in codes)))
    print("%-28s %8s %7d %8d  %s" % ("total", "", len(files), sum(total.values()),
                                     "  ".join("%9d" % total[c] for c in codes)))
    for d in errors:
        print("ERROR %s:%d %s" % (d["file"], d["line"], d["message"]))
    if args.zero and (sum(total[c] for c in TARGET) or errors):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
