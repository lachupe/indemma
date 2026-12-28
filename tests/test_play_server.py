from __future__ import annotations

import asyncio
import base64
import io
import json
import os
import re
import shutil
import sys
import tempfile
import time
import unittest
import zlib
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.shared import map_seed  # noqa: E402
from bake.shared.map_seed import Exit, Room, Seed  # noqa: E402
from tools import play_story  # noqa: E402
from tools.play_server import attendance, exact, front, plans, reactions, relay, replay, server, stand_in, way_in, wire  # noqa: E402


def room(number, name, exits, flags=()):
    items = [("id", str(number)), ("name", name), ("area", "Test"), ("terrain", "CITY"), ("coord", "%d 0 0" % number)]
    items += [("mobflag", f) for f in flags] + [("exit", e) for e in exits] + [("description", "A <plain> room.\n")]
    return Room("mume:%d" % (number * 10), items)


def small_world():
    door = [("exitflag", "DOOR"), ("doorname", "oakdoor")]
    seed = Seed.__new__(Seed)
    seed.rooms = [
        room(stand_in.START_ROOM, "The Inn", [Exit("east", [("to", "2")]), Exit("north", [("to", "3")] + door)], ["RENT"]),
        room(2, "The Street", [Exit("west", [("to", str(stand_in.START_ROOM))])]),
        room(3, "The Yard", [Exit("south", [("to", str(stand_in.START_ROOM))])]),
        room(4, "The Armoury", [], ["ARMOUR_SHOP"]),
        room(5, "Warriors' Guild", [], ["WARRIOR_GUILD"]),
        room(6, "Mages' Guild", [], ["MAGE_GUILD"]),
    ]
    with mock.patch.object(map_seed, "read", return_value=seed):
        return stand_in.StandIn("unused")


class Client:
    def __init__(self, port):
        self.port, self.text, self.packages, self.split = port, "", [], wire.Splitter()
        self.last = {}

    async def open(self):
        self.reader, self.writer = await asyncio.open_connection("127.0.0.1", self.port)
        self.writer.write(wire.option(wire.DO, wire.GMCP) + wire.gmcp("Core.Hello", {"client": "test"}))
        return self

    def send(self, line):
        self.text = ""
        self.writer.write(wire.text(line + "\r\n"))

    async def until(self, words, seconds=5):
        async def read():
            while words not in self.text:
                data = await self.reader.read(65536)
                if not data:
                    raise AssertionError("closed before %r; got %r" % (words, self.text))
                for kind, value in self.split.feed(data):
                    if kind == "text":
                        self.text += value.decode()
                    elif kind == "block" and value[0] == wire.GMCP:
                        name, payload = wire.package_of(value[1])
                        self.packages.append(name)
                        self.last[name] = json.loads(payload or "null")
        try:
            await asyncio.wait_for(read(), seconds)
        except TimeoutError:
            raise AssertionError("never got %r; got %r" % (words, self.text)) from None
        return self.text

    async def log_in(self):
        await self.until(stand_in.NAME_PROMPT)
        self.send(stand_in.ACCOUNT)
        await self.until(stand_in.PASSWORD_PROMPT)
        self.send(stand_in.PASSWORD)
        await self.until("Account> ")
        return self


class Splitting(unittest.TestCase):
    def test_every_cut_of_the_real_greeting_reads_the_same(self):
        stream = stand_in.GREETING + wire.gmcp("Char.Vitals", {"hp": 1}) + bytes([255, 255]) + bytes([wire.IAC, wire.GA])

        def joined(parts):
            split, out = wire.Splitter(), []
            for part in parts:
                for kind, value in split.feed(part):
                    if kind == "text" and out and out[-1][0] == "text":
                        out[-1] = ("text", out[-1][1] + value)
                    else:
                        out.append((kind, value))
            self.assertEqual(split.pending, b"")
            return out

        whole = joined([stream])
        for size in (1, 2, 3, 7):
            self.assertEqual(joined([stream[at:at + size] for at in range(0, len(stream), size)]), whole)
        self.assertEqual(b"".join(wire.encode(kind, value) for kind, value in whole), stream)


class Uploading(unittest.TestCase):
    def test_a_test_client_sends_nothing_to_the_project(self):
        self.assertEqual(server.client_environment({}, "t")["INDEMMA_FINDS_URL"], server.NO_UPLOADS)

    def test_a_worker_of_ones_own_is_kept(self):
        given = {"INDEMMA_FINDS_URL": "http://127.0.0.1:8787"}
        self.assertEqual(server.client_environment(given, "t")["INDEMMA_FINDS_URL"], given["INDEMMA_FINDS_URL"])


class ExactBytes(unittest.TestCase):
    def setUp(self):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        self.ours, self.games = (exact.Exact(os.path.join(folder, name)) for name in ("ours", "games"))
        self.addCleanup(self.ours.close)
        self.addCleanup(self.games.close)
        for one in (self.ours, self.games):
            one.add("mume", b"an older connection")
            one.connected()
            one.add("sent", b"north\r\n")

    def wrong(self):
        return exact.compare(self.ours.path, self.games.path)[1]

    def test_the_same_bytes_cut_differently_are_the_same(self):
        self.ours.add("mume", b"\xe9\xff\xff\x00 a line\r\n")
        self.games.add("mume", b"\xe9\xff")
        self.assertIn("bytes here", self.wrong())
        self.games.add("mume", b"\xff\x00 a line\r\n")
        self.assertEqual(self.wrong(), "")

    def test_one_other_byte_is_told(self):
        self.ours.add("mume", b"caf\xe9")
        self.games.add("mume", b"caf\xea")
        self.assertIn("mume differs at byte 3", self.wrong())

    def test_a_missing_piece_is_told(self):
        self.ours.add("mume", b"one two three")
        self.games.passed["mume"] = 4
        self.games.add("mume", b"two three")
        self.assertIn("13 bytes here, 0 in the game", self.wrong())

    def test_a_masked_piece_keeps_its_place_and_hides_no_neighbour(self):
        self.ours.add("mume", b"account standin.")
        self.games.add("mume", b"account standin.", b"account <account>.")
        self.ours.add("mume", b"xy")
        self.games.add("mume", b"xz")
        self.assertIn("mume differs at byte 17", self.wrong())

    def test_a_masked_piece_that_is_another_one_is_told(self):
        self.ours.add("mume", b"account standin here")
        self.games.add("mume", b"account standin gone", b"account <account> gone")
        self.assertIn("mume differs at byte 0", self.wrong())

    def test_what_is_masked_on_both_sides_is_no_proof(self):
        for one in (self.ours, self.games):
            one.add("mume", b"x" * 300, b"<pass phrase>")
        self.assertIn("masked on both sides", self.wrong())


class KeptBytes(unittest.TestCase):
    def setUp(self):
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        self.path = os.path.join(folder, "bytes")
        self.relay = relay.Relay()
        self.relay.record = wire.Record(exact=exact.Exact(self.path))
        self.addCleanup(self.relay.record.close)
        self.relay.guard.private = {"Quillon": relay.ACCOUNT, "correct horse": relay.PASS_PHRASE}

    def kept(self, *reads):
        held = b""
        for data in reads:
            held = self.relay.keep_bytes(held + data)
        self.relay.keep_bytes(held + b"\r\n")
        return b"".join(data for _, _, data, _ in exact.read(self.path, "mume"))

    def test_a_name_after_a_colour_is_masked(self):
        self.assertEqual(self.kept(b"\x1b[32mquillon\x1b[0m, Quillons"), b"\x1b[32m<account>\x1b[0m, Quillons\r\n")
        self.assertEqual(self.relay.guard.recorded({"text": "\x1b[1;32mQuillon"})["text"], "\x1b[1;32m<account>")

    def test_a_secret_cut_over_reads_is_masked_and_every_byte_keeps_its_place(self):
        self.assertEqual(self.kept(b"account Qui", b"l", b"lon, correct ho", b"rse."), b"account <account>, <pass phrase>.\r\n")
        self.assertEqual(self.relay.record.exact.passed["mume"], len(b"account Quillon, correct horse.\r\n"))

    def test_a_name_that_ends_a_read_is_not_cut(self):
        self.relay.guard.private = {"Anna": relay.ACCOUNT, "natter-box": relay.PASS_PHRASE}
        self.assertEqual(self.kept(b"account Anna", b"."), b"account <account>.\r\n")
        self.assertEqual(self.kept(b"account Anna", b"tter", b"."), b"account <account>.\r\n" + b"account Annatter.\r\n")

    def test_a_phrase_that_holds_the_name_is_masked_whole(self):
        self.relay.guard.private = {"Quillon": relay.ACCOUNT, "quillon-rest": relay.PASS_PHRASE}
        self.assertEqual(self.kept(b"quillon-rest."), b"<pass phrase>.\r\n")

    def test_a_colour_cut_over_reads_hides_no_name(self):
        self.assertEqual(self.kept(b"\x1b[3", b"2mQuillon", b" x"), b"\x1b[32m<account> x\r\n")

    def test_in_the_game_the_pass_phrase_stays_masked(self):
        self.relay.guard.phase = "playing"
        self.assertEqual(self.kept(b"correct ", b"horse Quillon"), b"<pass phrase> Quillon\r\n")


class Attending(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder)
        patch = mock.patch.dict(os.environ, {"INDEMMA_PLAY_RUN": self.folder})
        patch.start()
        self.addCleanup(patch.stop)

    def test_a_script_cannot_attend(self):
        with mock.patch("sys.stdin", io.StringIO("Tester\n")):
            self.assertIn("own terminal", attendance.ask("Tester", 30, []))
        self.assertIsNone(attendance.read())

    def test_attendance_ends_by_itself(self):
        attendance.write("Tester", 1, now=1000)
        self.assertEqual(attendance.read(now=1059)["character"], "Tester")
        self.assertIsNone(attendance.read(now=1061))

    def test_attendance_opens_the_named_session_alone(self):
        attendance.write("Tester", 1)
        self.assertIsNotNone(attendance.read())
        self.assertIsNone(relay.Relay(session="look").guard.attended())
        self.assertTrue(relay.Relay(session="look").guard.refusal("tester"))

    def test_no_agent_tool_attends(self):
        self.assertFalse([t["name"] for t in front.TOOLS if "attend" in t["name"]])
        self.assertNotIn("attend", {c.split()[0] for c in front.HELP.replace("|", "\n").split("\n") if c.split()})


class Guarding(unittest.TestCase):
    def guard(self, present, phase):
        guard = relay.Guard(attended=lambda: present, clock=lambda: 0.0)
        guard.phase = phase
        return guard

    def test_nobody_there_means_nothing_is_typed(self):
        for phase in ("greeting", "name", "password", "checking", "menu"):
            self.assertTrue(self.guard(None, phase).refusal("play tester"), phase)
        self.assertTrue(self.guard(None, "name").package_refusal("Char.Login"))
        self.assertFalse(self.guard(None, "name").package_refusal("Core.Supports.Set"))

    def test_lapsed_attendance_leaves_only_the_way_out(self):
        guard = self.left_at(0.0)
        self.assertFalse(guard.refusal("rent"))
        self.assertFalse(guard.refusal("north"))
        self.assertTrue(guard.refusal("get all"))

    def left_at(self, seconds_ago):
        present = {"now": {"character": "Tester", "allow": [], "until": time.time() - seconds_ago}}
        guard = relay.Guard(attended=lambda: present["now"], clock=lambda: 0.0)
        guard.phase = "playing"
        guard.look()
        present["now"] = None
        return guard

    def test_the_way_out_closes_ten_minutes_after_the_player_left(self):
        self.assertFalse(self.left_at(relay.LEAVE_S - 5).refusal("north"))
        late = self.left_at(relay.LEAVE_S + 5)
        self.assertTrue(late.refusal("north"))
        self.assertFalse(late.refusal("rent"))

    def test_the_end_of_attendance_is_told_once(self):
        guard = self.left_at(0.0)
        self.assertTrue(guard.just_left())
        self.assertFalse(guard.just_left())

    def test_one_line_is_one_command(self):
        present = {"character": "Tester", "allow": ["cast"]}
        for between in ("\n", "\r", "\r\n", "\0", "\b", "\x1b", "\x85", "\u2028", ";"):
            line = "%s" + between + "kill bob"
            self.assertTrue(self.guard(present, "playing").refusal(line % "look"), repr(between))
            self.assertTrue(self.guard(present, "menu").refusal(line % "list"), repr(between))
            self.assertTrue(self.left_at(0.0).refusal(line % "yes"), repr(between))
        for phase in ("name", "password"):
            self.assertTrue(self.guard(present, phase).refusal("tester\nkill bob"), phase)
        self.assertFalse(self.guard(present, "password").refusal("a;b"))

    def test_the_account_prompt_ends_play_only_on_a_line_of_its_own(self):
        guard = self.guard({"character": "Tester", "allow": []}, "playing")
        guard.heard("text", b"Bob says: Account>")
        self.assertEqual(guard.phase, "playing")
        guard.heard("text", b"\r\nGoodbye.\r\nAccount> ")
        self.assertEqual(guard.phase, "menu")
        guard.heard("block", (wire.GMCP, b'Char.Vitals {"hp":1}'))
        self.assertEqual(guard.phase, "playing")

    def test_words_heard_in_the_game_do_not_open_the_login(self):
        guard = self.guard({"character": "Tester", "allow": []}, "playing")
        for heard in (b"By what name do you wish to be known?", b"Account password:"):
            guard.heard("text", heard)
            self.assertTrue(guard.refusal("kill orc"), heard)
            self.assertEqual(guard.shown("look"), "look")

    def test_only_the_named_character_enters(self):
        present = {"character": "Tester", "allow": []}
        self.assertFalse(self.guard(present, "menu").refusal("play tester"))
        self.assertTrue(self.guard(present, "menu").refusal("play other"))
        self.assertTrue(self.guard(present, "menu").refusal("delete tester"))

    def test_the_live_list_holds_against_abbreviations(self):
        guard = self.guard({"character": "Tester", "allow": ["cast"]}, "playing")
        for line in ("kill orc", "ki orc", "k orc", "say hello", "tell x hi", "drop all", "drop all.torch", "practice bash", "give ring x"):
            self.assertTrue(guard.refusal(line), line)
        for line in ("look", "east", "drop torch", "cast 'light'", "practice", "rent"):
            self.assertFalse(guard.refusal(line), line)

    def test_the_line_the_client_sends_at_every_login_passes_alone(self):
        guard = self.guard({"character": "Tester", "allow": []}, "playing")
        self.assertFalse(guard.refusal("change viewer external"))
        for line in ("change", "change password x", "change viewer external; kill orc", "change viewer off"):
            self.assertTrue(guard.refusal(line), line)
        self.assertTrue(self.guard(None, "playing").refusal("change viewer external"))

    def test_a_flood_stops(self):
        guard = self.guard({"character": "Tester", "allow": []}, "playing")
        answers = [guard.refusal("look") for _ in range(relay.LINES_PER_WINDOW + 1)]
        self.assertFalse(any(answers[:-1]))
        self.assertFalse(guard.why_not("look"))
        self.assertIn("flood", answers[-1])


class MovReplay(unittest.TestCase):
    def test_parses_mov_lines_prompts_sleeps_and_ansi(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "sample.mov")
            with open(path, "w", encoding="utf-8", newline="") as handle:
                handle.write(
                    "line \x1b[1;32mThe Inn\x1b[0m\n"
                    "line \n"
                    "sleep 250\r\n"
                    "prompt By what name do you wish to be known? \n"
                    "sleep 61616\n"
                    "prompt *#> \n"
                )
            self.assertTrue(replay.is_mov(path))
            events = replay.parse_mov(path)
            self.assertEqual(
                events,
                [
                    ("line", "\x1b[1;32mThe Inn\x1b[0m"),
                    ("line", ""),
                    ("sleep", 250),
                    ("prompt", "By what name do you wish to be known? "),
                    ("sleep", 61616),
                    ("prompt", "*#> "),
                ],
            )
            self.assertEqual(replay.encode_event(*events[0]), b"\x1b[1;32mThe Inn\x1b[0m\r\n")
            self.assertEqual(replay.encode_event(*events[1]), b"\r\n")
            self.assertEqual(
                replay.encode_event(*events[3]),
                b"By what name do you wish to be known? " + bytes([wire.IAC, wire.GA]),
            )

    def test_detects_mov_by_verb_without_extension_and_jsonl_by_braces(self):
        with tempfile.TemporaryDirectory() as folder:
            mov_path = os.path.join(folder, "session.log")
            with open(mov_path, "w", encoding="utf-8") as handle:
                handle.write("\nline Hello\n")
            json_path = os.path.join(folder, "wire.jsonl")
            with open(json_path, "w", encoding="utf-8") as handle:
                handle.write('{"from":"mume","text":"Hi\\r\\n"}\n')
            self.assertTrue(replay.is_mov(mov_path))
            self.assertFalse(replay.is_mov(json_path))

    def test_parses_replay_args_and_delays(self):
        self.assertEqual(replay.parse_args("a.mov"), ("a.mov", 1.0, 0.5))
        self.assertEqual(replay.parse_args("a.mov speed=4 cap=0.2"), ("a.mov", 4.0, 0.2))
        self.assertEqual(replay.parse_args("a.mov speed=instant"), ("a.mov", 0.0, 0.5))
        self.assertEqual(replay.parse_args("a.mov speed=0 cap=0"), ("a.mov", 0.0, 0.0))
        self.assertAlmostEqual(replay.delay_seconds(1000, 2.0, 0.5), 0.5)
        self.assertAlmostEqual(replay.delay_seconds(1000, 10.0, 0.5), 0.1)
        self.assertAlmostEqual(replay.delay_seconds(61616, 1.0, 0.25), 0.25)
        self.assertEqual(replay.delay_seconds(61616, 0.0, 0.5), 0.0)
        self.assertEqual(replay.delay_seconds(61616, 1.0, 0.0), 0.0)
        for bad in ("", "a.mov speed=-1", "a.mov cap=-0.1", "a.mov speed=fast", "a.mov extra"):
            with self.assertRaises(ValueError):
                replay.parse_args(bad)


class Playing(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder)
        patch = mock.patch.dict(os.environ, {"INDEMMA_PLAY_RUN": self.folder})
        patch.start()
        self.addCleanup(patch.stop)

    async def run_server(self, name, world, upstream):
        folder = os.path.join(self.folder, name)
        os.makedirs(folder)
        one = server.PlayServer(name, world, folder, upstream=upstream, client=False)
        await one.open()
        self.addAsyncCleanup(one.stop)
        return one

    async def test_disappearing_process_group_finishes_one_stop(self):
        for count in (1, 2):
            one = await self.run_server(f"gone{count}", "stand-in", small_world())
            one.process = mock.Mock(pid=1234, returncode=None)
            one.process.wait = mock.AsyncMock(side_effect=[TimeoutError()] * count + [0])
            with mock.patch.object(os, "killpg", side_effect=ProcessLookupError) as send:
                await asyncio.gather(one.stop(), one.stop())
            self.assertEqual(send.call_count, count)
            self.assertTrue(one.stopped.is_set())
            self.assertFalse(os.path.exists(server.socket_path(one.name)))

    async def test_failed_cleanup_still_wakes_serve(self):
        one = await self.run_server("cleanup", "stand-in", small_world())
        with mock.patch.object(one.upstream, "close", side_effect=OSError("close failed")), self.assertRaisesRegex(OSError, "close failed"):
            await one.stop()
        self.assertTrue(one.stopped.is_set())
        self.assertFalse(os.path.exists(server.socket_path(one.name)))

    async def test_the_stand_in_plays_a_whole_session(self):
        one = await self.run_server("a", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        self.assertIn("A &lt;plain&gt; room.", await client.until("</prompt>"))
        self.assertTrue({"Char.Name", "Char.Vitals", "Room.Info", "Room.Chars.Set"} <= set(client.packages))
        self.assertEqual(client.last["Room.Info"]["id"], stand_in.START_ROOM * 10)
        self.assertEqual(client.last["Room.Info"]["exits"]["e"]["id"], 20)
        for line, words in (("info MMXP %l %x %X %t %T", "MMXP 2 4,477 1,523 11 109"), ("n", "oakdoor seems to be closed"), ("open oakdoor", "Ok."), ("n", "The Yard"), ("rent", "cannot rent here"),
                            ("s", "The Inn"), ("e", "The Street"), ("e", "cannot go that way"), ("w", "The Inn"), ("rent", "Account> ")):
            client.send(line)
            await client.until(words)

    async def test_expect_hears_only_what_came_after_the_last_command(self):
        one = await self.run_server("b", "stand-in", small_world())
        await (await Client(one.game_port).open()).until(stand_in.NAME_PROMPT)
        self.assertTrue((await one.answer({"command": "expect 1s By what name"}))["ok"])
        self.assertTrue((await one.answer({"command": "world text A troll roars."}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 1s troll"}))["ok"])
        self.assertTrue((await one.answer({"command": "world text Silence."}))["ok"])
        self.assertFalse((await one.answer({"command": "expect 1s troll"}))["ok"])

    async def test_a_package_is_traced_back_to_the_line_mume_sent(self):
        one = await self.run_server("c", "stand-in", small_world())
        client = await Client(one.game_port).open()
        await client.until(stand_in.NAME_PROMPT)
        sent = one.record.add("mume", {"gmcp": "Char.Vitals", "payload": '{"hp":17}'})["n"]
        one.flowed({"package": "Char.Vitals", "payload": '{"hp":17}', "kept": True, "changed": {"vitals.hp": [52, 17]}})
        one.flowed({"package": "Char.Vitals", "payload": '{"hp":17}', "kept": True, "by_hand": True})
        one.flowed({"package": "MMapper.Terminal.Output", "payload": "{}", "kept": True})
        one.flowed({"changed": {"clock.hour": [11, 12]}})
        traced, by_hand, derived, itself = one.record.entries[-4:]
        self.assertEqual(traced["wire"], sent)
        self.assertNotIn("wire", by_hand)
        self.assertEqual(derived["after"], sent)
        self.assertEqual(itself["from"], "engine")
        self.assertTrue((await one.answer({"command": "expect 1s from=core Char.Vitals.*17"}))["ok"])
        self.assertIn("vitals.hp: 52 -> 17", front.line_of(traced, colour=False))

    async def test_the_stand_in_compresses_and_its_exact_bytes_are_kept(self):
        one = await self.run_server("z", "stand-in", small_world())
        reader, writer = await asyncio.open_connection("127.0.0.1", one.game_port)
        self.addCleanup(writer.close)
        writer.write(wire.option(wire.DO, wire.MCCP2))
        plain = await asyncio.wait_for(reader.readuntil(wire.block(wire.MCCP2, b"")), 5)
        self.assertTrue((await one.answer({"command": "world raw e9ffff0d0a"}))["ok"])
        unpack = zlib.decompressobj()
        plain += unpack.decompress(await asyncio.wait_for(reader.read(4096), 5))
        self.assertTrue(plain.endswith(b"\xe9\xff\xff\r\n"))
        self.assertEqual(b"".join(data for _, _, data, _ in exact.read(one.record.exact.path, "mume")), plain)

    async def test_a_line_is_sent_in_two_reads(self):
        one = await self.run_server("y", "stand-in", small_world())
        reader, writer = await asyncio.open_connection("127.0.0.1", one.game_port)
        self.addCleanup(writer.close)
        await asyncio.wait_for(reader.readuntil(stand_in.NAME_PROMPT.encode()), 5)
        await reader.read(64)
        self.assertTrue((await one.answer({"command": "world split 7 <<< BASHED >>>"}))["ok"])
        self.assertEqual(await asyncio.wait_for(reader.read(4096), 5), b"<<< BAS")
        self.assertTrue((await asyncio.wait_for(reader.read(4096), 5)).startswith(b"HED >>>\r\n"))
        self.assertFalse((await one.answer({"command": "world split 90 short"}))["ok"])

    async def test_a_reaction_answers_without_moving_what_expect_hears(self):
        one = await self.run_server("d", "stand-in", small_world())
        await (await Client(one.game_port).open()).until(stand_in.NAME_PROMPT)
        self.assertTrue((await one.answer({"command": "react wolf /grey wolf/ do world text The wolf is seen."}))["ok"])
        self.assertTrue((await one.answer({"command": "world text A grey wolf arrives."}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 2s The wolf is seen"}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 1s grey wolf arrives"}))["ok"])

    async def live(self, present):
        world = small_world()
        mume = await self.run_server("mume", "stand-in", world)
        attended = {"now": present}
        guard = relay.Guard(attended=lambda: attended["now"])
        one = await self.run_server("live", "mume", relay.Relay("127.0.0.1", mume.game_port, tls=False, guard=guard))
        return world, one, attended, await Client(one.game_port).open()

    async def test_unattended_the_relay_only_looks(self):
        world, one, _, client = await self.live(None)
        await client.until(stand_in.NAME_PROMPT)
        client.send(stand_in.ACCOUNT)
        await client.until("not sent: nobody attends")
        self.assertEqual(world.session.state, "name")
        self.assertFalse((await one.answer({"command": "login"}))["ok"])
        self.assertFalse((await one.answer({"command": "line " + stand_in.ACCOUNT}))["ok"])
        self.assertTrue((await one.answer({"command": "refused " + stand_in.ACCOUNT}))["ok"])

    async def test_a_second_line_inside_a_command_never_reaches_mume(self):
        world, one, attended, client = await self.live({"character": "Tester", "allow": [], "until": time.time() + 60})
        await client.log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertFalse((await one.answer({"command": "refused look"}))["ok"])
        self.assertFalse((await one.answer({"command": "line look\nsay hello"}))["ok"])
        client.writer.write(b"look\rsay hello\r\n")
        await client.until("control character")
        attended["now"] = None
        await asyncio.sleep(1.5 * relay.ATTENDANCE_EVERY_S)
        self.assertTrue(any(e.get("attendance") == "over" for e in one.record.entries))
        self.assertFalse((await one.answer({"command": "line yes\nsay hello"}))["ok"])
        self.assertFalse(any("say hello" in e.get("text", "") for e in one.record.entries if e["from"] in ("client", "server")))
        one.told_to_end()
        await asyncio.sleep(0.1)
        self.assertFalse(one.stopped.is_set())
        self.assertTrue((await one.answer({"command": "line rent"}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 2s Account>"}))["ok"])

    async def test_a_session_with_a_command_under_way_is_not_idle(self):
        one = await self.run_server("i", "stand-in", small_world())
        with mock.patch.object(server, "IDLE_S", 0.2):
            waiting = asyncio.create_task(one.answer({"command": "expect 1s never said"}))
            await asyncio.sleep(0.5)
            self.assertFalse(one.idle())
            await waiting
            self.assertFalse(one.idle())
            await asyncio.sleep(0.3)
            self.assertTrue(one.idle())

    async def test_client_life_counts_from_ready_and_stops_cleanly(self):
        with mock.patch.object(server, "WATCH_S", 0.02), mock.patch.object(server, "CLIENT_LIMIT_S", 0.08):
            one = await self.run_server("life", "stand-in", small_world())
            await asyncio.sleep(0.12)
            self.assertIsNone(one.ready_at)
            self.assertFalse(one.expired())
            self.assertFalse(one.stopped.is_set())
            one.let_in({"problem": "failed to start"})
            self.assertIsNone(one.ready_at)
            self.assertFalse(one.expired())
            one.let_in({})
            self.assertIsNotNone(one.ready_at)
            self.assertFalse(one.expired())
            await asyncio.wait_for(one.stopped.wait(), 1.0)
            self.assertTrue(one.expired())
            stopped = [e.get("stopped", "") for e in one.record.entries if e["from"] == "server" and "stopped" in e]
            self.assertTrue(any("since ready" in s for s in stopped), stopped)

    async def test_joined_session_never_expires_on_client_limit(self):
        one = server.PlayServer("j-life", server.JOINED, self.folder, client=False)
        self.addCleanup(one.record.close)
        self.addCleanup(one.in_game.close)
        one.let_in({})
        one.ready_at = time.monotonic() - (server.CLIENT_LIMIT_S + 10)
        self.assertFalse(one.expired())

    async def test_launch_gives_stand_in_ready_headroom_and_keeps_mume_limit(self):
        captured = []

        class FakeProcess:
            returncode = None

            async def wait(self):
                await asyncio.sleep(3600)
                return 0

        async def fake_exec(*args, **kwargs):
            captured.append((args, kwargs["env"]))
            return FakeProcess()

        with mock.patch("asyncio.create_subprocess_exec", side_effect=fake_exec):
            stand_folder = os.path.join(self.folder, "launch-stand")
            os.makedirs(stand_folder)
            stand = server.PlayServer("ls", "stand-in", stand_folder, pictures=True, upstream=small_world())
            stand.game_port = 12345
            await stand.launch()
            for task in list(stand.tasks):
                task.cancel()
            stand.record.close()
            stand.in_game.close()

            mume_folder = os.path.join(self.folder, "launch-mume")
            os.makedirs(mume_folder)
            live = server.PlayServer("lm", "mume", mume_folder, pictures=True, login_file="login.env", upstream=relay.Relay())
            live.game_port = 12346
            await live.launch()
            for task in list(live.tasks):
                task.cancel()
            live.record.close()
            live.in_game.close()

        stand_args, stand_env = captured[0]
        expected_stand = str(server.READY_S + server.CLIENT_LIMIT_S)
        self.assertEqual(stand_env["GODOT_SLOT_TIMEOUT"], expected_stand)
        self.assertEqual(stand_env["INDEMMA_TIMEOUT"], expected_stand)
        self.assertIn("--timeout=" + expected_stand, stand_args)
        self.assertEqual(stand_env["GODOT_SLOT_UNCAPPED"], "1")

        mume_args, mume_env = captured[1]
        expected_mume = str(60 * attendance.LONGEST_MINUTES)
        self.assertEqual(mume_env["GODOT_SLOT_TIMEOUT"], expected_mume)
        self.assertEqual(mume_env["INDEMMA_TIMEOUT"], expected_mume)
        self.assertIn("--timeout=" + expected_mume, mume_args)
        self.assertEqual(mume_env["GODOT_SLOT_UNCAPPED"], "1")

    async def test_a_wrong_word_gets_an_answer(self):
        one = await self.run_server("w", "stand-in", small_world())
        for command in ("watch limit=many", "world raw zz", "refused look"):
            self.assertFalse((await one.answer({"command": command}))["ok"], command)

    async def test_a_refused_second_client_does_not_restart_the_places(self):
        world, one, attended, client = await self.live({"character": "Tester", "allow": [], "until": time.time() + 60})
        await client.log_in()
        client.send("play tester")
        await client.until("The Inn")
        client.writer.close()
        await asyncio.sleep(0.1)
        reached = one.record.exact.passed["mume"]
        await Client(one.game_port).open()
        await asyncio.sleep(0.1)
        self.assertGreaterEqual(one.record.exact.passed["mume"], reached)
        await one.answer({"command": "line rent"})
        self.assertTrue((await one.answer({"command": "expect 2s Account>"}))["ok"])

    async def test_attended_play_keeps_secrets_out_of_the_record_and_never_ends_linkless(self):
        world, one, attended, client = await self.live({"character": "Tester", "allow": []})
        await client.log_in()
        client.send("list")
        await client.until("Characters in account")
        client.send("play tester")
        await client.until("The Inn")
        client.send("kill orc")
        await client.until("not on the live list")
        for name in ("mume", "live"):
            with open(os.path.join(self.folder, name, "bytes.jsonl"), encoding="utf-8") as handle:
                passed = b"".join(base64.b64decode(json.loads(line)["bytes"]) for line in handle)
                self.assertIn(b"<pass phrase>", passed)
                self.assertNotIn(stand_in.PASSWORD.encode(), passed, name)
                self.assertTrue(name != "live" or stand_in.ACCOUNT.encode() + b"\r\n" not in passed)
            with open(os.path.join(self.folder, name, "wire.jsonl"), encoding="utf-8") as handle:
                kept = handle.read()
                self.assertNotIn(stand_in.PASSWORD, kept, name)
                if name == "live":
                    self.assertNotIn('account \\"%s' % stand_in.ACCOUNT, kept)
                    self.assertIn('account \\"<account>', kept)
        attended["now"] = None
        client.writer.close()
        await asyncio.sleep(0.2)
        self.assertIsNotNone(world.session)
        self.assertIn("still in the game", (await one.answer({"command": "stop"}))["error"])
        self.assertTrue((await one.answer({"command": "line rent"}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 2s Account>"}))["ok"])
        self.assertTrue((await one.answer({"command": "stop"}))["ok"])

    async def test_the_login_is_understood_in_mumes_markup(self):
        world, one, _, client = await self.live({"character": "Tester", "allow": []})
        await client.until(stand_in.NAME_PROMPT)
        client.writer.write(wire.gmcp("MUME.Client.XML", {"enable": True, "silent": True}))
        await client.until("<prompt>" + stand_in.NAME_PROMPT + "</prompt>")
        for line, words in (("nobody", "No character or account"), (stand_in.ACCOUNT, stand_in.PASSWORD_PROMPT), (stand_in.PASSWORD, "Account&gt; "),
                            ("play tester", "The Inn")):
            client.send(line)
            await client.until(words)
        self.assertTrue((await one.answer({"command": "expect 1s from=client play tester"}))["ok"])
        with open(os.path.join(self.folder, "live", "wire.jsonl"), encoding="utf-8") as handle:
            self.assertNotIn(stand_in.PASSWORD, handle.read())

    async def test_a_second_answer_to_one_password_prompt_is_refused_and_hidden(self):
        guard = relay.Guard(attended=lambda: {"character": "Tester", "allow": []})
        guard.heard("text", b"Account password: ")
        self.assertFalse(guard.refusal("secret"))
        guard.sent("secret")
        self.assertTrue(guard.refusal("secret"))
        self.assertEqual(guard.shown("secret"), "<pass phrase>")

    async def test_mov_replay_respects_speed_cap_and_stays_responsive(self):
        one = await self.run_server("mov-timed", "stand-in", small_world())
        client = await Client(one.game_port).open()
        await client.until(stand_in.NAME_PROMPT)
        path = os.path.join(self.folder, "timed.mov")
        with open(path, "w", encoding="utf-8", newline="") as handle:
            handle.write(
                "line \x1b[32mFirst line\x1b[0m\n"
                "line \n"
                "sleep 61616\n"
                "prompt Prompt here> \n"
            )
        t0 = time.monotonic()
        answer = await one.answer({"command": "world replay %s speed=1 cap=0.12" % path})
        self.assertTrue(answer["ok"])
        self.assertLess(time.monotonic() - t0, 0.08)
        status = await one.answer({"command": "status"})
        self.assertTrue(status["ok"])
        self.assertTrue(status["other_end"]["replaying"])
        await client.until("Prompt here> ")
        elapsed = time.monotonic() - t0
        self.assertGreaterEqual(elapsed, 0.1)
        self.assertLess(elapsed, 0.8)
        self.assertIn("\x1b[32mFirst line\x1b[0m\r\n\r\n", client.text)
        mume_entries = [e for e in one.record.entries if e["from"] == "mume"]
        self.assertTrue(any(e.get("telnet") == "GA" for e in mume_entries[-3:]))

    async def test_mov_replay_instant_and_stop_cancels_in_flight(self):
        one = await self.run_server("mov-stop", "stand-in", small_world())
        client = await Client(one.game_port).open()
        await client.until(stand_in.NAME_PROMPT)
        instant_path = os.path.join(self.folder, "fast.mov")
        with open(instant_path, "w", encoding="utf-8") as handle:
            handle.write("line Instant one\nsleep 5000\nline Instant two\n")
        t0 = time.monotonic()
        self.assertTrue((await one.answer({"command": "world replay %s speed=instant" % instant_path}))["ok"])
        await client.until("Instant two")
        self.assertLess(time.monotonic() - t0, 0.3)

        slow_path = os.path.join(self.folder, "slow.mov")
        with open(slow_path, "w", encoding="utf-8") as handle:
            handle.write("line Before pause\nsleep 5000\nline Never sent\n")
        self.assertTrue((await one.answer({"command": "world replay %s speed=1 cap=2" % slow_path}))["ok"])
        await client.until("Before pause")
        self.assertTrue((await one.answer({"command": "world replay-stop"}))["ok"])
        await asyncio.sleep(0.05)
        status = await one.answer({"command": "status"})
        self.assertFalse(status["other_end"]["replaying"])
        self.assertNotIn("Never sent", client.text)

    async def test_wire_jsonl_replay_still_works_unchanged(self):
        one = await self.run_server("jsonl-replay", "stand-in", small_world())
        client = await Client(one.game_port).open()
        await client.until(stand_in.NAME_PROMPT)
        path = os.path.join(self.folder, "wire.jsonl")
        rows = [
            {"from": "client", "text": "look\r\n"},
            {"from": "mume", "text": "Replayed line.\r\n"},
            {"from": "mume", "gmcp": "Char.Vitals", "payload": '{"hp":42}'},
            {"from": "mume", "telnet": "GA"},
        ]
        with open(path, "w", encoding="utf-8") as handle:
            for row in rows:
                handle.write(json.dumps(row) + "\n")
        self.assertTrue((await one.answer({"command": "world replay %s" % path}))["ok"])
        await client.until("Replayed line.")
        self.assertEqual(client.last.get("Char.Vitals"), {"hp": 42})
        self.assertNotIn("look", client.text)

    async def test_stand_in_inn_offer_in_rent_vs_non_rent_room(self):
        one = await self.run_server("inn-offer", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        client.send("offer")
        await client.until("per day.'")
        self.assertIn("An old innkeeper tells you 'It will cost you ", client.text)
        self.assertIn("You have enough money for ", client.text)
        client.send("east")
        await client.until("The Street")
        client.send("offer")
        await client.until("There is no innkeeper here.")

    async def test_stand_in_shop_commands_in_shop_and_outside(self):
        one = await self.run_server("shop-ops", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        client.send("list")
        await client.until("There is no shopkeeper here.")
        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        client.send("list")
        await client.until("102. four great helms")
        self.assertIn("You can buy:", client.text)
        self.assertIn("-----", client.text)
        client.send("list helm")
        await client.until("great helms")
        self.assertNotIn("broadswords", client.text)
        client.send("list dragon")
        await client.until("There are no such things for sale.")
        client.send("show 102")
        await client.until("An armourer shows you a great helm.")
        client.send("buy 102")
        await client.until("You now have a great helm.")
        self.assertIn("An armourer tells you 'That'll be 4 gold 17 silver, please.'", client.text)
        client.send("buy 999")
        await client.until("There is no such thing for sale.")
        client.send("value helm")
        await client.until("An armourer tells you 'Well ... I wouldn't give more than ")
        client.send("sell helm")
        await client.until("You sell a great helm.")
        self.assertIn("An armourer tells you 'Here you have ", client.text)
        self.assertTrue((await one.answer({"command": "world room 2"}))["ok"])
        await client.until("The Street")
        self.assertTrue((await one.answer({"command": "world person travelling merchant"}))["ok"])
        await client.until("Travelling merchant has arrived")
        client.send("list")
        await client.until("You can buy:")

    async def test_stand_in_carried_prepends_and_numbered_items(self):
        one = await self.run_server("numbered-items", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        client.send("buy 101")
        await client.until("You now have a fine leather helmet.")
        client.send("buy 102")
        await client.until("You now have a great helm.")
        client.send("inventory")
        await client.until("</prompt>")
        self.assertIn("You are carrying:\r\na great helm\r\na fine leather helmet\r\na torch", client.text)
        client.send("value 2.helm")
        await client.until("2 silver and 20 copper for that.'")
        client.send("value 3.helm")
        await client.until("You don't have that.")
        client.send("value 0.helm")
        await client.until("You don't have that.")
        client.send("drop 2.helm")
        await client.until("You drop a fine leather helmet.")
        client.send("drop 2.helm")
        await client.until("You don't have that.")
        client.send("get 2.helm")
        await client.until("You don't see that here.")
        client.send("get helm")
        await client.until("You get a fine leather helmet.")
        client.send("inventory")
        await client.until("</prompt>")
        self.assertIn("You are carrying:\r\na fine leather helmet\r\na great helm\r\na torch", client.text)
        client.send("sell 2.helm")
        await client.until("You sell a great helm.")
        client.send("sell 2.helm")
        await client.until("You don't have that.")
        client.send("inventory")
        await client.until("</prompt>")
        self.assertIn("You are carrying:\r\na fine leather helmet\r\na torch", client.text)

    async def test_stand_in_shop_updates_carried_and_purse(self):
        one = await self.run_server("shop-purse", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        client.send("score")
        await client.until("You have 10 gold coins.")
        client.send("stat")
        await client.until("Gold: 10.")
        client.send("buy 102")
        await client.until("You now have a great helm.")
        client.send("score")
        await client.until("You have 5 gold coins and 3 silver pennies.")
        client.send("stat")
        await client.until("Gold: 5.")
        client.send("buy 102")
        await client.until("You now have a great helm.")
        client.send("buy 102")
        await client.until("An armourer tells you 'You can't afford it.'")
        client.send("sell 2.helm")
        await client.until("You sell a great helm.")
        self.assertIn("An armourer tells you 'Here you have 2 gold, 8 silver, and 50 copper for that.'", client.text)
        client.send("score")
        await client.until("You have 2 gold coins, 14 silver pennies, and 50 copper pennies.")
        client.send("inventory")
        await client.until("</prompt>")
        self.assertEqual(client.text.count("a great helm"), 1)

    async def test_stand_in_pager_continues_and_quits(self):
        one = await self.run_server("pager", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        self.assertTrue((await one.answer({"command": "world page 3"}))["ok"])
        self.assertFalse((await one.answer({"command": "world page nope"}))["ok"])
        client.send("list")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (33%) ***")
        self.assertIn("101. twelve fine leather helmets", client.text)
        self.assertNotIn("203. six iron broadswords", client.text)
        self.assertNotIn("</prompt>", client.text)
        self.assertFalse((await one.answer({"command": "world page 0"}))["ok"])
        client.send("r")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (33%) ***")
        self.assertIn("101. twelve fine leather helmets", client.text)
        client.send("")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (66%) ***")
        self.assertIn("103. six pot helms", client.text)
        self.assertNotIn("304. nine strips of dried meat", client.text)
        client.send("b")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (33%) ***")
        self.assertIn("101. twelve fine leather helmets", client.text)
        client.send("")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (66%) ***")
        client.send("")
        await client.until("</prompt>")
        self.assertIn("304. nine strips of dried meat", client.text)
        self.assertNotIn("Return: continue", client.text)
        client.send("list")
        await client.until("*** Return: continue, b: back, r: redisplay, q: quit (33%) ***")
        client.send("q")
        await client.until("</prompt>")
        self.assertNotIn("203. six iron broadswords", client.text)
        self.assertTrue((await one.answer({"command": "world page 0"}))["ok"])
        client.send("list")
        await client.until("</prompt>")
        self.assertIn("304. nine strips of dried meat", client.text)
        self.assertNotIn("Return: continue", client.text)
        client.send("score")
        await client.until("52/52 hits")

    async def test_stand_in_hold_and_release_command_reply(self):
        one = await self.run_server("hold-reply", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertFalse((await one.answer({"command": "world hold"}))["ok"])
        self.assertTrue((await one.answer({"command": "world hold inventory"}))["ok"])
        client.send("inventory")
        await asyncio.sleep(0.1)
        self.assertEqual(client.text, "")
        client.send("score")
        await client.until("52/52 hits")
        self.assertNotIn("You are carrying:", client.text)
        self.assertTrue((await one.answer({"command": "world release inventory"}))["ok"])
        await client.until("You are carrying:\r\na torch")

    async def test_stand_in_guild_prac_vs_general_prac(self):
        one = await self.run_server("guild-prac", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        client.send("prac")
        await client.until("Parry")
        self.assertIn("Skill             Knowledge  Difficulty  Class", client.text)
        self.assertTrue((await one.answer({"command": "world room 5"}))["ok"])
        await client.until("Warriors' Guild")
        client.send("prac")
        await client.until("Glorfindel can teach you the skills below.")
        self.assertIn("Skill         Sessions  Knowledge  Difficulty  Advice", client.text)
        self.assertIn("Bash", client.text)
        client.send("prac bash")
        await client.until("You took 2 out of 11 sessions in this skill. Your knowledge is now 40%.")
        client.send("prac")
        await client.until("You have 4 practice sessions left.")
        self.assertTrue((await one.answer({"command": "world room 6"}))["ok"])
        await client.until("Mages' Guild")
        client.send("prac")
        await client.until("Erestor can teach you the spells below.")
        client.send("prac detect")
        await client.until("You took 2 out of 8 sessions in this spell. Your knowledge is now 66%.")

    async def test_stand_in_trophies_and_news(self):
        one = await self.run_server("trop-news", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        client.send("trop")
        await client.until("Total kills: 7 (4 distinct).")
        self.assertIn("*** TROPHY *** (Kills, Knowledge, Name)", client.text)
        self.assertIn("#Ugluk", client.text)
        client.send("trophy wolf")
        await client.until("Total matching kills: 2 (1 distinct).")
        client.send("news")
        await client.until("21003* : Winter roads in Eriador (Estel)")
        self.assertIn("News of Arda", client.text)
        self.assertIn("21002* : Bree market hours (Manwe)", client.text)
        self.assertNotIn("21000-", client.text)
        client.send("news tail 20")
        await client.until("21000- : Welcome to Arda (Varda)")
        client.send("news whole")
        await client.until("21001+ : Ranger patrols along the Greenway (Elrond)")
        client.send("news 21002")
        await client.until("shops of Bree-town")
        client.send("news search ranger")
        await client.until("21001+ : Ranger patrols along the Greenway (Elrond)")
        self.assertNotIn("21002*", client.text)

    def test_mov_replay_skips_nul_padding_lines(self):
        path = os.path.join(self.folder, "padded.log")
        with open(path, "wb") as handle:
            handle.write(
                b"\x00\x00\x00\x00\n"
                b"\x00\x00of Middle-earth. May your visit here be... interesting.\n"
                b"\x00\x00line First line\r\n"
                b"\x00\x00\x00\r\n"
                b"sleep 100\n"
                b"\x00prompt > \n"
                b"\x00\x00"
            )
        self.assertTrue(replay.is_mov(path))
        self.assertEqual(replay.parse_mov(path), [("line", "First line"), ("sleep", 100), ("prompt", "> ")])

    async def test_stand_in_equipment_bare_info_and_second_character_fresh_state(self):
        opener_re = re.compile(r"^You are an? (?:male|female|neuter) .+\.$")
        rank_re = re.compile(r"^This ranks you as (\S+)(?: (.+?))? ?\(level (\d+)\)\.$")
        coins_re = re.compile(r"^You have [\d,]+ (?:gold|silver|copper)\b")
        coin_re = re.compile(r"([\d,]+) (gold|silver|copper)\b")

        one = await self.run_server("char-two", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("list")
        listed = await client.until("Account> ")
        self.assertIn(stand_in.CHARACTER, listed)
        self.assertIn(stand_in.CHARACTER2, listed)

        client.send("play tester")
        await client.until("The Inn")
        self.assertEqual(client.last["Char.Name"]["name"], stand_in.CHARACTER)
        for cmd in ("equipment", "eq"):
            client.send(cmd)
            eq_text = await client.until("</prompt>")
            self.assertIn("You are using:\r\n&lt;worn on body&gt;       a shining chain mail shirt (flawless)", eq_text)
            self.assertIn("You are using:\r\n<worn on body>       a shining chain mail shirt (flawless)", wire.plain(eq_text))
        for cmd in ("examine", "exa"):
            client.send(cmd)
            ex_text = await client.until("</prompt>")
            self.assertIn("<room><name>The Inn", ex_text)
            self.assertIn("Exits:", ex_text)
        client.send("examine torch")
        self.assertIn("You see nothing special.", await client.until("</prompt>"))

        client.send("info")
        info_text = await client.until("</prompt>")
        lines = [line for line in info_text.split("\r\n") if line and not line.startswith("<prompt>")]
        self.assertRegex(lines[0], opener_re)
        self.assertRegex(lines[1], rank_re)
        self.assertEqual(rank_re.match(lines[1]).group(1), stand_in.CHARACTER)
        self.assertRegex(lines[2], coins_re)
        self.assertEqual(coin_re.findall(lines[2]), [("10", "gold")])

        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        client.send("buy 101")
        await client.until("You now have a fine leather helmet.")
        client.send("buy 103")
        await client.until("You now have a pot helm.")
        client.send("sell pot helm")
        await client.until("You sell a pot helm.")
        client.send("info")
        info_after = await client.until("</prompt>")
        after_lines = [line for line in info_after.split("\r\n") if line and not line.startswith("<prompt>")]
        self.assertRegex(after_lines[0], opener_re)
        self.assertRegex(after_lines[1], rank_re)
        self.assertRegex(after_lines[2], coins_re)
        self.assertEqual(coin_re.findall(after_lines[2]), [("9", "gold"), ("3", "silver"), ("9", "copper")])
        self.assertEqual(after_lines[2], "You have 9 gold coins, 3 silver pennies, and 9 copper pennies.")

        self.assertTrue((await one.answer({"command": "world room %d" % stand_in.START_ROOM}))["ok"])
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world person a grey wolf"}))["ok"])
        await client.until("A grey wolf has arrived")
        client.send("rent")
        await client.until("Account> ")
        client.send("quit")
        await asyncio.wait_for(client.reader.read(), 5)
        client.writer.close()

        second = await (await Client(one.game_port).open()).log_in()
        second.send("play rover")
        await second.until("The Inn")
        self.assertEqual(second.last["Char.Name"]["name"], stand_in.CHARACTER2)
        self.assertEqual(second.last["Room.Chars.Set"], [])
        second.send("inventory")
        inv_text = await second.until("</prompt>")
        self.assertIn("You are carrying:\r\na water skin", inv_text)
        self.assertNotIn("a torch", inv_text)
        self.assertNotIn("fine leather helmet", inv_text)
        second.send("eq")
        eq_rover = await second.until("</prompt>")
        self.assertIn("You are using:\r\n&lt;worn about body&gt;    a forest green cloak (flawless)", eq_rover)
        self.assertIn("You are using:\r\n<worn about body>    a forest green cloak (flawless)", wire.plain(eq_rover))
        self.assertNotIn("chain mail shirt", eq_rover)
        second.send("info")
        info_rover = await second.until("</prompt>")
        rover_lines = [line for line in info_rover.split("\r\n") if line and not line.startswith("<prompt>")]
        self.assertRegex(rover_lines[0], opener_re)
        self.assertEqual(rank_re.match(rover_lines[1]).group(1), stand_in.CHARACTER2)
        self.assertRegex(rover_lines[2], coins_re)
        self.assertEqual(coin_re.findall(rover_lines[2]), [("6", "gold"), ("3", "silver"), ("45", "copper")])
        self.assertEqual(rover_lines[2], "You have 6 gold coins, 3 silver pennies, and 45 copper pennies.")
        second.send("trop")
        trop_rover = await second.until("</prompt>")
        self.assertIn("a brown bear", trop_rover)
        self.assertNotIn("a grey wolf", trop_rover)
        self.assertIn("Total kills: 1 (1 distinct).", trop_rover)
        second.send("prac")
        prac_rover = await second.until("</prompt>")
        self.assertIn("Swim", prac_rover)
        self.assertNotIn("Parry", prac_rover)
        second.writer.close()

    async def test_stand_in_switching_character_from_menu_resets_state(self):
        one = await self.run_server("char-switch", "stand-in", small_world())
        client = await (await Client(one.game_port).open()).log_in()
        client.send("play tester")
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world room 4"}))["ok"])
        await client.until("The Armoury")
        client.send("buy 101")
        await client.until("You now have a fine leather helmet.")
        self.assertTrue((await one.answer({"command": "world room %d" % stand_in.START_ROOM}))["ok"])
        await client.until("The Inn")
        self.assertTrue((await one.answer({"command": "world person a grey wolf"}))["ok"])
        await client.until("A grey wolf has arrived")
        client.send("rent")
        await client.until("Account> ")
        client.send("play Rover")
        await client.until("The Inn")
        self.assertEqual(client.last["Char.Name"]["name"], stand_in.CHARACTER2)
        self.assertEqual(client.last["Room.Chars.Set"], [])
        self.assertEqual(one.upstream.session.carried, ["a water skin"])
        self.assertEqual(one.upstream.session.worn, [("<worn about body>", "a forest green cloak (flawless)")])
        self.assertEqual(one.upstream.session.copper, 12345)
        self.assertEqual(one.upstream.session.trophy_rows, stand_in.TROPHY_ROWS_ROVER)
        self.assertEqual(one.upstream.session.practice_text, stand_in.PRACTICE_ROVER)
        self.assertEqual(one.upstream.session.room, stand_in.START_ROOM)
        self.assertEqual(one.upstream.session.people, [])
        client.writer.close()


class Game:
    def __init__(self, about=True):
        self.about, self.asked, self.writer = about, [], None

    async def open(self):
        self.listening = await asyncio.start_server(self.serve, "127.0.0.1", 0)
        self.port = self.listening.sockets[0].getsockname()[1]
        return self

    async def serve(self, reader, writer):
        self.writer, split = writer, wire.Splitter()
        writer.write(wire.option(wire.WILL, wire.GMCP) + wire.text("Connected to the running game.\r\n"))
        if not self.about:
            writer.close()
            return
        while data := await reader.read(65536):
            for kind, value in split.feed(data):
                if kind == "block":
                    asked = json.loads(wire.package_of(value[1])[1])
                    self.asked.append((asked["word"], asked["rest"]))
                    told = {"about": {"version": "9"}, "look": {"value": "caf\u00e9"}, "state": {"value": "x" * (3 << 20)}}.get(asked["word"], {})
                    writer.write(wire.gmcp("Indemma.Answer", {"id": asked["id"], "ok": asked["word"] != "nothing", **told}))
        writer.close()


class Joining(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder)
        patch = mock.patch.dict(os.environ, {"INDEMMA_PLAY_RUN": self.folder})
        patch.start()
        self.addCleanup(patch.stop)

    async def join(self, port):
        one = server.PlayServer("j", server.JOINED, self.folder, port=port)
        await one.open()
        self.addAsyncCleanup(one.stop)
        return one

    async def game(self, about=True):
        one = await Game(about).open()
        self.addCleanup(one.listening.close)
        return one

    async def test_a_session_joins_a_game_as_a_client_and_is_answered(self):
        game = await self.game()
        one = await self.join(game.port)
        self.assertTrue((await one.answer({"command": "ready 5"}))["ok"])
        self.assertEqual((await one.answer({"command": "look x"}))["value"], "caf\u00e9")
        self.assertEqual(len((await one.answer({"command": "state"}))["value"]), 3 << 20)
        self.assertFalse((await one.answer({"command": "nothing"}))["ok"])
        self.assertEqual(game.asked[:3], [("flow", "all"), ("about", ""), ("look", "x")])
        self.assertEqual(len(game.asked), 5)

    async def test_what_flows_in_the_game_is_recorded(self):
        game = await self.game()
        one = await self.join(game.port)
        await one.answer({"command": "ready 5"})
        game.writer.write(wire.gmcp("Indemma.Flow", {"from": "engine", "changed": {"clock.hour": [1, 2]}}))
        self.assertTrue((await one.answer({"command": "expect 3s from=engine clock.hour"}))["ok"])

    async def test_a_message_that_cannot_be_read_is_named_in_the_record(self):
        game = await self.game()
        one = await self.join(game.port)
        await one.answer({"command": "ready 5"})
        game.writer.write(wire.gmcp("Indemma.Flow", {}).replace(b"{}", b'{"a": "\x01"}'))
        deadline = time.monotonic() + 3
        while not any("cannot be read" in str(e.get("error", "")) for e in one.record.entries) and time.monotonic() < deadline:
            await asyncio.sleep(0.05)
        self.assertTrue(any("cannot be read" in str(e.get("error", "")) for e in one.record.entries))

    async def test_the_games_own_bytes_are_kept_exact_and_read_as_mumes(self):
        game = await self.game()
        one = await self.join(game.port)
        await one.answer({"command": "ready 5"})
        heard = b"A troll roars.\r\n\xe9\xff\xff" + wire.gmcp("Char.Vitals", {"hp": 7})
        for at in range(0, len(heard), 9):
            game.writer.write(wire.gmcp("Indemma.Wire", {"n": 1, "t": 1.5, "from": "read", "at": at, "size": 9, "raw": 9, "came": 1.5}))
            game.writer.write(wire.gmcp("Indemma.Wire", {"n": 1, "t": 1.5, "from": "mume", "at": at, "bytes": base64.b64encode(heard[at:at + 9]).decode()}))
        game.writer.write(wire.gmcp("Indemma.Wire", {"n": 2, "t": 1.5, "from": "sent", "at": 0, "bytes": base64.b64encode(b"look\r\n").decode()}))
        self.assertTrue((await one.answer({"command": "expect 3s from=client look"}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 1s Char.Vitals.*7"}))["ok"])
        self.assertTrue((await one.answer({"command": "expect 1s troll roars"}))["ok"])
        self.assertEqual(b"".join(data for _, _, data, _ in exact.read(one.in_game.path, "mume")), heard)

    async def test_a_game_without_the_bytes_says_why_and_a_broken_stream_ends_nothing(self):
        game = await self.game()
        one = await self.join(game.port)
        await one.answer({"command": "ready 5"})
        game.writer.write(wire.gmcp("Indemma.Answer", {"id": 1, "ok": True, "no_wire": "a separate MMapper"}))
        self.assertTrue((await one.answer({"command": "expect 3s from=server a separate MMapper"}))["ok"])
        with mock.patch.object(wire.Splitter, "feed", side_effect=wire.WireError("never ended")):
            one.wired({"from": "mume", "at": 0, "t": 1, "bytes": ""})
        self.assertTrue((await one.answer({"command": "expect 1s from=server never ended"}))["ok"])
        self.assertTrue((await one.answer({"command": "look x"}))["ok"])

    async def test_where_no_game_listens_it_says_what_to_switch_on(self):
        one = await self.join(way_in.free_port())
        answer = await one.answer({"command": "ready 5"})
        self.assertFalse(answer["ok"])
        self.assertIn("Let another client connect", answer["error"])

    async def test_a_game_that_has_a_client_turns_it_away(self):
        one = await self.join((await self.game(about=False)).port)
        self.assertIn("another client", (await one.answer({"command": "ready 5"}))["error"])

    async def test_another_program_on_the_port_is_told_from_the_game(self):
        held = []
        silent = await asyncio.start_server(lambda reader, writer: held.append(writer), "127.0.0.1", 0)
        self.addCleanup(silent.close)
        one = await self.join(silent.sockets[0].getsockname()[1])
        self.assertIn("is it the game", (await one.answer({"command": "ready 1"}))["error"])

    async def test_a_command_the_game_would_drop_is_refused_at_once(self):
        one = await self.join((await self.game()).port)
        await one.answer({"command": "ready 5"})
        self.assertIn("over", (await one.answer({"command": "typed " + "x" * way_in.ASK_MOST}))["error"])

    async def test_a_command_is_answered_when_the_game_leaves(self):
        game = await self.game()
        one = await self.join(game.port)
        await one.answer({"command": "ready 5"})
        game.writer.close()
        self.assertFalse((await one.answer({"command": "look x"}))["ok"])

    async def test_the_visitor_neither_logs_in_nor_speaks_as_mume(self):
        one = await self.join((await self.game()).port)
        for command in ("login", "enter", "world text A troll roars."):
            self.assertFalse((await one.answer({"command": command}))["ok"], command)


class Plans(unittest.TestCase):
    def test_every_plan_reads_and_uses_known_commands(self):
        for name in plans.names():
            for step in plans.read(name)["steps"]:
                for command in step["commands"]:
                    self.assertIn(command.split()[0], front.HELP.replace(":", " ").split(), "%s: %s" % (name, command))

    def test_a_plan_says_what_it_asks_and_touches(self):
        with self.assertRaises(plans.PlanError):
            plans.parse("x", "world: stand-in\na step\n  ready\n")
        with self.assertRaises(plans.PlanError):
            plans.read("../../etc/passwd")

    def test_a_run_stops_at_the_first_failure_and_says_so_in_the_log(self):
        plan = plans.parse("x", "asks: a?\nworld: either\ntouches: nothing\none\n  ready\ntwo\n  is a b\n  never\nthree\n  never\n")
        asked = []

        def ask(command):
            asked.append(command)
            return {"ok": not command.startswith("is"), "error": "it is c"}
        self.assertEqual([ok for _, ok, _ in plans.run(plan, ask)], [True, False])
        self.assertNotIn("never", asked)
        self.assertIn("mark failed x | two: `is a b`: it is c", asked)
        self.assertEqual(asked[-1], "mark ended x | 1 of 3 steps passed")

    def test_a_plan_of_separate_cases_goes_on_after_a_failure_but_not_after_its_first_step(self):
        text = "asks: a?\nworld: either\ntouches: nothing\nfailure: goes on\none\n  %s\ntwo\n  is a b\nthree\n  wait 1\n"

        def ask(command):
            return {"ok": not command.startswith("is"), "error": "it is c"}
        self.assertEqual([ok for _, ok, _ in plans.run(plans.parse("x", text % "ready"), ask)], [True, False, True])
        self.assertEqual([ok for _, ok, _ in plans.run(plans.parse("x", text % "is a b"), ask)], [False])
        with self.assertRaises(plans.PlanError):
            plans.parse("x", (text % "ready").replace("goes on", "maybe"))

    def test_pictures_mode_takes_a_shot_after_each_passing_step_without_one(self):
        text = (
            "asks: do pictures capture each passing step?\n"
            "world: stand-in\n"
            "touches: nothing\n"
            "failure: goes on\n"
            "the character is in the game\n"
            "  ready\n"
            "the inventory shows the torch\n"
            "  press Inventory\n"
            "a step that already takes a shot\n"
            "  shot custom-name\n"
            "a failing step takes no shot\n"
            "  is a b\n"
            "the skills show the practice table\n"
            "  press Skills\n"
        )
        plan = plans.parse("x", text)
        asked_without = []
        plans.run(plan, lambda c: (asked_without.append(c), {"ok": not c.startswith("is"), "error": "nope"})[1])
        self.assertEqual([c for c in asked_without if c.startswith("shot ")], ["shot custom-name"])

        asked_with = []
        results = plans.run(plan, lambda c: (asked_with.append(c), {"ok": not c.startswith("is"), "error": "nope"})[1], pictures=True)
        self.assertEqual([ok for _, ok, _ in results], [True, True, True, False, True])
        self.assertEqual(
            [c for c in asked_with if c.startswith("shot ")],
            [
                "shot 01-the-character-is-in-the-game",
                "shot 02-the-inventory-shows-the-torch",
                "shot custom-name",
                "shot 05-the-skills-show-the-practice-table",
            ],
        )

    def test_pictures_mode_reports_shot_failure_and_validates_long_slugs(self):
        self.assertEqual(plans.shot_name(1, "???"), "01-step")
        long_name = plans.shot_name(12, "a very long step title " * 5)
        self.assertLessEqual(len(long_name), 60)
        self.assertRegex(long_name, r"^[A-Za-z0-9_-]{1,60}$")

        plan = plans.parse("x", "asks: a?\nworld: stand-in\ntouches: nothing\nthe character is in the game\n  ready\n")
        results = plans.run(
            plan,
            lambda c: {"ok": False, "error": "no gpu"} if c.startswith("shot ") else {"ok": True},
            pictures=True,
        )
        self.assertEqual(results, [("the character is in the game", False, "`shot 01-the-character-is-in-the-game`: no gpu")])

    def test_check_forwards_pictures_flag_to_plans_run(self):
        plan = plans.parse("windows", "asks: a?\nworld: stand-in\ntouches: nothing\none\n  ready\n")
        seen = {}

        def fake_run(given_plan, ask, pictures=False):
            seen["pictures"] = pictures
            return [("one", True, "")]

        with mock.patch.object(plans, "read", return_value=plan), \
                mock.patch.object(front, "start", return_value={"ok": True, "world": "stand-in", "folder": "play-server/f"}), \
                mock.patch.object(front, "request", return_value={"ok": True}), \
                mock.patch.object(plans, "run", side_effect=fake_run):
            results = front.check("windows", pictures=True)
        self.assertTrue(seen["pictures"])
        self.assertTrue(all(ok for _, ok, _ in results))

    def test_on_the_real_mume_a_reaction_only_watches(self):
        live = reactions.Reactions(live=True)
        for command in ("send flee", "typed flee", "line flee", "key F1", "press Flee", "call x.send []", "feed A.B {}", "enter"):
            self.assertIn("robot", live.add("r /hits you/ do " + command), command)
        self.assertEqual(live.add("r /hits you/ do note hit"), "")

    def test_a_reaction_cannot_storm(self):
        now = {"s": 0.0}
        rules = reactions.Reactions(live=False, clock=lambda: now["s"])
        rules.add("r /x/ do note x")
        self.assertEqual([len(rules.due({"from": "mume", "text": "x"})) for _ in range(3)], [1, 0, 0])
        now["s"] = 2.0
        self.assertEqual(len(rules.due({"from": "mume", "text": "x"})), 1)

    def test_the_log_prints_no_terminal_codes_of_others(self):
        self.assertNotIn("\x1b", front.line_of({"n": 1, "t": 0, "from": "mume", "text": "\x1b]0;owned\x07hi"}, colour=False))

    def test_lacks_is_reading_and_documented_in_help(self):
        self.assertIn("lacks", server.READING)
        self.assertIn("lacks [5s] WINDOW WORDS[|WORDS...]", front.HELP)

    def test_play_through_plan_fails_when_a_window_keeps_the_old_list(self):
        plan = plans.read("play-through")
        clean = plans.run(plan, lambda _command: {"ok": True})
        self.assertEqual(len(clean), len(plan["steps"]))
        self.assertTrue(all(ok for _, ok, _ in clean))

        def stale_window(command):
            if command.startswith("lacks 5s * Tester|"):
                return {"ok": False, "error": "open window 'InventoryWindow (InventoryWindow)' still says 'fine leather helmet'"}
            return {"ok": True}

        results = plans.run(plan, stale_window)
        self.assertFalse(results[-1][1])
        self.assertEqual(results[-1][0], "a second login as Rover shows only Rover's fresh state")
        self.assertIn("still says 'fine leather helmet'", results[-1][2])


class Story(unittest.TestCase):
    def told(self, **entry):
        one = play_story.told({"n": 1, "t": 0, **entry})
        return one and (one["kind"], one["text"])

    def test_mumes_words_are_told_once_and_without_markup(self):
        self.assertEqual(self.told(**{"from": "mume"}, text="<room><name>The Inn\r\n</name></room>\r\n\r\n&lt;hi&gt; \x1b[1m"),
                         ("mume", "The Inn\n<hi>"))
        self.assertIsNone(self.told(**{"from": "mume"}, text="<prompt>*#&gt;</prompt>"))
        self.assertEqual(self.told(**{"from": "mume"}, text="<prompt>Account password: </prompt>"), ("mume", "Account password:"))
        for quiet in ({"from": "mume", "telnet": "GA"}, {"from": "mume", "gmcp": "Char.Vitals", "payload": "{}"},
                      {"from": "core", "package": "MMapper.Terminal.Output", "payload": "{}", "kept": True},
                      {"from": "engine", "changed": {"clock.hour": [11, 12]}}):
            self.assertIsNone(self.told(**quiet), quiet)

    def test_changes_read_as_words(self):
        for changed, words in (({"vitals.hp": [52.0, 17.0]}, "vitals: hp 52 → 17"),
                               ({"vitals.hp": [None, 52.0], "vitals.maxhp": [None, 60.0]}, "vitals: hp 52/60"),
                               ({"room.id": ["1", "3926"], "room.name": ["A", "The Inn"]}, "room: The Inn (3926)"),
                               ({"people.7": [None, '{"id":7,"name":"a grey wolf"}']}, "people: + a grey wolf"),
                               ({"vitals.hp": [5, None], "vitals.mp": [5, None]}, "vitals: cleared"),
                               ({"inventory": ["[]", '[{"name":"a torch"}]']}, "inventory: a torch")):
            self.assertEqual(self.told(**{"from": "core"}, package="X", kept=True, changed=changed), ("game", words))

    def test_what_went_wrong_stands_out(self):
        self.assertEqual(self.told(**{"from": "guard"}, refused="kill orc", why="not on the live list"), ("blocked", "kill orc: not on the live list"))
        self.assertEqual(self.told(**{"from": "core"}, package="A.B", kept=False, why="bad-json"), ("dropped", "A.B: bad-json"))
        self.assertEqual(self.told(**{"from": "test"}, test="failed x | two: `is a b`: it is c"), ("failed", "two: `is a b`: it is c"))
        self.assertIsNotNone(self.told(**{"from": "core"}, changed={"broken": 3}))
        self.assertEqual(self.told(**{"from": "guard"}, attendance="over", why="the way out alone"), ("session", "the way out alone"))
        self.assertEqual(self.told(**{"from": "server"}, kept="rent first " * 9), ("session", "rent first " * 9))


class Mcp(unittest.TestCase):
    def test_the_protocol_answers(self):
        asks = [{"id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18"}}, {"method": "notifications/initialized"},
                {"id": 2, "method": "tools/list"}, {"id": 3, "method": "tools/call", "params": {"name": "nothing"}},
                {"id": 4, "method": "tools/call", "params": {"name": "play_do", "arguments": {"session": "none-here", "commands": ["state"]}}}]
        sink = io.StringIO()
        front.mcp(io.StringIO("".join(json.dumps(a) + "\n" for a in asks)), sink)
        answers = [json.loads(line) for line in sink.getvalue().splitlines()]
        self.assertEqual([a["id"] for a in answers], [1, 2, 3, 4])
        self.assertEqual(len(answers[1]["result"]["tools"]), len(front.TOOLS))
        self.assertEqual(answers[2]["error"]["code"], -32602)
        self.assertTrue(answers[3]["result"]["isError"])


if __name__ == "__main__":
    unittest.main()
