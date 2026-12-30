"""60fps overworld pacing (NextOverworldFrame, VBlank overrun flag): while the
player walks, the scroll shown at each VBlank advances by exactly one pixel.
A step-start tick runs LoadMapPart and overruns a frame; without the
catch-up the screen repeats a frame once per tile.

Each walk starts from the same spot and stays clear of NPCs coming into view:
loading an entering object's sprite blocks the loop for a few frames, a
separate stall this test does not cover."""

import unittest

from harness import Game, map_table

START_MAP, START_X, START_Y = "BlackthornCity", 12, 22
TILES = 4
PIXELS = TILES * 16  # walking moves 1 pixel per frame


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
