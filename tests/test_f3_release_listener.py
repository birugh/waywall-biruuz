#!/usr/bin/env python3
"""Tests for scripts/f3_release_listener.py.

Guard the Minecraft 1.16.1 debug keybinds and the false-chord leak case:
F3 -> bug_keybind -> release F3 -> mirror opens. The listener must emit
KEY_F24 exactly when the game does not treat the key as a debug chord.

Run from the repo root:
    python3 -m unittest discover -s tests -p "test_*.py"
"""

import importlib.util
import os
import re
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LISTENER = ROOT / "scripts" / "f3_release_listener.py"

spec = importlib.util.spec_from_file_location("f3_release_listener", LISTENER)
listener = importlib.util.module_from_spec(spec)
spec.loader.exec_module(listener)

# Linux evdev key codes for the keys used in remaps.lua or in debug combos.
KEYCODES = {
    "ESC": 1, "1": 2, "2": 3, "3": 4, "4": 5, "5": 6, "6": 7, "7": 8,
    "8": 9, "9": 10, "0": 11,
    "Q": 16, "W": 17, "E": 18, "R": 19, "T": 20, "Y": 21, "U": 22, "I": 23,
    "O": 24, "P": 25,
    "A": 30, "S": 31, "D": 32, "F": 33, "G": 34, "H": 35, "J": 36, "K": 37,
    "L": 38,
    "Z": 44, "X": 45, "C": 46, "V": 47, "B": 48, "N": 49, "M": 50,
    "grave": 41, "F3": 61, "F4": 62, "KPPLUS": 78,
}

# Keys that are debug combos in Minecraft 1.16.1 (after F3 is held).
# F3+1/2/3 (debug charts), F3+L, F3+V and F3+X are not combos in 1.16.1.
MC_1161_CHORDS = {
    "A", "B", "C", "D", "F", "G", "H", "I", "N", "P", "Q", "T", "ESC", "F4",
}


def _remaps_from_lua():
    """Parse remaps.lua, which only has [\"src\"] = \"dst\" entries."""
    text = (ROOT / "remaps.lua").read_text(encoding="utf-8")
    return dict(re.findall(r'^\s*\["([^"]+)"\]\s*=\s*"([^"]+)"', text, re.MULTILINE))


def _expected_on_chords():
    """Physical keys whose game key (after remaps.lua) is a 1.16.1 chord."""
    remaps = _remaps_from_lua()
    chords = set()
    for src, dst in remaps.items():
        if src in KEYCODES and dst in MC_1161_CHORDS:
            chords.add(KEYCODES[src])
    for name in MC_1161_CHORDS:
        if name not in remaps and name in KEYCODES:
            chords.add(KEYCODES[name])
    return chords


def _expected_raw_chords():
    return {KEYCODES[name] for name in MC_1161_CHORDS if name in KEYCODES}


def _press(seq, remaps_active=True):
    """Feed (code, value) events to a fresh F3State; return True if it emits."""
    state = listener.F3State()
    emitted = False
    for code, value in seq:
        if state.handle(code, value, remaps_active):
            emitted = True
    return emitted


def _combo(code, remaps_active):
    return _press(
        [
            (listener.KEY_F3, 1),
            (code, 1),
            (code, 0),
            (listener.KEY_F3, 0),
        ],
        remaps_active,
    )


class TestChordSetsMatchKeybinds(unittest.TestCase):
    def test_on_chords_match_remaps_lua(self):
        """CHORD_KEYS must follow remaps.lua; remaps changes need listener changes."""
        self.assertEqual(listener.CHORD_KEYS, _expected_on_chords())

    def test_raw_chords_match_minecraft_1161(self):
        self.assertEqual(listener.CHORD_KEYS_RAW, _expected_raw_chords())


class TestFalseChordLeak(unittest.TestCase):
    """F3 -> key -> release F3 must emit only when the game opens the menu."""

    def _check_all_keys(self, remaps_active, expected_chords):
        for name, code in KEYCODES.items():
            if code == listener.KEY_F3:
                continue
            game_sees_chord = code in expected_chords
            with self.subTest(key=name, remaps_active=remaps_active):
                self.assertEqual(
                    _combo(code, remaps_active),
                    not game_sees_chord,
                    f"mirror decision differs from game for key {name}",
                )

    def test_no_false_chord_leak_remaps_on(self):
        self._check_all_keys(True, _expected_on_chords())

    def test_no_false_chord_leak_remaps_off(self):
        self._check_all_keys(False, _expected_raw_chords())

    def test_remaps_on_known_cases(self):
        # Physical keys the game turns into 1.16.1 chords.
        for code in (KEYCODES["1"], KEYCODES["X"], KEYCODES["V"]):
            self.assertFalse(_combo(code, True))
        # Physical keys that are not chords after remaps.lua.
        for code in (KEYCODES["H"], KEYCODES["8"], KEYCODES["KPPLUS"],
                     KEYCODES["A"], KEYCODES["G"]):
            self.assertTrue(_combo(code, True))

    def test_remaps_off_known_cases(self):
        self.assertFalse(_combo(KEYCODES["H"], False))
        self.assertFalse(_combo(KEYCODES["A"], False))
        self.assertFalse(_combo(KEYCODES["G"], False))
        self.assertTrue(_combo(KEYCODES["1"], False))
        self.assertTrue(_combo(KEYCODES["X"], False))
        self.assertTrue(_combo(KEYCODES["V"], False))


class TestF3State(unittest.TestCase):
    def test_plain_f3_emits(self):
        self.assertTrue(_press([(listener.KEY_F3, 1), (listener.KEY_F3, 0)]))

    def test_key_held_before_f3_does_not_cancel(self):
        self.assertTrue(
            _press(
                [
                    (KEYCODES["A"], 1),
                    (listener.KEY_F3, 1),
                    (listener.KEY_F3, 0),
                    (KEYCODES["A"], 0),
                ],
                True,
            )
        )

    def test_other_key_does_not_cancel(self):
        self.assertTrue(
            _press(
                [
                    (listener.KEY_F3, 1),
                    (KEYCODES["W"], 1),
                    (KEYCODES["W"], 0),
                    (listener.KEY_F3, 0),
                ],
                True,
            )
        )

    def test_autorepeat_is_ignored(self):
        self.assertTrue(
            _press(
                [
                    (listener.KEY_F3, 1),
                    (KEYCODES["W"], 1),
                    (KEYCODES["W"], 2),
                    (listener.KEY_F3, 2),
                    (listener.KEY_F3, 0),
                ],
                True,
            )
        )

    def test_combo_pressed_before_f3_does_not_count(self):
        state = listener.F3State()
        events = [
            (KEYCODES["X"], 1),
            (listener.KEY_F3, 1),
            (listener.KEY_F3, 0),
        ]
        emitted = [state.handle(c, v, True) for c, v in events]
        self.assertTrue(emitted[-1])

    def test_f3_plus_f4_swallows_next_plain_f3(self):
        state = listener.F3State()
        events = [
            (listener.KEY_F3, 1), (KEYCODES["F4"], 1), (KEYCODES["F4"], 0),
            (listener.KEY_F3, 0),
            (listener.KEY_F3, 1), (listener.KEY_F3, 0),
            (listener.KEY_F3, 1), (listener.KEY_F3, 0),
        ]
        emitted = [state.handle(c, v, True) for c, v in events]
        self.assertFalse(any(emitted[:4]))
        self.assertFalse(emitted[5])
        self.assertTrue(emitted[7])

    def test_other_chord_clears_f4_swallow(self):
        state = listener.F3State()
        events = [
            (listener.KEY_F3, 1), (KEYCODES["F4"], 1), (KEYCODES["F4"], 0),
            (listener.KEY_F3, 0),
            (listener.KEY_F3, 1), (KEYCODES["X"], 1), (KEYCODES["X"], 0),
            (listener.KEY_F3, 0),
            (listener.KEY_F3, 1), (listener.KEY_F3, 0),
        ]
        emitted = [state.handle(c, v, True) for c, v in events]
        self.assertFalse(any(emitted[:8]))
        self.assertTrue(emitted[-1])

    def test_f4_swallow_persists_across_remaps_toggle(self):
        state = listener.F3State()
        self.assertFalse(state.handle(listener.KEY_F3, 1, True))
        self.assertFalse(state.handle(KEYCODES["F4"], 1, True))
        self.assertFalse(state.handle(KEYCODES["F4"], 0, True))
        self.assertFalse(state.handle(listener.KEY_F3, 0, True))
        self.assertFalse(state.handle(listener.KEY_F3, 1, False))
        self.assertFalse(state.handle(listener.KEY_F3, 0, False))
        self.assertFalse(state.handle(listener.KEY_F3, 1, False))
        self.assertTrue(state.handle(listener.KEY_F3, 0, False))


class TestRemapsState(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "remaps-state")
        self.state = listener.RemapsState(self.path)

    def tearDown(self):
        self.tmp.cleanup()

    def _write(self, text):
        # Mirror waywall's atomic writer: temp file + rename changes the inode,
        # so the mtime cache detects same-size rapid updates too.
        tmp = self.path + ".tmp"
        with open(tmp, "w") as f:
            f.write(text)
        os.replace(tmp, self.path)

    def test_missing_file_defaults_to_on(self):
        self.assertTrue(self.state.get())

    def test_reads_on_and_off(self):
        self._write("off\n")
        self.assertFalse(self.state.get())
        self._write("on\n")
        self.assertTrue(self.state.get())

    def test_invalid_content_keeps_last_value(self):
        self._write("off\n")
        self.assertFalse(self.state.get())
        self._write("garbage")
        self.assertFalse(self.state.get())

    def test_deleted_file_keeps_last_value(self):
        self._write("off\n")
        self.assertFalse(self.state.get())
        os.remove(self.path)
        self.assertFalse(self.state.get())

    def test_toggle_mid_session_changes_interpretation(self):
        self._write("on\n")
        self.assertTrue(self.state.get())
        self._write("off\n")
        remaps_active = self.state.get()
        self.assertFalse(remaps_active)

        state = listener.F3State()
        events = [
            (listener.KEY_F3, 1), (KEYCODES["1"], 1), (KEYCODES["1"], 0),
            (listener.KEY_F3, 0),
        ]
        emitted = [state.handle(c, v, remaps_active) for c, v in events]
        # With remaps off, physical 1 is not a chord in 1.16.1.
        self.assertTrue(any(emitted))


if __name__ == "__main__":
    unittest.main()
