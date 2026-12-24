; Game Boy hardware interrupts

SECTION "vblank", ROM0
	jp VBlank

SECTION "lcd", ROM0
	jp hLCDInterruptFunction

SECTION "timer", ROM0
	jp Timer

SECTION "serial", ROM0
	jp Serial

SECTION "joypad", ROM0
	jp JoypadInt
