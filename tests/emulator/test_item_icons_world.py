"""Item icons outside the bag (engine/items/item_icons.asm): the mart buy menu,
item pickups in the overworld and the summary screen's item page."""

import re
import unittest

from harness import ROOT, Game, map_table
from test_item_icons import (GREY, MONOCHROME, SCREEN_WIDTH, icon_files, item_names,
                             palettes, rgb_bytes, start_menu_cursor, tm_move_types)

PACK_ICON_TILE = 0x40
ACCENT_ICON_TILE = 0xC0
VTILES1, VTILES2 = 0x8800, 0x9000
PAL_TEXT = 7
ICON_BYTES = 9 * 16
ITEM_ICON_PAL_F = 2  # wVramState
PAL_SUMMARY_ICON, PAL_PAGE = 7, 0


def gfx_constant(name):
    text = (ROOT / "constants/gfx_constants.asm").read_text()
    return int(re.search(rf"^{name}\s+EQU\s+(\d+)", text, re.M).group(1))


SUMMARY_X, SUMMARY_Y = gfx_constant("SUMMARY_ICON_X"), gfx_constant("SUMMARY_ICON_Y")


def icon_gfx(stem):
    return (ROOT / f"gfx/items/{stem}.2bpp").read_bytes()


def tile_block(first):
    return [[first + 3 * y + x for x in range(3)] for y in range(3)]


class WorldItemIcons(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.names = item_names()
        cls.files = icon_files()
        cls.item_pals = palettes(ROOT / "gfx/items/items.pal")
        cls.type_pals = palettes(ROOT / "gfx/items/tm_hm_types.pal")
        cls.maps = map_table()

    def setUp(self):
        self.game = Game()
        self.game.continue_game()

    def tearDown(self):
        self.game.__exit__()

    def tiles(self, x, y):
        return [list(self.game.read("wTileMap", 3, (y + i) * SCREEN_WIDTH + x)) for i in range(3)]

    def colors(self, buffer, pal, color=1):
        return self.game.read(buffer, 4, pal * 8 + color * 2)

    def item_colors(self, item_id):
        return rgb_bytes(self.item_pals[item_id])

    def tm_colors(self, move):
        _, types = tm_move_types()
        type_names = re.findall(r"^\s*const (\w+)",
                                (ROOT / "constants/type_constants.asm").read_text(), re.M)
        self.assertEqual(len(types[move]), 1)
        return rgb_bytes(self.type_pals[type_names.index(next(iter(types[move])))])

    def warp_facing(self, name, x, y, face):
        g = self.game
        g.warp(*self.maps[name], x, y)
        g.tick(60)
        g.press(face, 2, 20)

    def pick_up(self):
        g = self.game
        g.press("a", 4, 1)
        g.tick(150)  # "found" text written, icon shown
        self.assertEqual(self.tiles(16, 13), tile_block(ACCENT_ICON_TILE), "icon tiles")

    def close_text(self):
        g = self.game
        for _ in range(4):
            g.press("a", 4, 40)
        self.assertTrue(g.idle(), "text did not close")

    def assert_restored(self):
        g = self.game
        self.assertEqual(self.colors("wBGPals2", PAL_TEXT), self.colors("wBGPals1", PAL_TEXT),
                         "text palette restored")
        self.assertFalse(g.read("wVramState")[0] & 1 << ITEM_ICON_PAL_F)
        font = (ROOT / "gfx/font/overworld.2bpp").read_bytes()
        offset = (ACCENT_ICON_TILE - 0x80) * 16
        self.assertEqual(g.vram(0, VTILES1 + offset, ICON_BYTES), font[offset:offset + ICON_BYTES],
                         "font glyphs reloaded")

    def test_item_ball(self):
        self.warp_facing("CeruleanCave1F", 15, 13, "up")  # Nugget
        self.pick_up()
        g = self.game
        self.assertEqual(g.vram(0, VTILES1 + (ACCENT_ICON_TILE - 0x80) * 16, ICON_BYTES),
                         icon_gfx(self.files["NUGGET"]))
        self.assertEqual(self.colors("wBGPals2", PAL_TEXT),
                         self.item_colors(self.names.index("NUGGET")))
        self.close_text()
        self.assert_restored()

    def test_tm_ball(self):
        self.warp_facing("CianwoodCity", 10, 15, "up")  # TM_ROCK_TOMB
        self.pick_up()
        g = self.game
        self.assertEqual(g.vram(0, VTILES1 + (ACCENT_ICON_TILE - 0x80) * 16, ICON_BYTES),
                         icon_gfx("tm_hm"))
        self.assertEqual(self.colors("wBGPals2", PAL_TEXT), self.tm_colors("ROCK_TOMB"))
        self.close_text()
        self.assert_restored()

    def test_item_ball_monochrome(self):
        g = self.game
        g.write("wMomsName", MONOCHROME)
        self.warp_facing("CeruleanCave1F", 15, 13, "up")
        self.pick_up()
        self.assertEqual(self.colors("wBGPals2", PAL_TEXT), rgb_bytes(GREY))

    def test_mart(self):
        g = self.game
        self.warp_facing("CherrygroveMart", 2, 3, "left")
        g.press("a", 4, 60)  # greeting
        g.press("a", 4, 60)  # Buy
        stock = g.read("wCurMart", 3)
        self.assertGreaterEqual(stock[0], 2)
        for item in stock[1:]:
            self.assertEqual(self.tiles(1, 0), tile_block(PACK_ICON_TILE), "icon tiles")
            self.assertEqual([g.read("wAttrMap", 1, y * SCREEN_WIDTH + 1)[0] & 7 for y in range(3)],
                             [PAL_TEXT] * 3)
            self.assertEqual(g.vram(0, VTILES2 + PACK_ICON_TILE * 16, ICON_BYTES),
                             icon_gfx(self.files[self.names[item]]), self.names[item])
            self.assertEqual(self.colors("wBGPals2", PAL_TEXT), self.item_colors(item))
            g.press("down", 4, 20)

    def summary_page(self, item):
        g = self.game
        g.ensure_party()
        g.write("wPartyMon1Item", bytes([item]))
        g.press("start", 4, 30)
        start_menu_cursor(g, "STARTMENUITEM_POKEMON")
        g.press("a", 4, 40)
        g.press("a", 4, 20)   # first mon
        g.press("a", 4, 90)   # Stats
        g.press("right", 4, 30)  # item page

    def test_summary(self):
        g = self.game
        item = self.names.index("LEFTOVERS")
        self.summary_page(item)
        self.assertEqual(self.tiles(SUMMARY_X, SUMMARY_Y), tile_block(ACCENT_ICON_TILE), "icon tiles")
        self.assertEqual(g.vram(0, VTILES1 + (ACCENT_ICON_TILE - 0x80) * 16, ICON_BYTES),
                         icon_gfx(self.files["LEFTOVERS"]))
        # its own palette: white behind the icon, the item's colours, black
        self.assertEqual(self.icon_attrs(), [[PAL_SUMMARY_ICON] * 3] * 3)
        for buffer in ("wBGPals1", "wBGPals2"):
            pal = g.read(buffer, 8, PAL_SUMMARY_ICON * 8)
            self.assertEqual(pal[:2], rgb_bytes([(31, 31, 31)]), buffer)
            self.assertEqual(pal[2:6], self.item_colors(item), buffer)
            self.assertEqual(pal[6:], rgb_bytes([(0, 0, 0)]), buffer)
        # other pages put the page palette back on those cells
        g.press("left", 4, 30)
        self.assertNotEqual(self.tiles(SUMMARY_X, SUMMARY_Y), tile_block(ACCENT_ICON_TILE))
        self.assertEqual(self.icon_attrs(), [[PAL_PAGE] * 3] * 3)

    def test_summary_no_item(self):
        self.summary_page(0)
        self.assertEqual(self.tiles(SUMMARY_X, SUMMARY_Y), [[0x7F] * 3] * 3)
        self.assertEqual(self.icon_attrs(), [[PAL_PAGE] * 3] * 3)

    def icon_attrs(self):
        return [[a & 7 for a in self.game.read("wAttrMap", 3, (SUMMARY_Y + y) * SCREEN_WIDTH + SUMMARY_X)]
                for y in range(3)]


if __name__ == "__main__":
    unittest.main()
