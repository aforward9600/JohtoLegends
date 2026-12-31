; First in "Crystal Features 1" (at $12:4000) so each pocket's picture is
; 16-byte aligned and Request2bpp copies it by GDMA.
PackFGFX:
INCBIN "gfx/pack/pack_f.2bpp"

	assert LOW(PackFGFX) & $f == 0, "PackFGFX must be 16-byte aligned for GDMA"

DrawKrisPackGFX:
	ld hl, PackFGFXPointers
	add hl, de
	add hl, de
	ld a, [hli]
	ld e, a
	ld d, [hl]
	ld hl, vTiles2 tile $50
	lb bc, BANK(PackFGFX), 15
	jp Request2bpp

PackFGFXPointers:
	dw PackFGFX + (15 tiles) * 1 ; ITEM_POCKET
	dw PackFGFX + (15 tiles) * 3 ; BALL_POCKET
	dw PackFGFX + (15 tiles) * 0 ; KEY_ITEM_POCKET
	dw PackFGFX + (15 tiles) * 2 ; TM_HM_POCKET
	dw PackFGFX + (15 tiles) * 4 ; BERRY_POCKET
