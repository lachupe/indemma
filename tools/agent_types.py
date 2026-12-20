#!/usr/bin/env python3
"""The worker types of ADR 0412 for every agent we run (FEAT.656): one neutral source per type in docs/agents/types,
and the native form Claude Code, Codex and Antigravity read, generated from it; and the skills' discovery links (FEAT.665).

    tools/agent_types.py            # write each harness's files and skill links
    tools/agent_types.py --check    # exit 1 when a generated file or link is missing, stale, edited by hand or left over

A source is front matter (description, tools in neutral words, tier: the
model tier) and the card text. sizes.json defines the compaction windows. Claude Code reads .claude/agents/indemma-TYPE.md, Antigravity .agents/agents/indemma-TYPE.md,
Codex .codex/agents/indemma-TYPE.toml (a role for spawned agents; `codex exec` takes the same limits as flags, see
tools/status_providers.py typed_command).

A skill's one body is skills/GROUP/NAME/SKILL.md, GROUP a group of docs/agents/skills.md. Claude Code finds skills only at
.claude/skills/NAME. Codex discovers only .agents/skills/indemma-index. A real folder there is reported,
never removed.
"""
import argparse
import json
import os
import sys
from dataclasses import dataclass
from functools import cache
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "docs/agents/types"
TIERS = ("standard",)
CLAUDE_TOOLS = {"shell": ["Bash"], "read": ["Read"], "search": ["Glob", "Grep"], "edit": ["Edit"], "write": ["Write"],
                "web": ["WebFetch"]}
AGY_TOOLS = {"shell": ["run_command", "command_status", "send_command_input"], "read": ["view_file", "list_dir"],
             "search": ["grep_search", "find_by_name"], "edit": ["replace_file_content", "multi_replace_file_content"],
             "write": ["write_to_file"], "web": ["search_web", "read_url_content"]}
FORMS = {".claude/agents": ".md", ".agents/agents": ".md", ".codex/agents": ".toml"}
SKILLS = "skills"
CLAUDE_SKILLS = ".claude/skills"
CODEX_SKILLS = ".agents/skills"
SKILL_LINKS = (CLAUDE_SKILLS, CODEX_SKILLS)


@dataclass(frozen=True)
class AgentType:
    kind: str
    description: str
    tools: tuple[str, ...]
    tier: str
    card: str
    size: str = "small"

    @property
    def compact(self) -> int:
        return windows()[self.size]

    @property
    def name(self) -> str:
        suffix = "" if self.size == "small" else f"-{self.size}"
        return f"indemma-{self.kind}{suffix}"

    @property
    def writes(self) -> bool:
        return bool({"edit", "write"} & set(self.tools))


@cache
def windows() -> dict[str, int]:
    limits = json.loads((SOURCE / "sizes.json").read_text(encoding="utf-8"))
    if set(limits) != {"small", "medium", "large"} or any(type(n) is not int or n <= 0 for n in limits.values()):
        raise ValueError("sizes.json needs positive integer limits for small, medium and large")
    if not limits["small"] < limits["medium"] < limits["large"]:
        raise ValueError("worker sizes must increase")
    return limits


def load(path: Path, size: str = "small") -> AgentType:
    if size not in windows():
        raise ValueError(f"unknown worker size: {size}")
    text = path.read_text(encoding="utf-8")
    parts = text.split("---\n", 2)
    if len(parts) != 3 or parts[0]:
        raise ValueError(f"{path.name}: no front matter")
    head = {}
    for line in parts[1].splitlines():
        key, sep, value = line.partition(": ")
        if not sep or key in head:
            raise ValueError(f"{path.name}: bad front matter line {line!r}")
        head[key] = value.strip()
    if set(head) != {"status", "checked", "description", "tools", "tier"}:
        raise ValueError(f"{path.name}: front matter needs status, checked, description, tools, tier")
    tools = tuple(word.strip() for word in head["tools"].split(","))
    if not tools or any(word not in CLAUDE_TOOLS for word in tools) or len(set(tools)) != len(tools):
        raise ValueError(f"{path.name}: tools must be distinct words of {', '.join(CLAUDE_TOOLS)}")
    if head["tier"] not in TIERS or not head["description"] or not parts[2].strip():
        raise ValueError(f"{path.name}: tier one of {', '.join(TIERS)}, description and card set")
    description = head["description"] if size == "small" else f"{path.stem} with a {size} context window."
    return AgentType(path.stem, description, tools, head["tier"], parts[2].strip(), size)


def types(size: str = "small") -> list[AgentType]:
    return [load(path, size) for path in sorted(SOURCE.glob("*.md"))]


def named(kind: str, size: str = "small") -> AgentType:
    return load(SOURCE / f"{kind}.md", size)


def native(words: tuple[str, ...], table: dict[str, list[str]]) -> list[str]:
    seen = []
    for word in words:
        seen += [tool for tool in table[word] if tool not in seen]
    return seen


def quoted(text: str) -> str:
    return json.dumps(text, ensure_ascii=False)


def claude(agent: AgentType) -> str:
    return (f"---\nname: {agent.name}\ndescription: {quoted(agent.description)}\n"
            f"tools: {', '.join(native(agent.tools, CLAUDE_TOOLS))}\nomitClaudeMd: true\n"
            f"autoCompactWindow: {agent.compact}\n---\n\n{agent.card}\n")


def antigravity(agent: AgentType) -> str:
    return (f"---\nname: {agent.name}\ndescription: {quoted(agent.description)}\nsubagent: true\nmainAgent: true\n"
            f"tools: [{', '.join(native(agent.tools, AGY_TOOLS))}]\n---\n\n{agent.card}\n")


def sandbox(agent: AgentType) -> str:
    return "workspace-write" if agent.writes else "read-only"


def agy_mode(agent: AgentType) -> str:
    return "accept-edits" if "edit" in agent.tools else "plan"


def codex(agent: AgentType) -> str:
    return (f"name = {quoted(agent.name)}\ndescription = {quoted(agent.description)}\n"
            f"developer_instructions = {quoted(agent.card)}\nsandbox_mode = {quoted(sandbox(agent))}\n"
            f"model_auto_compact_token_limit = {agent.compact}\n")


def outputs(root: Path = ROOT) -> dict[Path, str]:
    files = {}
    for agent in (worker for size in windows() for worker in types(size)):
        files[root / ".claude/agents" / f"{agent.name}.md"] = claude(agent)
        files[root / ".agents/agents" / f"{agent.name}.md"] = antigravity(agent)
        files[root / ".codex/agents" / f"{agent.name}.toml"] = codex(agent)
    return files


def leftovers(root: Path, files: dict[Path, str]) -> list[Path]:
    return sorted(path for folder, suffix in FORMS.items() for path in (root / folder).glob(f"indemma-*{suffix}")
                  if path not in files)


def skill_bodies(root: Path = ROOT) -> dict[str, Path]:
    bodies = {}
    for body in sorted((root / SKILLS).glob("*/*/SKILL.md")):
        name = body.parent.name
        if name in bodies:
            raise ValueError(f"{SKILLS}: skill {name} is in two groups, {bodies[name].parent.name} and {body.parent.parent.name}")
        bodies[name] = body.parent
    return bodies


def skill_links(root: Path = ROOT) -> dict[Path, str]:
    return {root / folder / name: os.path.relpath(body, root / folder)
            for name, body in skill_bodies(root).items() for folder in SKILL_LINKS
            if folder == CLAUDE_SKILLS or name == "indemma-index"}


def stale_links(root: Path, links: dict[Path, str]) -> list[Path]:
    return sorted(path for folder in SKILL_LINKS if (root / folder).is_dir()
                  for path in (root / folder).iterdir() if path not in links)


def link_problems(root: Path = ROOT) -> list[str]:
    links = skill_links(root)
    found = []
    for path, target in links.items():
        place = path.relative_to(root)
        if path.is_symlink():
            if os.readlink(path) != target:
                found.append(f"{place}: points to {os.readlink(path)}, not {target}")
        elif path.exists():
            found.append(f"{place}: a real folder, not a link (one body only, in {SKILLS}/)")
        else:
            found.append(f"{place}: missing")
    found += [f"{path.relative_to(root)}: no skill in {SKILLS}/" for path in stale_links(root, links)]
    return found


def write_links(root: Path = ROOT) -> list[str]:
    links = skill_links(root)
    changed = []
    for path, target in links.items():
        if path.is_symlink() and os.readlink(path) == target:
            continue
        if path.exists() and not path.is_symlink():
            changed.append(f"kept {path.relative_to(root)}: a real folder, not a link (move it into {SKILLS}/)")
            continue
        if path.is_symlink():
            path.unlink()
        path.parent.mkdir(parents=True, exist_ok=True)
        path.symlink_to(target)
        changed.append(f"linked {path.relative_to(root)} -> {target}")
    for path in stale_links(root, links):
        if path.is_symlink():
            path.unlink()
            changed.append(f"removed {path.relative_to(root)}")
        else:
            changed.append(f"kept {path.relative_to(root)}: a real folder with no skill in {SKILLS}/")
    return changed


def problems(root: Path = ROOT) -> list[str]:
    files = outputs(root)
    found = [f"{path.relative_to(root)}: missing" for path in files if not path.is_file()]
    found += [f"{path.relative_to(root)}: differs from docs/agents/types (stale or edited by hand)"
              for path, text in files.items() if path.is_file() and path.read_text(encoding="utf-8") != text]
    found += [f"{path.relative_to(root)}: no source in docs/agents/types" for path in leftovers(root, files)]
    return found + link_problems(root)


def write(root: Path = ROOT) -> list[str]:
    files = outputs(root)
    changed = []
    for path, text in files.items():
        if not path.is_file() or path.read_text(encoding="utf-8") != text:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
            changed.append(f"wrote {path.relative_to(root)}")
    for path in leftovers(root, files):
        path.unlink()
        changed.append(f"removed {path.relative_to(root)}")
    return changed + write_links(root)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        found = problems()
        for line in found:
            print(f"agent_types: {line}; run tools/agent_types.py", file=sys.stderr)
        return 1 if found else 0
    for line in write() or ["every harness file is current"]:
        print(f"agent_types: {line}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
