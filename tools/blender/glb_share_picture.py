import json
import struct

JSON_CHUNK, BIN_CHUNK = 0x4E4F534A, 0x004E4942


def pad(data, fill):
    return data + fill * (-len(data) % 4)


def read(data):
    magic, version, _ = struct.unpack("<4sII", data[:12])
    if magic != b"glTF" or version != 2:
        raise ValueError("not a binary glTF 2")
    length, kind = struct.unpack("<II", data[12:20])
    document = json.loads(data[20:20 + length])
    at = 20 + length
    size, kind = struct.unpack("<II", data[at:at + 8])
    if kind != BIN_CHUNK:
        raise ValueError("no binary chunk")
    return document, data[at + 8:at + 8 + size]


def write(document, binary):
    text = pad(json.dumps(document, separators=(",", ":")).encode(), b" ")
    binary = pad(binary, b"\0")
    body = struct.pack("<II", len(text), JSON_CHUNK) + text + struct.pack("<II", len(binary), BIN_CHUNK) + binary
    return struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body


def linked(data, name):
    document, binary = read(data)
    image = document["images"][0]
    view = document["bufferViews"][image["bufferView"]]
    last = max(document["bufferViews"], key=lambda row: row["byteOffset"])
    if view is not last:
        raise ValueError("the picture is not the last of the binary chunk")
    binary = binary[:view["byteOffset"]]
    document["bufferViews"].remove(view)
    document["images"][0] = {"uri": name, "name": image.get("name", "")}
    document["buffers"][0]["byteLength"] = len(binary)
    return write(document, binary)


def share(path, name):
    with open(path, "rb") as handle:
        data = handle.read()
    with open(path, "wb") as handle:
        handle.write(linked(data, name))
