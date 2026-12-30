"""Huffman text compression (tools/huffman.py, engine/text/huffman.asm, home/text.asm).

Compressed dialogue prints the characters the decoder tables give, ends where
uncompressed text would, and works after a nametag. A "<CTXT>" or "<HFCONT>"
byte in a RAM string is a plain tile.
"""

import re
import sys
import unittest
from collections import Counter
from io import BytesIO

from harness import ROM, ROOT, Game, const_values

sys.path.insert(0, str(ROOT / "tools"))
import huffman  # noqa: E402

SYM = ROM.with_suffix(".sym")
CTXT, HFCONT, END, SPACE = 0x01, 0x02, 0x50, 0x7F
LINE, NEXT, DONE = 0x4F, 0x4E, 0x57
A, B = 0x80, 0x81
TX_START = 0x00
TX_NAMETAG = 0x17  # after TX_FAR ($16) in macros/scripts/text.asm
TX_END = 0x50
SCREEN_WIDTH = 20
TEXTBOX_Y, TEXTBOX_INNERX = 12, 1
NAMETAG_FILL = 0xBB  # "─"
NO_TEXT_SCROLL = const_values(ROOT / "constants/wram_constants.asm",
                              {"NO_TEXT_SCROLL"})["NO_TEXT_SCROLL"]


def symbols():
    out = {}
    for line in SYM.read_text().splitlines():
        m = re.match(r"^([0-9a-f]{2}):([0-9a-f]{4}) (\S+)$", line.strip())
        if m:
            out[m.group(3)] = (int(m.group(1), 16), int(m.group(2), 16))
    return out


def rom_offset(bank, address):
    return bank * 0x4000 + address - 0x4000 if address >= 0x4000 else address


def simple(decoded):
    """Text with no control characters but <LINE>/<NEXT>, ending in "@" or <DONE>."""
    return all(b == SPACE or b >= 0x80 or b in (LINE, NEXT) for b in decoded[:-1]) \
        and decoded[-1] in (END, DONE)


def layout(decoded, start):
    """{tilemap offset: tile} that PlaceString writes for simple text from start."""
    tiles, line_start, pos = {}, start, start
    for b in decoded[:-1]:
        if b == LINE:
            line_start = pos = 16 * SCREEN_WIDTH + 1
        elif b == NEXT:
            line_start = pos = line_start + 2 * SCREEN_WIDTH
        else:
            tiles[pos] = b
            pos += 1
    return tiles


class HuffmanTextTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.game = Game()
        cls.game.continue_game()
        cls.state = BytesIO()
        cls.game.gb.save_state(cls.state)
        cls.sym = symbols()
        cls.rom = ROM.read_bytes()
        cls.spin = next(i for i in range(0x150, 0x4000)
                        if cls.rom[i] == 0x18 and cls.rom[i + 1] == 0xFE)
        cls.tables = huffman.load_tables()

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def setUp(self):
        self.state.seek(0)
        self.game.gb.load_state(self.state)
        options = self.game.read("wOptions")[0] | 1 << NO_TEXT_SCROLL
        self.game.write("wOptions", bytes([options]))  # no letter delay
        self.game.write("wTileMap", bytes([SPACE]) * 360)

    def call(self, routine, bank, de=0, hl=0, bc=0):
        """Run routine (with text bank `bank`) until it returns to a "jr @"
        in ROM; True if it returned."""
        gb = self.game.gb
        regs = gb.register_file
        gb.memory[0x2000] = bank
        self.game.write("hROMBank", bytes([bank]))
        sp = regs.SP - 2
        gb.memory[sp] = self.spin & 0xFF
        gb.memory[sp + 1] = self.spin >> 8
        regs.SP = sp
        regs.D, regs.E, regs.B, regs.C = de >> 8, de & 0xFF, bc >> 8, bc & 0xFF
        regs.HL = hl
        regs.PC = self.sym[routine][1]
        for _ in range(600):
            self.game.tick(1)
            if regs.PC in (self.spin, self.spin + 1):
                return True
        return False

    def tiles(self):
        return list(self.game.read("wTileMap", 360))

    def compressed_texts(self, prefix=(TX_START,)):
        """(label, bank, address, decoded, stream length) of texts in ROM that
        start with prefix and then a compressed segment."""
        for label, (bank, address) in sorted(self.sym.items()):
            if bank == 0 or address < 0x4000 or not label.endswith("Text") or "." in label:
                continue
            off = rom_offset(bank, address)
            body = self.rom[off:off + 512]
            if list(body[:len(prefix)]) != list(prefix):
                continue
            k = len(prefix)
            if prefix[0] == TX_NAMETAG:
                if END not in body[1:24]:
                    continue
                k = body.index(END, 1) + 1
                if body[k] != TX_START:
                    continue
                k += 1
            if body[k] != CTXT:
                continue
            decoded, length = self.tables.decode(body[k:] + bytes(8), 0)
            yield label, bank, address, k, decoded, length

    def test_radio_text_is_not_compressed(self):
        """The radio copies its lines to wRadioText and prints them from RAM."""
        far = set()
        for path in [ROOT / "engine/pokegear/radio.asm", *(ROOT / "data/radio").glob("*.asm")]:
            far |= set(re.findall(r"^\s*text_far\s+(\w+)", path.read_text(errors="replace"), re.M))
        checked = 0
        for label in sorted(far):
            if label not in self.sym:
                continue
            body = self.rom[rom_offset(*self.sym[label]):][:2]
            if body[0] == TX_START:
                self.assertNotEqual(body[1], CTXT, label)
                checked += 1
        self.assertGreaterEqual(checked, 25)

    def test_markers_in_a_ram_string_are_tiles(self):
        for marker in (CTXT, HFCONT):
            with self.subTest(marker=marker):
                self.setUp()
                buffer = self.sym["wStringBuffer1"]
                self.game.write("wStringBuffer1", bytes([A, marker, B, END]))
                self.game.gb.memory[0xFF70] = buffer[0]
                self.assertTrue(self.call("PlaceString", 1, de=buffer[1],
                                          hl=self.sym["wTileMap"][1]))
                self.assertEqual(self.tiles()[:5], [A, marker, B, SPACE, SPACE])

    def test_compressed_text_prints_and_ends_like_raw_text(self):
        tilemap = self.sym["wTileMap"][1]
        done_stop = self.sym["DoneText.stop"][1]
        checked = Counter()
        for label, bank, address, k, decoded, length in self.compressed_texts():
            if not simple(decoded):
                continue
            self.setUp()
            with self.subTest(label=label):
                self.assertTrue(self.call("PlaceString", bank, de=address + k, hl=tilemap),
                                "PlaceString did not return")
                want = [SPACE] * 360
                for pos, tile in layout(decoded, 0).items():
                    want[pos] = tile
                self.assertEqual(self.tiles(), want)
                regs = self.game.gb.register_file
                de = regs.D << 8 | regs.E
                # "@": de = the stream's last byte, as for uncompressed text
                self.assertEqual(de, done_stop - 1 if decoded[-1] == DONE
                                 else address + k + length - 1)
            checked[decoded[-1]] += 1
            if sum(checked.values()) >= 40 and checked[END] >= 3:
                break
        self.assertGreaterEqual(checked[DONE], 10, checked)
        self.assertGreaterEqual(checked[END], 3, checked)

    def test_nametag_then_compressed_text(self):
        tilemap = self.sym["wTileMap"][1]
        checked = 0
        for label, bank, address, k, decoded, _ in self.compressed_texts((TX_NAMETAG,)):
            if not simple(decoded) or decoded[-1] != DONE:
                continue
            self.setUp()
            name = self.rom[rom_offset(bank, address) + 1:rom_offset(bank, address) + k - 2]
            text_at = (TEXTBOX_Y + 2) * SCREEN_WIDTH + TEXTBOX_INNERX
            with self.subTest(label=label):
                self.assertTrue(self.call("PlaceHLTextAtBC", bank, hl=address,
                                          bc=tilemap + text_at), "text did not end")
                tiles = self.tiles()
                bar = TEXTBOX_Y * SCREEN_WIDTH + TEXTBOX_INNERX
                self.assertEqual(tiles[bar:bar + 18],
                                 list(name) + [NAMETAG_FILL] * (18 - len(name)))
                for pos, tile in layout(decoded, text_at).items():
                    self.assertEqual(tiles[pos], tile, pos)
            checked += 1
            if checked == 5:
                break
        self.assertGreaterEqual(checked, 1)


if __name__ == "__main__":
    unittest.main()
