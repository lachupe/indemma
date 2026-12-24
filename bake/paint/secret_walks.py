from __future__ import annotations

from bake.shared import exit_rule, room_ids

FACE_KIND = "side_row"
DOOR_KIND = "exit_door"


def pair_of(a, b):
    return tuple(sorted((str(a), str(b)), key=int))


def secret_answers(faces, doors):
    said = {}
    for (room, direction), secret in doors.items():
        said[(room, direction)] = bool(secret)
    for (room, direction), secret in faces.items():
        said[(room, direction)] = bool(secret)
    return said


def answers_of(reader):
    ids = room_ids.ids_of(reader)
    faces = {(str(face.get("room", "")), str(face.get("dir", ""))): face.get("secret")
             for row in reader.all(FACE_KIND).values() for face in row["faces"].values()}
    doors = {}
    for key, door in reader.all(DOOR_KIND).items():
        room, _, direction = key.rpartition(":")
        doors[(ids[room], direction)] = door.get("secret")
    return secret_answers(faces, doors)


def secret_pairs(answers, rooms):
    exits = {}
    for room, record in rooms.items():
        for direction, targets, flags in record.get("exits", ()):
            if not exit_rule.is_exit(flags):
                continue
            for target in targets:
                if target in rooms and target != room:
                    exits.setdefault(pair_of(room, target), set()).add((room, direction, bool(answers.get((room, direction), False))))
    return {pair: sorted(held, key=lambda e: (int(e[0]), e[1])) for pair, held in exits.items() if any(secret for _r, _d, secret in held)}
