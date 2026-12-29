"""PPS (engine/pokegear/pps.asm): the first Pokégear card, one row per Call,
unlocked by the ENGINE_*_CALL* flags (bits of wPPSFlags) and given by the
givecall script macro."""

import unittest

from harness import ROOT, SCRIPT_END, Game, const_values

CARDS = const_values(ROOT / "engine/pokegear/pokegear.asm",
                     {"POKEGEARCARD_PPS", "POKEGEARCARD_CLOCK"})
STATES = const_values(ROOT / "engine/pokegear/pokegear.asm", {"POKEGEARSTATE_PPSJOYPAD"})
ROWS = const_values(ROOT / "constants/wram_constants.asm",
                    {"PPS_PIDGEOT_CALL_F", "PPS_SCYTHER_CALL_F", "PPS_LAPRAS_CALLA_F"})
POKEGEAR_PPS_CARD_F = const_values(ROOT / "constants/wram_constants.asm",
                                   {"POKEGEAR_PPS_CARD_F"})["POKEGEAR_PPS_CARD_F"]
STARTMENUITEM_POKEGEAR = const_values(ROOT / "engine/menus/start_menu.asm",
                                      {"STARTMENUITEM_POKEGEAR"})["STARTMENUITEM_POKEGEAR"]
POKEGEAR_OBTAINED_F = 7  # constants/wram_constants.asm
SETVAL, FARSCALL = 0x15, 0x01  # macros/scripts/events.asm

NAMES = ["Pidgeot Call", "Voltorb Call", "Scyther Call", "Golem Call",
         "Machamp Call", "Snubbull Call", "Lapras Call"]
SPECIES = ["pidgeot", "voltorb", "scyther", "golem", "machamp", "snubbull", "lapras"]
LOCKED = "----------"
SCREEN_WIDTH = 20
ICON_TILE, ICON_PAL, VISIBLE = 0x20, 4, 4


def encode(text):
    out = []
    for c in text:
        if c == " ":
            out.append(0x7F)
        elif c == "-":
            out.append(0xE3)
        elif c.isupper():
            out.append(0x80 + ord(c) - ord("A"))
        else:
            out.append(0xA0 + ord(c) - ord("a"))
    return bytes(out)


class PPS(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.game = Game()
        cls.game.continue_game()

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def setUp(self):
        self.flags = self.game.read("wPokegearFlags")
        self.pps = self.game.read("wPPSFlags")

    def tearDown(self):
        g = self.game
        for _ in range(4):
            if g.idle():
                break
            g.press("b", 4, 40)
        self.assertTrue(g.settle(), "the overworld did not become idle")
        g.write("wPokegearFlags", self.flags)
        g.write("wPPSFlags", self.pps)

    def open_pokegear(self, pps_card=True, calls=0):
        g = self.game
        flags = self.flags[0] | 1 << POKEGEAR_PPS_CARD_F | 1 << POKEGEAR_OBTAINED_F
        if not pps_card:
            flags &= ~(1 << POKEGEAR_PPS_CARD_F)
        g.write("wPokegearFlags", bytes([flags]))
        g.write("wPPSFlags", bytes([calls]))
        self.assertTrue(g.wait_idle(), "the overworld is not idle")
        g.press("start", 4, 30)
        items = g.read("wMenuItemsList", 16)
        target = list(items[1:1 + items[0]]).index(STARTMENUITEM_POKEGEAR) + 1
        cursor = g.read("wMenuCursorY")[0]
        for _ in range(abs(target - cursor)):
            g.press("down" if target > cursor else "up", 4, 10)
        g.press("a", 4, 120)

    def row_text(self, line, length=13):
        return self.game.read("wTileMap", length, (4 + 2 * line) * SCREEN_WIDTH + 5)

    def icon_y(self, line):
        g = self.game
        size = g.symbol("wSpriteAnim3")[1] - g.symbol("wSpriteAnim2")[1]
        return g.read("wSpriteAnim2", 1, line * size + 5)[0]

    def test_opens_on_pps_with_rows_locked(self):
        self.open_pokegear(calls=0)
        g = self.game
        self.assertEqual(g.read("wPokegearCard")[0], CARDS["POKEGEARCARD_PPS"])
        self.assertEqual(g.read("wJumptableIndex")[0], STATES["POKEGEARSTATE_PPSJOYPAD"])
        for line in range(VISIBLE):
            self.assertEqual(self.row_text(line, len(LOCKED)), encode(LOCKED), f"line {line}")
            self.assertEqual(self.icon_y(line), 0, f"line {line} icon is hidden")
        g.press("a", 4, 30)  # a locked row does nothing
        self.assertEqual(g.read("wJumptableIndex")[0], STATES["POKEGEARSTATE_PPSJOYPAD"])

    def test_opens_on_clock_without_pps_card(self):
        self.open_pokegear(pps_card=False)
        self.assertEqual(self.game.read("wPokegearCard")[0], CARDS["POKEGEARCARD_CLOCK"])
        self.game.press("left", 4, 60)  # no PPS card to go to
        self.assertEqual(self.game.read("wPokegearCard")[0], CARDS["POKEGEARCARD_CLOCK"])

    def test_unlocked_rows_show_names_icons_and_colors(self):
        calls = 1 << ROWS["PPS_PIDGEOT_CALL_F"] | 1 << ROWS["PPS_SCYTHER_CALL_F"]
        self.open_pokegear(calls=calls)
        g = self.game
        self.assertEqual(self.row_text(0, len(NAMES[0])), encode(NAMES[0]))
        self.assertEqual(self.row_text(1, len(LOCKED)), encode(LOCKED))
        self.assertEqual(self.row_text(2, len(NAMES[2])), encode(NAMES[2]))
        for line in (0, 2):
            self.assertNotEqual(self.icon_y(line), 0, f"line {line} icon is shown")
            tiles = g.vram(0, 0x8000 + (ICON_TILE + line * 8) * 16, 8 * 16)
            expected = (ROOT / f"gfx/icons/{SPECIES[line]}.2bpp").read_bytes()[:8 * 16]
            self.assertEqual(tiles, expected, f"{SPECIES[line]} icon tiles")
            pal = g.read("wOBPals2", 8, (ICON_PAL + line) * 8)
            self.assertEqual(pal, g.read("wOBPals1", 8, (ICON_PAL + line) * 8))
            self.assertNotEqual(pal, bytes(8), f"{SPECIES[line]} icon colours")
        self.assertEqual(self.icon_y(1), 0)
        # the description box shows the selected (unlocked) Call's text
        self.assertNotEqual(g.read("wTileMap", 18, 14 * SCREEN_WIDTH + 1), bytes([0x7F] * 18))

    def test_scrolls_to_last_row(self):
        self.open_pokegear(calls=1 << ROWS["PPS_LAPRAS_CALLA_F"])
        g = self.game
        for _ in range(len(NAMES) + 2):
            g.press("down", 4, 20)
        self.assertEqual(g.read("wPokegearPhoneScrollPosition")[0], len(NAMES) - VISIBLE)
        self.assertEqual(g.read("wPokegearPhoneCursorPosition")[0], VISIBLE - 1)
        self.assertEqual(self.row_text(VISIBLE - 1, len(NAMES[-1])), encode(NAMES[-1]))
        self.assertNotEqual(self.icon_y(VISIBLE - 1), 0)
        self.assertEqual(self.icon_y(0), 0)  # Golem, still locked

    def test_card_order(self):
        self.open_pokegear()
        g = self.game
        g.press("right", 4, 60)
        self.assertEqual(g.read("wPokegearCard")[0], CARDS["POKEGEARCARD_CLOCK"])
        g.press("left", 4, 60)
        self.assertEqual(g.read("wPokegearCard")[0], CARDS["POKEGEARCARD_PPS"])

    def test_exit_leaves_no_used_item(self):
        self.open_pokegear()
        g = self.game
        g.press("b", 4, 60)
        self.assertEqual(g.read("wPackUsedItem")[0], 0)

    def test_givecall(self):
        g = self.game
        g.write("wPPSFlags", b"\x00")
        bank, address = g.symbol("ReceivePPSCallScript")
        g.run_script([SETVAL, ROWS["PPS_SCYTHER_CALL_F"], FARSCALL, bank,
                      address & 0xFF, address >> 8, SCRIPT_END])
        for _ in range(300):
            g.tick(1)
            if g.read("wPPSFlags")[0]:
                break
        self.assertEqual(g.read("wPPSFlags")[0], 1 << ROWS["PPS_SCYTHER_CALL_F"])
        self.assertEqual(g.read("wStringBuffer4", len(NAMES[2]) + 1), encode(NAMES[2]) + b"\x50")


if __name__ == "__main__":
    unittest.main()
