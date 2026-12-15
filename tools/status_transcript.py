"""A session's own output on the status page (tools/status_page.py): the recent part of a Claude Code session's
transcript, read by the session's id from the board, shown as the user's prompts, the replies and one folded line per
tool call, with a box that sends the session a board message and a link that opens it in Claude.

    GET /session/<id>        the view (the id is a session the board lists; nothing else is read)
    GET /session/<id>/feed   the entries as JSON, polled by the view
"""
import datetime
import status_post
import hashlib
import html
import json
import re
import shlex
import subprocess
import threading
import time
from pathlib import Path

UUID = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")
BRIDGE = re.compile(r"session_[A-Za-z0-9]{8,64}")
ROUTE = re.compile(r"/session/([^/]*)(/feed)?")
REMINDER = re.compile(r"<system-reminder[^>]*>.*?</system-reminder>\s*", re.S)
PEER = re.compile(r'<cross-session-message[^>]*from-name="([^"]*)"[^>]*>\s*(.*?)\s*(?:</cross-session-message>|$)', re.S)
NOISE = ("<local-command-caveat>", "<task-notification>", "<command-message>")
CLAUDE_CODE = "https://claude.ai/code/"
TAIL_BYTES = 4_000_000
SHOWN = 200
TEXT_CUT = 12000
PEER_CUT = 1500
RESULT_CUT = 800
INPUT_CUT = 160
REMOTE_SECONDS = 20
REMOTE_FRESH = 8
REMOTE = 'f=$(ls -t ~/.claude/projects/*/%s.jsonl 2>/dev/null | head -n 1) && [ -n "$f" ] && tail -c %d "$f"'
POLL_LOCAL, POLL_REMOTE = 4, 10
UNREACHABLE = "The transcript of a session on {place} is not reachable from this machine: open the board there."
MISSING = "No transcript was found for this session."


def e(text) -> str:
    return html.escape(str(text), quote=True)


def cut(text: str, size: int) -> str:
    text = text.strip()
    return text if len(text) <= size else text[:size].rstrip() + f" … ({len(text) - size} more characters)"


def blocks(content) -> list[dict]:
    if isinstance(content, str):
        return [{"type": "text", "text": content}]
    return [one for one in content if isinstance(one, dict)] if isinstance(content, list) else []


def plain_text(content) -> str:
    parts = []
    for one in blocks(content):
        if one.get("type") == "text" and isinstance(one.get("text"), str):
            parts.append(one["text"])
        elif one.get("type") == "image":
            parts.append("[image]")
    return "\n".join(parts)


def short_input(name: str, given) -> str:
    if not isinstance(given, dict):
        return ""
    keys = {"Bash": "command", "Read": "file_path", "Edit": "file_path", "Write": "file_path", "Grep": "pattern",
            "Glob": "pattern", "Agent": "description", "Task": "description", "WebFetch": "url", "Skill": "skill"}
    value = given.get(keys.get(name, ""))
    if not isinstance(value, str):
        value = next((v for v in given.values() if isinstance(v, str) and v.strip()), "")
    line = " ".join(value.split())
    return line if len(line) <= INPUT_CUT else line[:INPUT_CUT] + " …"


def clock_time(stamp) -> str:
    try:
        return datetime.datetime.fromisoformat(str(stamp).replace("Z", "+00:00")).astimezone().strftime("%H:%M")
    except ValueError:
        return ""


def said_by_user(text: str) -> str:
    text = REMINDER.sub("", text).strip()
    return "" if not text or text.startswith(NOISE) else text


def entries(lines) -> list[dict]:
    found: list[dict] = []
    tools: dict[str, dict] = {}
    for line in lines:
        try:
            row = json.loads(line)
        except ValueError:
            continue
        if not isinstance(row, dict) or row.get("isSidechain"):
            continue
        at, ident = clock_time(row.get("timestamp")), str(row.get("uuid") or len(found))
        kind, message = row.get("type"), row.get("message") if isinstance(row.get("message"), dict) else {}
        if kind == "system" and row.get("subtype") == "compact_boundary":
            found.append({"kind": "mark", "id": ident, "at": at, "text": "the conversation was compacted here"})
        elif kind == "assistant":
            for n, one in enumerate(blocks(message.get("content"))):
                if one.get("type") == "text" and isinstance(one.get("text"), str) and one["text"].strip():
                    found.append({"kind": "reply", "id": f"{ident}.{n}", "at": at, "text": cut(one["text"], TEXT_CUT)})
                elif one.get("type") == "tool_use":
                    name = str(one.get("name") or "tool")
                    tool = {"kind": "tool", "id": f"{ident}.{n}", "at": at, "name": name,
                            "input": short_input(name, one.get("input")), "result": None, "error": False}
                    tools[str(one.get("id"))] = tool
                    found.append(tool)
        elif kind == "user" and not row.get("isCompactSummary"):
            content = message.get("content")
            for one in blocks(content):
                if one.get("type") == "tool_result" and str(one.get("tool_use_id")) in tools:
                    tool = tools[str(one.get("tool_use_id"))]
                    tool["result"], tool["error"] = cut(REMINDER.sub("", plain_text(one.get("content"))).strip(), RESULT_CUT), bool(one.get("is_error"))
            text = said_by_user(plain_text([b for b in blocks(content) if b.get("type") != "tool_result"]))
            if not text:
                continue
            peers = list(PEER.finditer(text)) if row.get("isMeta") else []
            for n, peer in enumerate(peers):
                found.append({"kind": "peer", "id": f"{ident}.{n}", "at": at, "who": peer.group(1), "text": cut(peer.group(2), PEER_CUT)})
            if not peers and not row.get("isMeta"):
                found.append({"kind": "prompt", "id": ident, "at": at, "text": cut(text, TEXT_CUT)})
    return found[-SHOWN:]


def entry_html(one: dict) -> str:
    when = f'<time>{e(one["at"])}</time>'
    if one["kind"] == "tool":
        result = one["result"]
        body = (f'<pre class="{"bad" if one["error"] else ""}">{e(result)}</pre>' if result
                else '<p class="dim">no result yet</p>' if result is None else '<p class="dim">empty result</p>')
        return (f'<details class="e tool" data-id="{e(one["id"])}"><summary><b>{e(one["name"])}</b> '
                f'<code>{e(one["input"])}</code>{when}</summary>{body}</details>')
    if one["kind"] == "mark":
        return f'<div class="e mark" data-id="{e(one["id"])}">{e(one["text"])} {when}</div>'
    who = {"prompt": "you", "reply": "Claude", "peer": f'from {one.get("who") or "another session"}'}[one["kind"]]
    return f'<div class="e {one["kind"]}" data-id="{e(one["id"])}"><div class="who">{e(who)} {when}</div><div class="text">{e(one["text"])}</div></div>'


def feed(found: list[dict], note: str = "") -> dict:
    inner = "".join(entry_html(one) for one in found) or f'<p class="dim">{e(note or "Nothing said yet.")}</p>'
    return {"key": hashlib.sha1(inner.encode()).hexdigest()[:16], "html": inner, "count": len(found), "note": note}


def tail_lines(data: bytes, whole: bool) -> list[str]:
    lines = data.decode("utf-8", "replace").splitlines()
    return lines if whole else lines[1:]


def local_tail(config: Path, ident: str) -> list[str] | None:
    if not UUID.fullmatch(ident):
        return None
    root = (config / "projects").resolve()
    found = []
    for path in config.glob(f"projects/*/{ident}.jsonl"):
        try:
            if path.is_file() and path.resolve().is_relative_to(root):
                found.append((path.stat().st_mtime, path))
        except OSError:
            continue
    for _, path in sorted(found, reverse=True):
        try:
            with path.open("rb") as handle:
                size = handle.seek(0, 2)
                handle.seek(max(0, size - TAIL_BYTES))
                return tail_lines(handle.read(), size <= TAIL_BYTES)
        except OSError:
            continue
    return None


def remote_tail(host: str, ident: str, run=subprocess.run) -> list[str] | None:
    if not UUID.fullmatch(ident):
        return None
    try:
        done = run(["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=8", host, REMOTE % (shlex.quote(ident), TAIL_BYTES)],
                   capture_output=True, timeout=REMOTE_SECONDS)
    except (subprocess.TimeoutExpired, OSError):
        return None
    if done.returncode != 0 or not done.stdout:
        return None
    return tail_lines(done.stdout, len(done.stdout) < TAIL_BYTES)


def claude_link(one: dict) -> str:
    bridge = str(one.get("bridge") or "")
    return CLAUDE_CODE + bridge if BRIDGE.fullmatch(bridge) else ""


STYLE = """
:root { color-scheme: light dark; --plane: #eef2f6; --surface: #fff; --ink: #172436; --muted: #4a5a70; --line: #d6dfeb;
  --action: #1857a8; --you: #edf5ff; --peer: #fff7e7; --warn: #a43828; }
@media (prefers-color-scheme: dark) { :root { --plane: #101923; --surface: #182332; --ink: #edf3fa; --muted: #b0bed1;
  --line: #36465c; --action: #95c2ff; --you: #203854; --peer: #3e2e20; --warn: #ffaba0; } }
* { box-sizing: border-box; }
body { margin: 0; background: var(--plane); color: var(--ink); font: 14px/1.5 system-ui, sans-serif; }
a { color: var(--action); }
header { position: sticky; top: 0; background: var(--surface); border-bottom: 1px solid var(--line); padding: .7rem 1rem; z-index: 2; }
header h1 { font-size: 1.15rem; margin: 0; }
header .row { display: flex; flex-wrap: wrap; gap: .4rem 1rem; align-items: baseline; }
main { width: min(100% - 2rem, 70rem); margin: 1rem auto 12rem; display: flex; flex-direction: column; gap: .45rem; }
.dim { color: var(--muted); }
.e { background: var(--surface); border: 1px solid var(--line); border-radius: 8px; padding: .5rem .75rem; }
.e time { color: var(--muted); font-size: .8rem; margin-left: .5rem; }
.who { font-weight: 600; font-size: .85rem; color: var(--muted); }
.text { white-space: pre-wrap; overflow-wrap: anywhere; }
.prompt { background: var(--you); border-color: var(--action); }
.peer { background: var(--peer); }
.tool { padding: .25rem .75rem; font-size: .85rem; }
.tool summary { cursor: pointer; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.tool code { color: var(--muted); }
.tool pre { white-space: pre-wrap; overflow-wrap: anywhere; margin: .4rem 0; max-height: 24rem; overflow: auto; }
.tool pre.bad { color: var(--warn); }
.mark { text-align: center; color: var(--muted); background: none; border-style: dashed; }
form { position: fixed; bottom: 0; left: 0; right: 0; background: var(--surface); border-top: 1px solid var(--line); padding: .6rem 1rem; }
form .inner { width: min(100%, 70rem); margin: auto; display: flex; gap: .6rem; align-items: flex-end; }
textarea { flex: 1; font: inherit; padding: .4rem; border-radius: 6px; border: 1px solid var(--line); background: var(--plane); color: var(--ink); }
button { font: inherit; padding: .45rem .9rem; border-radius: 6px; border: 1px solid var(--action); background: var(--action); color: var(--surface); cursor: pointer; }
#jump { position: fixed; right: 1rem; bottom: 7rem; display: none; }
"""

SCRIPT = """
const page = document.body.dataset;
const list = document.getElementById("entries");
const bottom = () => window.innerHeight + window.scrollY >= document.body.scrollHeight - 60;
const jump = document.getElementById("jump");
const down = () => window.scrollTo(0, document.body.scrollHeight);
let key = page.key;
jump.addEventListener("click", down);
window.addEventListener("scroll", () => { jump.style.display = bottom() ? "none" : "block"; });
const pull = async () => {
  if (document.hidden) return;
  const got = await fetch(location.pathname.replace(/\\/$/, "") + "/feed", { cache: "no-store" }).catch(() => null);
  if (!got || !got.ok) { document.getElementById("state").textContent = "not reachable, trying again"; return; }
  const data = await got.json();
  document.getElementById("state").textContent = data.count + " entries, followed live";
  if (data.key === key) return;
  key = data.key;
  const follow = bottom();
  const open = new Set([...list.querySelectorAll("details[open]")].map((d) => d.dataset.id));
  list.innerHTML = data.html;
  list.querySelectorAll("details").forEach((d) => { if (open.has(d.dataset.id)) d.open = true; });
  if (follow) down();
};
down();
setInterval(pull, Number(page.poll) * 1000);
const form = document.getElementById("say");
if (form) form.addEventListener("submit", async (ev) => {
  ev.preventDefault();
  const button = form.querySelector("button");
  button.disabled = true;
  const token = document.querySelector('meta[name="page-token"]').content;
  const sent = await boardFetch("/say", { method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token, to: page.to, text: form.text.value }) }).finally(() => { button.disabled = false; });
  form.querySelector(".said").textContent = await sent.text();
  if (sent.ok) form.text.value = "";
});
"""


def view(one: dict, data: dict, token: str, poll: int) -> str:
    name = one.get("name") or str(one.get("id", ""))[:8]
    link = claude_link(one)
    opened = (f'<a href="{e(link)}" target="_blank" rel="noopener noreferrer">Open in Claude</a>' if link
              else '<span class="dim">no Claude link known for this session</span>')
    box = (f'<form id="say" autocomplete="off"><div class="inner"><textarea name="text" rows="2" maxlength="4000" required '
           f'placeholder="A board message to {e(name)}: it reads it at its next turn"></textarea>'
           '<button type="submit">Send</button><span class="said dim" aria-live="polite"></span></div></form>') if token else ""
    return "\n".join([
        "<!doctype html>", '<html lang="en"><head><meta charset="utf-8">',
        '<meta name="viewport" content="width=device-width, initial-scale=1">',
        f'<meta name="page-token" content="{e(token)}">', f"<title>{e(name)} · output</title><style>{STYLE}</style></head>",
        f'<body data-key="{e(data["key"])}" data-poll="{poll}" data-to="{e(one.get("id") or name)}">',
        f'<header><div class="row"><h1>{e(name)}</h1><span class="dim">{e(one.get("status") or "?")} · {e(one.get("place") or "unknown")}'
        f' ({e(one.get("machine") or "?")})</span>{opened}<a href="/#sessions">the board</a>'
        f'<span id="state" class="dim">{data["count"]} entries</span></div></header>',
        f'<main id="entries">{data["html"]}</main><button id="jump" type="button">Newest</button>', box,
        f"<script>{status_post.SCRIPT}{SCRIPT}</script></body></html>", ""])


class Transcripts:
    def __init__(self, machine: str, config: Path, host: str = "", run=subprocess.run, clock=time.monotonic):
        self.machine, self.config, self.host, self.run, self.clock = machine, Path(config), host, run, clock
        self.lock = threading.Lock()
        self.kept: dict[str, tuple[float, list[str] | None]] = {}

    def reach(self, one: dict) -> str:
        if one.get("machine") == self.machine:
            return "here"
        return "remote" if self.host and one.get("place") == "the test machine" else ""

    def lines(self, one: dict, ident: str) -> list[str] | None:
        if self.reach(one) == "here":
            return local_tail(self.config, ident)
        with self.lock:
            kept = self.kept.get(ident)
        if kept and self.clock() - kept[0] < REMOTE_FRESH:
            return kept[1]
        got = remote_tail(self.host, ident, self.run)
        with self.lock:
            self.kept[ident] = (self.clock(), got)
        return got

    def __call__(self, path: str, sessions: list[dict], token: str) -> tuple[int, bytes, str]:
        match = ROUTE.fullmatch(path)
        ident = match.group(1) if match else ""
        one = next((s for s in sessions if UUID.fullmatch(ident) and s.get("id") == ident), None)
        if not one:
            return 404, b"no such session on the board", "text/plain; charset=utf-8"
        how = self.reach(one)
        if not how:
            data = feed([], UNREACHABLE.format(place=one.get("place") or "another machine"))
        else:
            got = self.lines(one, ident)
            data = feed(entries(got), "") if got is not None else feed([], MISSING if how == "here" else UNREACHABLE.format(place=one.get("place")))
        if match.group(2):
            return 200, json.dumps(data).encode(), "application/json"
        return 200, view(one, data, token, POLL_LOCAL if how == "here" else POLL_REMOTE).encode(), "text/html; charset=utf-8"
