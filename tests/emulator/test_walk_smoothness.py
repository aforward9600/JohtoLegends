"""60fps overworld pacing (NextOverworldFrame, VBlank overrun flag): while the
player walks, the scroll shown at each VBlank advances by exactly one pixel.
A step-start tick runs LoadMapPart and overruns a frame; without the
catch-up the screen repeats a frame once per tile.

The four walks start from the same spot and stay clear of NPCs coming into
view. test_npc_entering_view walks until one does: its 24-tile sprite is
copied by GDMA in H-Blanks (SafeHDMATransfer), so the walk must not stall,
the VBlank interrupt must still arrive at LY_VBLANK, and the tiles must land.

test_text_close_font_reload closes the start menu, which reloads the
128-tile font (aligned at the start of bank $41): it must go by GDMA within a
frame. Every copy that still uses Request2bpp/1bpp's VBlank loop must wait
ceil(tiles / rate) frames, with no empty frame after an exact multiple.

test_bag_pictures(_female) open the bag and switch pocket: each 15-tile
pocket picture (PackGFX / PackFGFX, aligned at the start of their banks)
must go by GDMA within a frame and match the ROM. test_trainer_card_pages
does the same for the trainer card's first two pages, and
FrontpicCopies.test_stats_frontpic for a Pokemon's front pic on its stats.
test_run_start(_female) start and stop running: both player sprite swaps
(the running sprites live in the aligned "Sprites 4") must go by GDMA."""

import unittest

import test_dynamic_sprites as dynamic_sprites  # module, so its suite isn't collected twice
from harness import Game, map_table
from test_item_icons import start_menu_cursor

START_MAP, START_X, START_Y = "BlackthornCity", 12, 22
TILES = 4
PIXELS = TILES * 16  # walking moves 1 pixel per frame
# Walking down from here, an NPC comes into view at the end of the 5th tile.
NPC_X, NPC_Y, NPC_TILES = 23, 20, 5
MAX_NPC_STALL = 0
RUNNING_SHOES = 2  # wOptions2 bit: set = always run, B walks (constants/wram_constants.asm)
MAX_GDMA_FRAMES = 1  # SafeHDMATransfer waits a frame if the copy would reach VBlank
STARTMENUITEM_STATUS = 3  # the trainer card
LY_VBLANK = 144
rLY = 0xFF44


def scroll_delta(a, b):
    return max(abs(((b[i] - a[i] + 128) & 0xFF) - 128) for i in (0, 1))


class CopyHooks(unittest.TestCase):
    """A game with VBlank, object-spawn and Request2bpp/1bpp/GDMA hooks."""

    @classmethod
    def setUpClass(cls):
        cls.game = Game()
        cls.game.continue_game()
        cls.start = map_table()[START_MAP]
        cls.scroll = []
        cls.vblank_ly = []
        cls.spawned = []
        cls.requests = []  # [kind, tiles, rate, frames waited]
        gb, mem = cls.game.gb, cls.game.gb.memory
        scx, scy = cls.game.symbol("hSCX")[1], cls.game.symbol("hSCY")[1]

        def vblank(_):
            cls.scroll.append((mem[scx], mem[scy]))
            cls.vblank_ly.append(mem[rLY])
        gb.hook_register(*cls.game.symbol("VBlank"), vblank, None)
        gb.hook_register(*cls.game.symbol("CopyObjectStruct"),
                         lambda _: cls.spawned.append(True), None)

        # Each pass of a .wait/.wait2 loop is one DelayFrame. A GDMA copy
        # records the VBlanks between its call and SafeHDMATransfer.done.
        def start(kind):
            def cb(_):
                rf = gb.register_file
                cls.requests.append([kind, rf.C, rf.A if kind == "2bpp" else 8, 0, None])
            return cb

        def waited(_):
            if cls.requests:
                cls.requests[-1][3] += 1

        def gdma_start(_):
            if cls.requests:
                cls.requests[-1][4] = len(cls.vblank_ly)

        def gdma_done(_):
            if cls.requests and cls.requests[-1][4] is not None:
                cls.requests[-1][3] = len(cls.vblank_ly) - cls.requests[-1][4]
                cls.requests[-1][4] = "gdma"
        for kind, base in (("2bpp", "Request2bppAtRate"), ("1bpp", "Request1bpp")):
            gb.hook_register(*cls.game.symbol(base), start(kind), None)
            gb.hook_register(*cls.game.symbol(base + ".wait"), waited, None)
            gb.hook_register(*cls.game.symbol(base + ".wait2"), waited, None)
        gb.hook_register(*cls.game.symbol("SafeHDMATransfer"), gdma_start, None)
        gb.hook_register(*cls.game.symbol("SafeHDMATransfer.done"), gdma_done, None)

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

    def check_loop_requests(self):
        for kind, tiles, rate, frames, path in self.requests:
            if path != "gdma" and frames:
                self.assertEqual(frames, -(-tiles // rate),
                                 f"{kind} copy of {tiles} tiles at {rate} per VBlank waited {frames} frames")

    def check_gdma(self, copies, what):
        self.assertTrue(copies, f"no {what} copy: {self.requests}")
        for _, tiles, _, frames, path in copies:
            self.assertEqual(path, "gdma", f"{what} ({tiles} tiles) was not copied by GDMA (is it still aligned?)")
            self.assertLessEqual(frames, MAX_GDMA_FRAMES, f"{what} ({tiles} tiles) took {frames} frames")


class WalkSmoothness(CopyHooks):
    def walk(self, button):
        g = self.game
        self.assertTrue(g.warp(*self.start, START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        self.scroll.clear()
        self.spawned.clear()
        g.gb.button_press(button)
        moved = 0
        for _ in range(PIXELS + 30):
            g.tick(1)
            if len(self.scroll) > 1:
                moved = sum(scroll_delta(a, b) for a, b in zip(self.scroll, self.scroll[1:]))
            if moved >= PIXELS - 1:
                break
        g.gb.button_release(button)
        g.tick(30)
        self.assertFalse(self.spawned, f"{button}: an object came into view; pick a clearer route")
        deltas = [scroll_delta(a, b) for a, b in zip(self.scroll, self.scroll[1:])]
        moving = [i for i, d in enumerate(deltas) if d]
        self.assertGreaterEqual(len(moving), PIXELS, f"{button}: the player was blocked")
        run = deltas[moving[0]:moving[0] + PIXELS]
        self.assertNotIn(0, run, f"{button}: a frame repeated mid-walk: {run}")
        self.assertEqual(max(run), 1, f"{button}: the scroll skipped a frame: {run}")

    resolve = dynamic_sprites.DynamicSprites.resolve
    check_objects = dynamic_sprites.DynamicSprites.check_objects

    def test_npc_entering_view(self):
        g = self.game
        self.assertTrue(g.warp(*self.start, NPC_X, NPC_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        self.scroll.clear()
        self.vblank_ly.clear()
        self.spawned.clear()
        g.gb.button_press("down")
        moved = 0
        for _ in range(NPC_TILES * 16 + 30):
            g.tick(1)
            if len(self.scroll) > 1:
                moved = sum(scroll_delta(a, b) for a, b in zip(self.scroll, self.scroll[1:]))
            if moved >= NPC_TILES * 16:
                break
        g.gb.button_release("down")
        g.tick(30)
        self.assertTrue(self.spawned, "no object came into view; the route changed")
        self.assertEqual(moved, NPC_TILES * 16, "the walk was cut short")
        deltas = [scroll_delta(a, b) for a, b in zip(self.scroll, self.scroll[1:])]
        moving = [i for i, d in enumerate(deltas) if d]
        run = deltas[moving[0]:moving[-1] + 1]
        longest = streak = 0
        for d in run:
            streak = streak + 1 if d == 0 else 0
            longest = max(longest, streak)
        self.assertLessEqual(longest, MAX_NPC_STALL,
                             f"loading the entering object's sprite held {longest} frames")
        self.assertEqual(max(run), 1, "the scroll skipped a frame")
        late = sorted({ly for ly in self.vblank_ly if ly != LY_VBLANK})
        self.assertFalse(late, f"VBlank interrupt entered at LY {late}, not {LY_VBLANK}")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        self.assertGreater(self.check_objects("after the NPC came into view"), 0)

    def test_text_close_font_reload(self):
        g = self.game
        self.assertTrue(g.warp(*self.start, START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        self.requests.clear()
        for button, wait in (("start", 40), ("b", 60)):
            g.gb.button_press(button)
            g.tick(4)
            g.gb.button_release(button)
            g.tick(wait)
        self.assertTrue(g.settle(), "the start menu did not close")
        font = [r for r in self.requests if r[0] == "2bpp" and r[1] == 128]
        self.assertTrue(font, f"closing the menu did not reload the font: {self.requests}")
        for _, _, _, frames, path in font:
            self.assertEqual(path, "gdma", "the font was not copied by GDMA (is it still aligned?)")
            self.assertLessEqual(frames, MAX_GDMA_FRAMES, f"the font copy took {frames} frames")
        self.check_loop_requests()

    def bag_pictures(self, female):
        """Open the bag (this save's start menu cursor rests on it), switch
        pocket, close it: each 15-tile pocket picture goes by GDMA and lands."""
        g = self.game
        self.assertTrue(g.warp(*self.start, START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        gender = g.read("wPlayerGender")[0]
        g.write("wPlayerGender", [gender | 1 if female else gender & ~1])
        pictures = "PackFGFX" if female else "PackGFX"
        bank, base = g.symbol(pictures)
        pointers = g.symbol(pictures + "Pointers")
        try:
            self.requests.clear()
            g.press("start", 4, 40)
            g.press("a", 4, 90)
            for _ in range(2):  # the pocket shown on opening, then the next one
                pocket = g.read("wCurPocket")[0]
                lo, hi = g.rom_bytes(pointers[0], pointers[1] + 2 * pocket, 2)
                source = lo | hi << 8
                expected = g.rom_bytes(bank, source, 15 * 16)
                self.assertEqual(g.vram(0, 0x9500, 15 * 16), expected,
                                 f"{pictures} pocket {pocket} did not land in VRAM")
                g.press("right", 4, 40)
            g.press("b", 4, 60)
            g.press("b", 4, 60)
        finally:
            g.write("wPlayerGender", [gender])
        self.assertTrue(g.settle(), "the bag and start menu did not close")
        bag = [r for r in self.requests if r[0] == "2bpp" and r[1] == 15]
        self.assertGreaterEqual(len(bag), 2, f"the bag did not open or switch pocket: {self.requests}")
        for _, _, _, frames, path in bag:
            self.assertEqual(path, "gdma", f"{pictures} was not copied by GDMA (is it still aligned?)")
            self.assertLessEqual(frames, MAX_GDMA_FRAMES, f"a pocket picture took {frames} frames")
        self.check_loop_requests()

    def test_trainer_card_pages(self):
        """Open the trainer card and turn to page 2: its 86- and 44-tile page
        graphics go by GDMA within a frame and land."""
        g = self.game
        self.assertTrue(g.warp(*self.start, START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        g.press("start", 4, 40)  # read the start menu's item list, then close it
        items = g.read("wMenuItemsList", 12)
        g.press("b", 4, 40)
        self.assertTrue(g.settle(), "the start menu did not close")
        self.assertIn(STARTMENUITEM_STATUS, items[1:1 + items[0]], f"no trainer card entry: {items}")
        g.write("wBattleMenuCursorBuffer", [items[1:].index(STARTMENUITEM_STATUS) + 1])

        def rom(label, tiles):
            bank, address = g.symbol(label)
            return g.rom_bytes(bank, address, tiles * 16)
        self.requests.clear()
        g.press("start", 4, 40)
        g.press("a", 4, 90)
        self.assertEqual(g.vram(0, 0x9290, 86 * 16), rom("CardStatusGFX", 86), "page 1 did not land")
        g.press("a", 4, 90)
        self.assertEqual(g.vram(0, 0x9290, 86 * 16), rom("LeaderGFX", 86), "page 2 leaders did not land")
        self.assertEqual(g.vram(0, 0x8000, 44 * 16), rom("BadgeGFX", 44), "page 2 badges did not land")
        for _ in range(4):
            g.press("b", 4, 40)
        self.assertTrue(g.settle(), "the trainer card and start menu did not close")
        card = [r for r in self.requests if r[0] == "2bpp" and r[1] in (86, 44)]
        self.assertGreaterEqual(len(card), 3, f"the card pages did not load: {self.requests}")
        for _, tiles, _, frames, path in card:
            self.assertEqual(path, "gdma", f"a {tiles}-tile card page was not copied by GDMA")
            self.assertLessEqual(frames, MAX_GDMA_FRAMES, f"a {tiles}-tile card page took {frames} frames")
        self.check_loop_requests()

    def run_start(self, female):
        """Start running (B held, auto-run option off), then stop: both sprite
        swaps go by GDMA within a frame and the running sprite lands in VRAM."""
        g = self.game
        self.assertTrue(g.warp(*self.start, START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        gender = g.read("wPlayerGender")[0]
        options = g.read("wOptions2")[0]
        g.write("wPlayerGender", [gender | 1 if female else gender & ~1])
        g.write("wOptions2", [options & ~(1 << RUNNING_SHOES)])  # off: holding B runs
        sprite = "KrisRunSpriteGFX" if female else "ChrisRunSpriteGFX"
        try:
            self.requests.clear()
            g.gb.button_press("b")
            g.gb.button_press("right")
            g.tick(20)
            vram = [g.vram(bank, 0x8000, 0x1000) for bank in (0, 1)]
            g.gb.button_release("right")
            g.gb.button_release("b")
            g.tick(30)
        finally:
            g.write("wPlayerGender", [gender])
            g.write("wOptions2", [options])
        bank, address = g.symbol(sprite)
        tiles = g.rom_bytes(bank, address, 12 * 16)  # the slot is dynamic: look in both banks
        self.assertTrue(any(tiles in v for v in vram), f"{sprite} did not land in sprite VRAM")
        # GetUsedSprite's merged load: one 24-tile request to run, another back to walking
        run = [r for r in self.requests if r[0] == "2bpp" and r[1] == 24]
        self.assertGreaterEqual(len(run), 2, f"running did not swap the player's sprite: {self.requests}")
        self.check_gdma(run, sprite)
        self.check_loop_requests()
        self.assertTrue(g.settle(), "the overworld did not become idle")

    def test_run_start(self):
        self.run_start(female=False)

    def test_run_start_female(self):
        self.run_start(female=True)

    def test_bag_pictures(self):
        self.bag_pictures(female=False)

    def test_bag_pictures_female(self):
        self.bag_pictures(female=True)

    def test_walk_right(self):
        self.walk("right")

    def test_walk_left(self):
        self.walk("left")

    def test_walk_down(self):
        self.walk("down")

    def test_walk_up(self):
        self.walk("up")


class FrontpicCopies(CopyHooks):
    """Its own game: giving the save a party changes the start menu."""

    def test_stats_frontpic(self):
        """Open a party Pokemon's stats: both 49-tile copies of its front pic
        (sPaddedEnemyFrontPic, aligned at the start of SRAM, to VRAM banks 0
        and 1) go by GDMA within a frame and land."""
        g = self.game
        self.assertTrue(g.warp(*map_table()[START_MAP], START_X, START_Y), "warp failed")
        self.assertTrue(g.settle(), "the overworld did not become idle")
        g.ensure_party()
        self.assertTrue(g.settle(), "the overworld did not become idle")
        g.press("start", 4, 30)
        start_menu_cursor(g, "STARTMENUITEM_POKEMON")
        g.press("a", 4, 90)  # party menu
        g.press("a", 4, 30)  # first Pokemon
        self.requests.clear()
        g.press("a", 4, 120)  # stats
        bank, address = g.symbol("sPaddedEnemyFrontPic")
        pic = bytes(g.gb.memory[bank, address:address + 49 * 16])
        self.assertNotEqual(pic, bytes(len(pic)), "no front pic in SRAM")
        self.assertEqual(g.vram(0, 0x9000, len(pic)), pic, "the front pic did not land in VRAM bank 0")
        self.assertEqual(g.vram(1, 0x9000, len(pic)), pic, "the front pic did not land in VRAM bank 1")
        frontpic = [r for r in self.requests if r[0] == "2bpp" and r[1] == 49]
        self.assertEqual(len(frontpic), 2, f"expected two front pic copies: {self.requests}")
        self.check_gdma(frontpic, "the front pic")
        self.check_loop_requests()
        for _ in range(4):
            g.press("b", 4, 60)
        self.assertTrue(g.settle(), "the stats screen and menus did not close")


if __name__ == "__main__":
    unittest.main()
