"""Bag item icons (engine/items/item_icons.asm): the icon box replaces the pocket
name box, the pocket name moves into the header, and each item shows its icon
and colours; TMs/HMs are coloured by move type, and the monochrome password
turns icons grey."""

import re
import unittest

from harness import ROOT, Game, const_values

ITEMS = const_values(ROOT / "constants/item_constants.asm",
                     {"NO_ITEM", "POTION", "STICK", "PEAT_BLOCK", "ORAN_BERRY", "LEFTOVERS"})
POCKETS = const_values(ROOT / "constants/item_data_constants.asm",
                       {"ITEM_POCKET", "TM_HM_POCKET"})

START_MENU_ITEMS = const_values(ROOT / "engine/menus/start_menu.asm",
                                {"STARTMENUITEM_POKEMON", "STARTMENUITEM_PACK"})


def start_menu_cursor(g, item):
    """Move the open start menu's cursor to item; the save keeps the last choice."""
    items = g.read("wMenuItemsList", 16)
    target = list(items[1:1 + items[0]]).index(START_MENU_ITEMS[item]) + 1
    cursor = g.read("wMenuCursorY")[0]
    for _ in range(abs(target - cursor)):
        g.press("down" if target > cursor else "up", 4, 10)

PACK_ICON_TILE = 0x40
VTILES2 = 0x9000
PAL_ICON_BOX, PAL_PACK_NAME, PAL_PACK_ICON = 4, 6, 7
ICON_BYTES = 9 * 16
SCREEN_WIDTH = 20
HEADER_LEFT_ARROW = 0x28

ICON_BOX = [
    [0x00, 0x04, 0x04, 0x04, 0x01],
    [0x06, 0x40, 0x41, 0x42, 0x0A],
    [0x06, 0x43, 0x44, 0x45, 0x0A],
    [0x06, 0x46, 0x47, 0x48, 0x0A],
    [0x02, 0x05, 0x05, 0x05, 0x03],
]
POCKET_NAMES = {"ITEM_POCKET": [0x06, 0x07, 0x08, 0x09, 0x0A],
                "TM_HM_POCKET": [0x10, 0x11, 0x12, 0x13, 0x14]}
MONOCHROME = bytes([0x8C, 0x8E, 0x8D, 0x8E, 0x82, 0x87, 0x91, 0x8E, 0x8C, 0x84])  # "MONOCHROME"
GREY = [(21, 21, 21), (10, 10, 10)]


def item_names():
    """Item constant names in id order, as const_values counts them."""
    text = (ROOT / "constants/item_constants.asm").read_text().split("add_tm:")[0]
    return re.findall(r"^\s*const (\w+)", text, re.M)


def icon_files():
    """{item name: icon file stem} from the pointer table and gfx/items.asm."""
    labels = dict(re.findall(r'^(\w+):: INCBIN "gfx/items/(\w+)\.2bpp\.lz"',
                             (ROOT / "gfx/items.asm").read_text(), re.M))
    table = re.findall(r"dba (\w+)\s*; (\w+)", (ROOT / "data/items/icon_pointers.asm").read_text())
    return {name: labels[label] for label, name in table}


def palettes(path):
    rgbs = [tuple(map(int, m)) for m in re.findall(r"RGB (\d+), (\d+), (\d+)", path.read_text())]
    return [rgbs[i:i + 2] for i in range(0, len(rgbs), 2)]


def tm_move_types():
    """[type name of TM01, TM02, ...] from the add_tm list and move data comments."""
    tms = re.findall(r"^\s*add_tm (\w+)", (ROOT / "constants/item_constants.asm").read_text(), re.M)
    types = {}
    for m in re.finditer(r"^\s*move \w+,\s*\d+,\s*(\w+),.*;\s*(\w+)\s*$",
                         (ROOT / "data/moves/moves.asm").read_text(), re.M):
        types.setdefault(m.group(2), set()).add(m.group(1))
    return tms, types


def expected_icon(stem):
    return (ROOT / f"gfx/items/{stem}.2bpp").read_bytes()


def rgb_bytes(colors):
    out = bytearray()
    for r, g, b in colors:
        value = r | g << 5 | b << 10
        out += bytes([value & 0xFF, value >> 8])
    return bytes(out)


class ItemIcons(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.names = item_names()
        cls.files = icon_files()
        cls.item_pals = palettes(ROOT / "gfx/items/items.pal")
        cls.type_pals = palettes(ROOT / "gfx/items/tm_hm_types.pal")
        # an item with no icon of its own, if any are left
        cls.placeholder = next((n for n in cls.names if cls.files.get(n) == "placeholder"), None)
        cls.game = Game()
        cls.game.continue_game()
        cls.in_bag = False

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def fill_bag(self):
        g = self.game
        items = [ITEMS["POTION"], ITEMS["STICK"], self.names.index(self.placeholder or "ORAN_BERRY")]
        data = bytes([len(items)]) + b"".join(bytes([i, 1]) for i in items) + b"\xff"
        g.write("wNumItems", data)
        tms = bytearray(g.symbol("wTMsHMsEnd")[1] - g.symbol("wTMsHMs")[1])
        tms[0] = 1   # TM01
        tms[12] = 1  # TM13
        g.write("wTMsHMs", bytes(tms))
        for name in ("wItemsPocketCursor", "wItemsPocketScrollPosition",
                     "wTMHMPocketCursor", "wTMHMPocketScrollPosition"):
            g.write(name, b"\x00")

    def open_bag(self, pocket):
        g = self.game
        if self.in_bag:
            g.press("b", 4, 30)  # back to the start menu
        else:
            self.fill_bag()
            g.press("start", 4, 30)
            start_menu_cursor(g, "STARTMENUITEM_PACK")
        g.write("wLastPocket", bytes([POCKETS[pocket]]))
        g.write("wItemsPocketCursor", b"\x00")
        g.write("wTMHMPocketCursor", b"\x00")
        g.press("a", 4, 90)
        type(self).in_bag = True
        self.assertEqual(self.tile(0, 0), HEADER_LEFT_ARROW, "the bag did not open")

    def tile(self, x, y, attr=False):
        return self.game.read("wAttrMap" if attr else "wTileMap", 1, y * SCREEN_WIDTH + x)[0]

    def icon_vram(self):
        return self.game.vram(0, VTILES2 + PACK_ICON_TILE * 16, ICON_BYTES)

    def icon_colors(self):
        return self.game.read("wBGPals2", 4, PAL_PACK_ICON * 8 + 2)

    def assert_item_icon(self, name):
        self.assertEqual(self.icon_vram(), expected_icon(self.files[name]), f"{name} icon")
        index = self.names.index(name)
        self.assertEqual(self.icon_colors(), rgb_bytes(self.item_pals[index]), f"{name} colours")

    def down(self):
        self.game.press("down", 4, 20)

    def test_items_pocket(self):
        self.open_bag("ITEM_POCKET")
        for y, row in enumerate(ICON_BOX):
            self.assertEqual([self.tile(x, 6 + y) for x in range(5)], row, f"icon box row {y}")
        for y in range(3):
            self.assertEqual([self.tile(1 + x, 7 + y, True) & 7 for x in range(3)], [PAL_PACK_ICON] * 3)
        # the box frame's inner fill (colour 3) is white, like the icon's background
        self.assertEqual(self.game.read("wBGPals2", 2, PAL_ICON_BOX * 8 + 6), rgb_bytes([(31, 31, 31)]))
        self.assertEqual(self.game.read("wBGPals2", 2, PAL_PACK_ICON * 8), rgb_bytes([(31, 31, 31)]))
        self.assertEqual([self.tile(x, 0) for x in range(2, 7)], POCKET_NAMES["ITEM_POCKET"])
        self.assertEqual([self.tile(x, 0, True) & 7 for x in range(2, 7)], [PAL_PACK_NAME] * 5)

        self.assert_item_icon("POTION")
        self.down()
        self.assert_item_icon("STICK")  # near match: Polished Crystal's Leek
        self.assertEqual(self.files["STICK"], "leek")
        self.down()
        self.assert_item_icon(self.placeholder or "ORAN_BERRY")
        if self.placeholder:  # no match: shared placeholder in Oran Berry colours
            self.assertEqual(self.icon_colors(),
                             rgb_bytes(self.item_pals[self.names.index("ORAN_BERRY")]))
        self.down()  # Cancel
        self.assertEqual(self.icon_vram(), expected_icon("no_item"))

    def test_icon_placeholder_tiles_white(self):
        # The box shows the bag's own icon tiles until the first icon arrives;
        # they must be colour 0 (white), not black.
        bank, address = self.game.symbol("PackMenuGFX")
        tiles = self.game.rom_bytes(bank, address + PACK_ICON_TILE * 16, ICON_BYTES)
        self.assertEqual(tiles, bytes(ICON_BYTES))

    def test_tmhm_pocket(self):
        tms, types = tm_move_types()
        type_names = re.findall(r"^\s*const (\w+)",
                                (ROOT / "constants/type_constants.asm").read_text(), re.M)
        self.open_bag("TM_HM_POCKET")
        self.assertEqual([self.tile(x, 0) for x in range(2, 7)], POCKET_NAMES["TM_HM_POCKET"])
        for number in (1, 13):
            move_types = types[tms[number - 1]]
            self.assertEqual(len(move_types), 1, f"TM{number:02} move type is ambiguous")
            pal = self.type_pals[type_names.index(move_types.pop())]
            self.assertEqual(self.icon_vram(), expected_icon("tm_hm"), f"TM{number:02} icon")
            self.assertEqual(self.icon_colors(), rgb_bytes(pal), f"TM{number:02} colours")
            self.down()
        self.assertEqual(self.icon_vram(), expected_icon("no_item"), "Cancel")

    def test_monochrome(self):
        g = self.game
        name = g.read("wMomsName", len(MONOCHROME))
        g.write("wMomsName", MONOCHROME)
        try:
            self.open_bag("ITEM_POCKET")
            self.assertEqual(self.icon_vram(), expected_icon(self.files["POTION"]))
            self.assertEqual(self.icon_colors(), rgb_bytes(GREY))
        finally:
            g.write("wMomsName", name)


if __name__ == "__main__":
    unittest.main()
