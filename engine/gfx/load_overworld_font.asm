; Included first in "bank41" (at $4000) so the font is 16-byte aligned and
; Request2bpp copies it by GDMA (see CheckGDMA) instead of over 16 VBlanks.
OverworldFontGFX:
INCBIN "gfx/font/overworld.2bpp"

OverworldFontSpaceGFX:
INCBIN "gfx/font/overworld_space.2bpp"

	assert LOW(OverworldFontGFX) & $f == 0, "OverworldFontGFX must be 16-byte aligned for GDMA"
	assert LOW(OverworldFontSpaceGFX) & $f == 0, "OverworldFontSpaceGFX must be 16-byte aligned for GDMA"

LoadOverworldFont::
	ld de, OverworldFontGFX
	ld hl, vTiles1
	lb bc, BANK(OverworldFontGFX), $80
	call Get2bpp
	ld de, OverworldFontSpaceGFX
	ld hl, vTiles2 tile " "
	lb bc, BANK(OverworldFontSpaceGFX), 1
	jp Get2bpp
