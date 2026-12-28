from __future__ import annotations

import os
import re

FOLDER = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "play_tests")
FIELDS = ("asks", "world", "touches")
FAILURE = ("stops", "goes on")
NAME = re.compile(r"^[a-z0-9-]{1,60}$")


class PlanError(ValueError):
    pass


def names():
    return sorted(f[:-4] for f in os.listdir(FOLDER) if f.endswith(".txt"))


def read(name):
    if not NAME.match(name) or name not in names():
        raise PlanError("no test plan named %s; there are: %s" % (name, ", ".join(names())))
    with open(os.path.join(FOLDER, name + ".txt"), encoding="utf-8") as handle:
        return parse(name, handle.read())


def parse(name, text):
    plan = {"name": name, "failure": FAILURE[0], "steps": []}
    for number, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        field, colon, value = line.partition(":")
        if line[0] in " \t":
            if not plan["steps"]:
                raise PlanError("%s line %d: a command before the first step" % (name, number))
            plan["steps"][-1]["commands"].append(line.strip())
        elif not plan["steps"] and colon and field in (*FIELDS, "failure"):
            plan[field] = value.strip()
        else:
            plan["steps"].append({"step": line.strip(), "commands": []})
    missing = [f for f in FIELDS if not plan.get(f)] + [s["step"] for s in plan["steps"] if not s["commands"]]
    if missing or not plan["steps"]:
        raise PlanError("%s lacks: %s" % (name, ", ".join(missing) or "steps"))
    if plan["world"] not in ("stand-in", "mume", "either"):
        raise PlanError("%s: world is stand-in, mume or either" % name)
    if plan["failure"] not in FAILURE:
        raise PlanError("%s: failure is stops or goes on" % name)
    return plan


def fits(plan, world):
    return "" if plan["world"] in (world, "either") else "the plan %s is for %s, this session plays on %s" % (plan["name"], plan["world"], world)


def shot_name(index, step):
    slug = re.sub(r"[^a-z0-9]+", "-", step.lower()).strip("-") or "step"
    return ("%02d-%s" % (index, slug))[:60].rstrip("-")


def run(plan, ask, pictures=False):
    results = []
    ask("mark " + "began %s | %s" % (plan["name"], plan["asks"]))
    for index, one in enumerate(plan["steps"], 1):
        why, answer = "", {}
        for command in one["commands"]:
            answer = ask(command)
            if not answer["ok"]:
                why = "`%s`: %s" % (command, answer["error"])
                break
        if not why and pictures and not any(command.split(None, 1)[0] == "shot" for command in one["commands"]):
            command = "shot " + shot_name(index, one["step"])
            answer = ask(command)
            if not answer["ok"]:
                why = "`%s`: %s" % (command, answer["error"])
        results.append((one["step"], not why, why))
        ask("mark %s %s | %s%s" % ("failed" if why else "ok", plan["name"], one["step"], ": " + why if why else ""))
        if why and (plan["failure"] == "stops" or len(results) == 1):
            break
    ask("mark ended %s | %d of %d steps passed" % (plan["name"], sum(ok for _, ok, _ in results), len(plan["steps"])))
    return results
