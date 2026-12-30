"""Every compressed text prints exactly what it prints uncompressed.

Each text that tools/huffman.py compresses is run from its label with
PlaceHLTextAtBC, in this ROM and in a reference build of the same code with no
text compressed. Each time the text waits for a button the screen tilemap is
recorded (A is pressed every other frame, so the wait ends), as is the screen at
the end. The two runs must give the same screens, and both must return.

Slow (a few minutes), so it runs only when the reference ROM exists. Build it
with tests/emulator/build_raw_reference.sh, which writes build/raw/ (JL_RAW_ROM
names another). The reference must be built from the same source as JL_ROM.

Not covered: radio text (never compressed), and texts only reachable from code.
A text runs on the save's overworld state, not where the game shows it, so
names and numbers it prints come from that state (the same in both ROMs);
every RAM string that a text_ram prints is set to "ABCD@" first.
"""

import os
import re
import sys
import unittest
from io import BytesIO
from pathlib import Path

from harness import ROM, ROOT, Game, const_values

sys.path.insert(0, str(ROOT / "tools"))
import huffman  # noqa: E402

RAW_ROM = Path(os.environ.get("JL_RAW_ROM", ROOT / "build/raw/johtolegendsv0.1.gbc"))
SPACE = 0x7F
SCREEN_WIDTH, SCREEN_TILES = 20, 360
TEXT_AT = 14 * SCREEN_WIDTH + 1  # where a textbox's text starts
CURSOR = 17 * SCREEN_WIDTH + 18  # the blinking "▼": its state depends on timing
FRAME_LIMIT = 3000
NO_TEXT_SCROLL = const_values(ROOT / "constants/wram_constants.asm",
                              {"NO_TEXT_SCROLL"})["NO_TEXT_SCROLL"]
LABEL = re.compile(r"^(\.?[A-Za-z_]\w*)(::?|\s|$)")


def symbols(rom):
    out = {}
    for line in rom.with_suffix(".sym").read_text().splitlines():
        m = re.match(r"^([0-9a-f]{2}):([0-9a-f]{4}) (\S+)$", line.strip())
        if m:
            out[m.group(3)] = (int(m.group(1), 16), int(m.group(2), 16))
    return out


def ram_strings():
    """RAM buffers that text prints with text_ram (not set up on the overworld)."""
    names = set()
    for path in ROOT.glob("**/*.asm"):
        if "rgbds" in path.parts or "build" in path.parts:
            continue
        names |= set(re.findall(r"^\s*text_ram\s+(w\w+)\s*$", path.read_text(errors="replace"), re.M))
    return sorted(names)


def text_labels():
    """Labels that compressed dialogue starts under (the nearest label above each
    compressed segment, local labels as Global.local), in source order."""
    _, files = huffman.scan_sources()
    labels = []
    for path, (lines, segments, _, _) in sorted(files.items()):
        if "french" in path:
            continue
        for seg in segments:
            if not huffman.usable(seg):
                continue
            for i in range(seg.first, -1, -1):
                code, _ = huffman.split_comment(lines[i].rstrip("\r\n"))
                m = LABEL.match(code)
                if m and (m.group(2).startswith(":") or m.group(1).startswith(".")):
                    name = m.group(1)
                    if name.startswith("."):
                        if not seg.owner:
                            break
                        name = seg.owner + name
                    if name not in labels:
                        labels.append(name)
                    break
    return labels


class Runner:
    """Runs texts in one ROM from the save's overworld."""

    def __init__(self, rom):
        self.game = Game(rom)
        self.game.continue_game()
        self.state = BytesIO()
        self.game.gb.save_state(self.state)
        self.sym = symbols(rom)
        data = rom.read_bytes()
        self.spin = next(i for i in range(0x150, 0x4000)
                         if data[i] == 0x18 and data[i + 1] == 0xFE)
        self.tilemap = self.sym["wTileMap"][1]
        self.strings = [name for name in ram_strings() if name in self.sym]
        self.screens, self.returned = [], False
        bank, address = self.sym["ButtonSound"]
        self.game.gb.hook_register(bank, address, self.on_wait, None)
        # At the end of a frame the PC is often in the VBlank handler, so the
        # return is seen by a hook on PlaceHLTextAtBC's ret (a hook on the
        # "jr @" spin locks PyBoy up).
        start = self.sym["PlaceHLTextAtBC"][1]
        ret = start + 16  # ld a,[nn] / push af / set / ld [nn],a / call / pop af / ld [nn],a
        assert data[ret] == 0xC9, "PlaceHLTextAtBC changed: find its ret"
        self.game.gb.hook_register(0, ret, self.on_return, None)
        self.sp = None

    def on_wait(self, _):
        self.screens.append(self.screen())

    def on_return(self, _):
        if self.game.gb.register_file.SP == self.sp:
            self.returned = True

    def screen(self):
        tiles = bytearray(self.game.gb.memory[self.tilemap:self.tilemap + SCREEN_TILES])
        tiles[CURSOR] = 0
        return bytes(tiles)

    def run(self, label):
        """(returned, screens at each button wait, final screen)."""
        game, gb = self.game, self.game.gb
        self.state.seek(0)
        gb.load_state(self.state)
        game.write("wOptions", bytes([game.read("wOptions")[0] | 1 << NO_TEXT_SCROLL]))
        game.write("wLinkMode", b"\0")
        game.write("wTileMap", bytes([SPACE]) * SCREEN_TILES)
        for name in self.strings:  # "ABCD@": unterminated RAM prints over memory
            game.write(name, bytes([0x80, 0x81, 0x82, 0x83, 0x50]))
        bank, address = self.sym[label]
        regs = gb.register_file
        gb.memory[0x2000] = bank or 1
        game.write("hROMBank", bytes([bank or 1]))
        sp = regs.SP - 2
        gb.memory[sp] = self.spin & 0xFF
        gb.memory[sp + 1] = self.spin >> 8
        regs.SP = self.sp = sp
        regs.HL = address
        at = self.tilemap + TEXT_AT
        regs.B, regs.C = at >> 8, at & 0xFF
        regs.PC = self.sym["PlaceHLTextAtBC"][1]
        self.screens, self.returned = [], False
        for frame in range(FRAME_LIMIT):
            if frame & 1:
                gb.button_release("a")
            else:
                gb.button_press("a")
            gb.tick(1, False)
            if self.returned:
                break
        gb.button_release("a")
        return self.returned, self.screens, self.screen()

    def close(self):
        self.game.__exit__()


def rows(screen):
    return [screen[r * SCREEN_WIDTH:(r + 1) * SCREEN_WIDTH].hex(" ") for r in range(18)]


@unittest.skipUnless(RAW_ROM.exists(), f"no reference ROM {RAW_ROM}: "
                     "run tests/emulator/build_raw_reference.sh")
class AllTextTest(unittest.TestCase):
    def test_every_compressed_text_prints_as_uncompressed(self):
        packed_sym, raw_sym = symbols(ROM), symbols(RAW_ROM)
        globals_ = lambda sym: {n for n in sym if "." not in n}  # noqa: E731
        self.assertEqual(globals_(packed_sym) ^ globals_(raw_sym), set(),
                         f"{RAW_ROM} is not built from the same source as {ROM}")
        labels = [label for label in text_labels() if label in packed_sym]
        self.assertGreater(len(labels), 3000)
        packed, raw = Runner(ROM), Runner(RAW_ROM)
        bad, both_hung = [], []
        try:
            for label in labels:
                want, got = raw.run(label), packed.run(label)
                if want == got:
                    if not want[0]:
                        both_hung.append(label)
                    continue
                if not got[0]:
                    bad.append(f"{label}: did not return within {FRAME_LIMIT} frames"
                               + ("" if want[0] else " (nor uncompressed)"))
                    continue
                want_screens, got_screens = want[1] + [want[2]], got[1] + [got[2]]
                if len(want_screens) != len(got_screens):
                    bad.append(f"{label}: {len(got[1])} button waits, uncompressed has {len(want[1])}")
                    continue
                n = next(i for i, (a, b) in enumerate(zip(want_screens, got_screens)) if a != b)
                diff = [f"    row {r}: want {a}\n            got  {b}"
                        for r, (a, b) in enumerate(zip(rows(want_screens[n]), rows(got_screens[n])))
                        if a != b]
                bad.append(f"{label}: screen {n} differs\n" + "\n".join(diff))
        finally:
            packed.close()
            raw.close()
        print(f"\n{len(labels)} texts checked; {len(both_hung)} do not return in either ROM"
              + (": " + ", ".join(both_hung[:20]) if both_hung else ""), file=sys.stderr)
        self.assertEqual(bad, [], f"{len(bad)} of {len(labels)} texts differ:\n" + "\n".join(bad[:30]))


if __name__ == "__main__":
    unittest.main()
