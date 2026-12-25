; Bag item icons, ported from Polished Crystal.
; Each icon is 3x3 tiles drawn at PACK_ICON_TILE, coloured by PAL_PACK_ICON.

UpdateItemIconAndDescription:
	farcall UpdateItemDescription
	ld a, [wMenuSelection]
	cp TM01
	jr c, .got_item
	xor a ; NO_ITEM (Cancel)
.got_item
	push af
	ld c, a
	ld b, 0
	ld hl, ItemIconPointers
	add hl, bc
	add hl, bc
	add hl, bc
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call LoadPackIcon
	pop af
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	ld de, ItemIconPalettes
	add hl, de
	jr LoadPackIconPalette

UpdateTMHMIcon:
; Show the TM/HM icon coloured by the type of move [wTempTMHM].
	ld a, [wTempTMHM]
	ld l, a
	ld a, MOVE_TYPE
	call GetMoveAttribute
	and TYPE_MASK
	add a
	add a
	ld l, a
	ld h, 0
	ld de, TMHMTypeIconPalettes
	add hl, de
	push hl
	ld hl, TmHmIcon
	ld b, BANK(TmHmIcon)
	call LoadPackIcon
	pop hl
	jr LoadPackIconPalette

ClearPackIcon:
	ld hl, NoItemIcon
	ld b, BANK(NoItemIcon)
	; fallthrough

LoadPackIcon:
; Decompress the icon at b:hl and copy it to VRAM, blacking out its
; corner pixels so it sits inside the rounded icon box.
	ld a, BANK(sScratch)
	call GetSRAMBank
	ld a, b
	ld de, sScratch
	call FarDecompress
	ld hl, sScratch
	call .Left
	ld hl, sScratch + 2 tiles
	call .Right
	ld hl, sScratch + 6 tiles + 7 * 2
	call .Left
	ld hl, sScratch + 8 tiles + 7 * 2
	call .Right
	ld de, sScratch
	ld hl, vTiles2 tile PACK_ICON_TILE
	lb bc, BANK(LoadPackIcon), 9
	call Request2bpp
	jp CloseSRAM

.Left:
	set 7, [hl]
	inc hl
	set 7, [hl]
	ret

.Right:
	set 0, [hl]
	inc hl
	set 0, [hl]
	ret

LoadPackIconPalette:
; Load the two icon colours at hl, or grey ones with the monochrome password.
	push hl
	ld de, .MonochromePassword
	ld hl, wMomsName
	ld c, 4
	call CompareBytes
	pop hl
	jr nz, .got_colors
	ld hl, .MonochromeColors
.got_colors
	push hl
	ld de, wBGPals1 palette PAL_PACK_ICON + PAL_COLOR_SIZE
	ld bc, 2 * PAL_COLOR_SIZE
	ld a, BANK(wBGPals1)
	call FarCopyWRAM
	pop hl
	ld de, wBGPals2 palette PAL_PACK_ICON + PAL_COLOR_SIZE
	ld bc, 2 * PAL_COLOR_SIZE
	ld a, BANK(wBGPals2)
	call FarCopyWRAM
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ret

.MonochromePassword:
	db "MONO" ; compared like _CGB_PackPals compares "MONOCHROME"

.MonochromeColors:
	RGB 21, 21, 21
	RGB 10, 10, 10

INCLUDE "data/items/icon_pointers.asm"

ItemIconPalettes:
INCLUDE "gfx/items/items.pal"
	assert (@ - ItemIconPalettes) == 2 * PAL_COLOR_SIZE * TM01

TMHMTypeIconPalettes:
INCLUDE "gfx/items/tm_hm_types.pal"
	assert (@ - TMHMTypeIconPalettes) == 2 * PAL_COLOR_SIZE * TYPES_END
