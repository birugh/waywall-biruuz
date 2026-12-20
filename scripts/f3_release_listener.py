#!/usr/bin/env python3
"""
Zero-dependency evdev listener for Waywall F3 toggle-on-release.

Watches keyboard devices in /dev/input/event* and emits KEY_F24 via /dev/uinput
only when F3 is released as a plain F3 press. The chord keys are the Minecraft
debug combos that do not open or close the debug screen (F3+A, F3+B, ...). The
listener mirrors Minecraft exactly: a combo only counts when the combo key is
pressed while F3 is held. A key already held before F3, or still held at F3
release without being pressed during it, does not count. Any other key pressed
while F3 is held does not cancel the emit.
After F3+F4 the next plain F3 is skipped too, because Minecraft 1.16.1 swallows
it (MC-183776) and the mirror must stay in sync.

The codes in CHORD_KEYS are the keys this listener sees, which is the output of
kanata, before waywall applies remaps.lua. So each entry is the physical key
that waywall remaps to a Minecraft debug combo key (for example physical 1 is
mapped to H, so KEY_1 is the advanced-tooltips chord. Minecraft 1.16.1 has no
F3+1/2/3 debug chart combos (added in 1.17), so physical H/8/KPPLUS are not
chords).

When waywall remaps are toggled off (Shift-F9), the game sees the physical keys
directly, so the listener switches to CHORD_KEYS_RAW. Waywall writes the status
to ~/.cache/waywall/remaps-state ("on" or "off", written atomically) on load
and after every toggle. If the file is missing or unreadable, the listener keeps
its last known status (default "on").

Prerequisites:
  - User in 'input' group (sudo usermod -aG input $USER)
  - /dev/uinput writable by 'input' group
"""

import errno
import fcntl
import glob
import os
import select
import signal
import struct
import sys

# Linux input event constants
EV_SYN = 0x00
EV_KEY = 0x01
SYN_REPORT = 0x00

KEY_F3 = 61
KEY_F4 = 62
KEY_F24 = 194
KEY_ESC = 1
KEY_1 = 2
KEY_Q = 16
KEY_T = 20
KEY_I = 23
KEY_P = 25
KEY_A = 30
KEY_D = 32
KEY_F = 33
KEY_G = 34
KEY_H = 35
KEY_X = 45
KEY_C = 46
KEY_V = 47
KEY_B = 48
KEY_N = 49

# Pre-remap keys whose Minecraft key (after remaps.lua) is a debug combo.
# A combo key does not toggle the debug screen on F3 release, so it must not
# emit KEY_F24 either. Physical key -> key the game sees:
#   X->A, D->B, P->C, C->D, N->F, V->G, 1->H, Q->I, F->N, B->P, I->Q,
#   T->T. Minecraft 1.16.1 has no F3+1/2/3 chart combos, so physical H, 8 and
#   KPPLUS (game sees 1, 2, 3) do not count as chords.
CHORD_KEYS = {
    KEY_F4,      # game mode switcher
    KEY_X,       # reload chunks (game sees A)
    KEY_D,       # entity hitboxes (game sees B)
    KEY_P,       # copy coordinates (game sees C)
    KEY_C,       # clear chat (game sees D)
    KEY_N,       # render distance (game sees F)
    KEY_V,       # chunk borders (game sees G)
    KEY_1,       # advanced tooltips (game sees H)
    KEY_Q,       # copy block/entity data (game sees I)
    KEY_F,       # toggle spectator/creative (game sees N)
    KEY_B,       # pause on lost focus (game sees P)
    KEY_I,       # help (game sees Q)
    KEY_T,       # reload resource packs (game sees T)
    KEY_ESC,     # pause without opening the game menu
}

# Same list for remaps off: the game sees physical keys, so these are the raw
# Minecraft 1.16.1 debug combo keys. F3+1/2/3 and F3+V/X do not exist in 1.16.1.
CHORD_KEYS_RAW = {
    KEY_F4,
    KEY_A,
    KEY_B,
    KEY_C,
    KEY_D,
    KEY_F,
    KEY_G,
    KEY_H,
    KEY_I,
    KEY_N,
    KEY_P,
    KEY_Q,
    KEY_T,
    KEY_ESC,
}

REMAPS_STATE_PATH = os.path.expanduser("~/.cache/waywall/remaps-state")

# Minecraft bug MC-183776: after the F3+F4 game mode switcher, the next plain
# F3 press does not toggle the debug screen (it takes two presses). So the mirror
# must skip one toggle to stay in sync.
SWALLOW_AFTER_KEYS = {KEY_F4}

# input_event struct on 64-bit Linux: long tv_sec, long tv_usec, uint16 type, uint16 code, int32 value
EVENT_FORMAT = "llHHI"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)

# ioctl helpers (Linux x86_64/arm64)
_IOC_NRBITS = 8
_IOC_TYPEBITS = 8
_IOC_SIZEBITS = 14
_IOC_NRSHIFT = 0
_IOC_TYPESHIFT = _IOC_NRSHIFT + _IOC_NRBITS
_IOC_SIZESHIFT = _IOC_TYPESHIFT + _IOC_TYPEBITS
_IOC_DIRSHIFT = _IOC_SIZESHIFT + _IOC_SIZEBITS
_IOC_WRITE = 1
_IOC_READ = 2


def _ioc(direction, ioc_type, nr, size):
    return (
        (direction << _IOC_DIRSHIFT)
        | (ord(ioc_type) << _IOC_TYPESHIFT)
        | (nr << _IOC_NRSHIFT)
        | (size << _IOC_SIZESHIFT)
    )


def _eviocgbit(ev, length):
    return _ioc(_IOC_READ, "E", 0x20 + ev, length)


def _eviocgname(length):
    return _ioc(_IOC_READ, "E", 0x06, length)


UI_SET_EVBIT = _ioc(_IOC_WRITE, "U", 100, 4)
UI_SET_KEYBIT = _ioc(_IOC_WRITE, "U", 101, 4)
UI_DEV_CREATE = _ioc(0, "U", 1, 0)
UI_DEV_DESTROY = _ioc(0, "U", 2, 0)

VIRTUAL_DEVICE_NAME = b"waywall-f3-release"


def _has_bit(buf, bit):
    byte_idx = bit // 8
    if byte_idx >= len(buf):
        return False
    return bool(buf[byte_idx] & (1 << (bit % 8)))


def _device_name(fd):
    buf = bytearray(256)
    try:
        fcntl.ioctl(fd, _eviocgname(len(buf)), buf, True)
        return buf.split(b"\x00", 1)[0]
    except OSError:
        return b""


def _is_f3_keyboard(fd):
    if _device_name(fd) == VIRTUAL_DEVICE_NAME:
        return False
    ev_bits = bytearray(4)
    try:
        fcntl.ioctl(fd, _eviocgbit(0, len(ev_bits)), ev_bits, True)
    except OSError:
        return False
    if not _has_bit(ev_bits, EV_KEY):
        return False
    key_bits = bytearray(96)
    try:
        fcntl.ioctl(fd, _eviocgbit(EV_KEY, len(key_bits)), key_bits, True)
    except OSError:
        return False
    return _has_bit(key_bits, KEY_F3)


def _open_keyboard(path):
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
    except OSError:
        return None
    if _is_f3_keyboard(fd):
        return fd
    os.close(fd)
    return None


def open_keyboards():
    fds = {}
    for path in sorted(glob.glob("/dev/input/event*")):
        fd = _open_keyboard(path)
        if fd is not None:
            fds[fd] = path
    return fds


def refresh_keyboards(fds):
    """Open keyboards that appeared after startup (for example a restarted kanata)."""
    open_paths = set(fds.values())
    for path in sorted(glob.glob("/dev/input/event*")):
        if path in open_paths:
            continue
        fd = _open_keyboard(path)
        if fd is not None:
            fds[fd] = path


def create_uinput_device():
    fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    fcntl.ioctl(fd, UI_SET_EVBIT, EV_KEY)
    fcntl.ioctl(fd, UI_SET_EVBIT, EV_SYN)
    fcntl.ioctl(fd, UI_SET_KEYBIT, KEY_F24)

    # struct uinput_user_dev (legacy interface, universally supported):
    # char name[80], input_id (4 x uint16), uint32 ff_effects_max, int32 absmax/min/fuzz/flat[64]
    name = VIRTUAL_DEVICE_NAME.ljust(80, b"\x00")
    header = struct.pack("80sHHHHI", name, 0x03, 0x1234, 0x5678, 1, 0)
    abs_pad = b"\x00" * (4 * 64 * 4)
    os.write(fd, header + abs_pad)
    fcntl.ioctl(fd, UI_DEV_CREATE)
    return fd


def emit_key(uinput_fd, code):
    for value in (1, 0):
        ev = struct.pack(EVENT_FORMAT, 0, 0, EV_KEY, code, value)
        syn = struct.pack(EVENT_FORMAT, 0, 0, EV_SYN, SYN_REPORT, 0)
        os.write(uinput_fd, ev + syn)


class RemapsState:
    """Reads ~/.cache/waywall/remaps-state with an mtime cache.

    A missing or invalid file keeps the last known value (default on).
    """

    def __init__(self, path=REMAPS_STATE_PATH):
        self.path = path
        self.active = True
        self._stamp = None

    def get(self):
        try:
            st = os.stat(self.path)
        except OSError:
            return self.active
        stamp = (st.st_mtime_ns, st.st_size, st.st_ino)
        if stamp == self._stamp:
            return self.active
        self._stamp = stamp
        try:
            with open(self.path, "r") as f:
                value = f.read(16).strip().lower()
        except OSError:
            return self.active
        if value == "on":
            self.active = True
        elif value == "off":
            self.active = False
        return self.active


class F3State:
    """Tracks F3 key state. Returns True from handle() when KEY_F24 must be sent."""

    def __init__(self):
        self.f3_down = False
        self.f3_chord = False
        self.swallow_next_f3 = False

    def handle(self, code, value, remaps_active=True):
        if value == 2:
            # Autorepeat: key state did not change.
            return False

        chords = CHORD_KEYS if remaps_active else CHORD_KEYS_RAW

        if code == KEY_F3:
            if value != 0:
                self.f3_down = True
                self.f3_chord = False
            else:
                emit = False
                if self.f3_down and not self.f3_chord:
                    if self.swallow_next_f3:
                        # MC-183776: Minecraft ignores this F3 release.
                        self.swallow_next_f3 = False
                    else:
                        emit = True
                self.f3_down = False
                self.f3_chord = False
                return emit
        elif value != 0 and code in chords:
            if value == 1 and self.f3_down:
                # Combo pressed while F3 is held: Minecraft uses the key as a
                # debug modifier, so F3 release will not toggle the debug screen.
                # A key held before F3 does not count.
                self.f3_chord = True
                # Any other debug combo clears Minecraft's swallowed F3 state.
                self.swallow_next_f3 = code in SWALLOW_AFTER_KEYS
        return False


def acquire_single_instance_lock():
    lock_path = "/tmp/waywall-f3-release.lock"
    lock_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError as err:
        os.close(lock_fd)
        if err.errno in (errno.EAGAIN, errno.EWOULDBLOCK):
            return None
        raise
    return lock_fd


def main():
    lock_fd = acquire_single_instance_lock()
    if lock_fd is None:
        return 0

    running = True

    def _stop(_signum, _frame):
        nonlocal running
        running = False

    signal.signal(signal.SIGINT, _stop)
    signal.signal(signal.SIGTERM, _stop)

    uinput_fd = create_uinput_device()
    kb_fds = open_keyboards()

    state = F3State()
    remaps_state = RemapsState()

    try:
        while running:
            try:
                readable, _, _ = select.select(list(kb_fds.keys()), [], [], 1.0)
            except select.error as err:
                if err.args and err.args[0] == errno.EINTR:
                    continue
                raise

            # Rescan on idle: kanata can restart and recreate its uinput device.
            if not readable:
                refresh_keyboards(kb_fds)
                continue

            for fd in readable:
                try:
                    data = os.read(fd, EVENT_SIZE * 64)
                except OSError as err:
                    if err.errno in (errno.EAGAIN, errno.EWOULDBLOCK):
                        continue
                    os.close(fd)
                    kb_fds.pop(fd, None)
                    continue

                if not data:
                    os.close(fd)
                    kb_fds.pop(fd, None)
                    continue

                for offset in range(0, len(data) - (len(data) % EVENT_SIZE), EVENT_SIZE):
                    _, _, ev_type, code, value = struct.unpack_from(EVENT_FORMAT, data, offset)
                    if ev_type != EV_KEY:
                        continue
                    # Check the remaps status file lazily: only around F3 and
                    # while F3 is held. The mtime check avoids re-reading it on
                    # every key event.
                    if code == KEY_F3 or state.f3_down:
                        remaps_active = remaps_state.get()
                    else:
                        remaps_active = remaps_state.active
                    if state.handle(code, value, remaps_active):
                        emit_key(uinput_fd, KEY_F24)
    finally:
        for fd in list(kb_fds.keys()):
            try:
                os.close(fd)
            except OSError:
                pass
        try:
            fcntl.ioctl(uinput_fd, UI_DEV_DESTROY)
        except OSError:
            pass
        try:
            os.close(uinput_fd)
        except OSError:
            pass


if __name__ == "__main__":
    sys.exit(main() or 0)
