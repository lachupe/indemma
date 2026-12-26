from __future__ import annotations

from copy import deepcopy

from bake.edges import land_ask

MAX_QUESTIONS = 10


class LandIfError(ValueError):
    pass


def combinations(questions):
    found = [{}]
    for question in questions:
        found = [dict(held, **{question: answer}) for held in found for answer in land_ask.answers_of(question)]
    return found


def supposed(combination):
    return {question: answer for question, answer in combination.items() if answer != land_ask.no_land(question)}


def made_under(step, key, answers, remake):
    land = step.land
    with land.supposing(answers):
        land.begin()
        try:
            made = remake(key)
        finally:
            asked = land.end()
    if made is None:
        raise LandIfError("%s could not be made again" % key)
    return made[0], made[1], asked


def matching_path(step, key, answers, remake, paths):
    if answers:
        for questions, outcomes in paths.items():
            previous = outcomes.get(tuple(map(answers.get, questions)))
            if previous is not None:
                return deepcopy(previous)
    made = made_under(step, key, answers, remake)
    asked = tuple(made[2])
    paths.setdefault(asked, {})[tuple(map(answers.get, asked))] = made
    return made


def alternatives(step, key, questions, record, row, remake, paths):
    found, bases = [], []
    for combination in combinations(questions):
        answers = supposed(combination)
        again, again_row, asked = matching_path(step, key, answers, remake, paths)
        more = [question for question in asked if question not in questions]
        if more:
            return sorted(list(questions) + more), None, None
        same = again == record and again_row == row
        if not answers:
            if not same:
                raise LandIfError("%s made again under no land differs from the table's" % key)
        elif same:
            bases.append(answers)
        else:
            found.append({"answers": answers, "record": again, "row": again_row})
    return None, found, bases


def entry(step, key, questions, record, row, remake):
    paths = {}
    while True:
        grown, found, bases = alternatives(step, key, questions, record, row, remake, paths)
        if grown is None:
            return {"questions": list(questions), "if": found, "base": bases} if found else None
        if len(grown) > MAX_QUESTIONS:
            raise LandIfError("%s asks %d land questions" % (key, len(grown)))
        questions = grown


def section(step, asked, records, rows, remake):
    out = {}
    for key in records:
        questions = asked.get(key)
        if not questions:
            continue
        made = entry(step, key, questions, records[key], rows.get(key, {}), remake)
        if made is not None:
            out[key] = made
    return out
