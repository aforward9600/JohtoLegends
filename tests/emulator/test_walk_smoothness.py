"""60fps overworld pacing (NextOverworldFrame, VBlank overrun flag): while the
player walks, the scroll shown at each VBlank advances by exactly one pixel.
A step-start tick runs LoadMapPart and overruns a frame; without the
catch-up the screen repeats a frame once per tile.

The four walks start from the same spot and stay clear of NPCs coming into
view. Loading an entering object's sprite blocks the loop while its tiles are
copied: test_npc_entering_view caps that stall at 2 frames (one 24-tile copy
at 16 tiles per VBlank, see GetUsedSprite) and checks the tiles landed."""

import unittest

import test_dynamic_sprites as dynamic_sprites  # module, so its suite isn't collected twice
from harness import Game, map_table

START_MAP, START_X, START_Y = "BlackthornCity", 12, 22
TILES = 4
PIXELS = TILES * 16  # walking moves 1 pixel per frame
# Walking down from here, an NPC comes into view at the end of the 5th tile.
NPC_X, NPC_Y, NPC_TILES = 23, 20, 5
MAX_NPC_STALL = 2


def scroll_delta(a, b):
    return max(abs(((b[i] - a[i] + 128) & 0xFF) - 128) for i in (0, 1))


class WalkSmoothness(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.game = Game()
        cls.game.continue_game()
        cls.start = map_table()[START_MAP]
        cls.scroll = []
        cls.spawned = []
        gb, mem = cls.game.gb, cls.game.gb.memory
        scx, scy = cls.game.symbol("hSCX")[1], cls.game.symbol("hSCY")[1]
        gb.hook_register(*cls.game.symbol("VBlank"),
                         lambda _: cls.scroll.append((mem[scx], mem[scy])), None)
        gb.hook_register(*cls.game.symbol("CopyObjectStruct"),
                         lambda _: cls.spawned.append(True), None)

    @classmethod
    def tearDownClass(cls):
        cls.game.__exit__()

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
        self.assertTrue(g.settle(), "the overworld did not become idle")
        self.assertGreater(self.check_objects("after the NPC came into view"), 0)

    def test_walk_right(self):
        self.walk("right")

    def test_walk_left(self):
        self.walk("left")

    def test_walk_down(self):
        self.walk("down")

    def test_walk_up(self):
        self.walk("up")


if __name__ == "__main__":
    unittest.main()
