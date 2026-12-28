; Item icons, ported from Polished Crystal.
; Each icon is 3x3 tiles with two colours of its own; the other two are
; white and black.

ITEM_ICON_PAL_F EQU 2 ; wVramState bit: overworld icon colours need restoring

UpdateItemIconAndDescription:
	farcall UpdateItemDescription
	ld a, [wMenuSelection]
	cp TM01
	jr c, .got_item
	xor a ; NO_ITEM (Cancel)
.got_item
	call GetItemIcon
	jr _UpdatePackIcon

UpdateTMHMIcon:
; Show the TM/HM icon coloured by the type of move [wTempTMHM].
	ld a, [wTempTMHM]
	call GetTMHMIcon
_UpdatePackIcon:
	push de
	call LoadPackIcon
	pop hl
	jp LoadPackIconPalette

UpdateMartItemIconAndDescription:
; The mart buy menu shows the icon above the item list. Its screen is
; blank behind the menu, so the icon borrows the pack's tiles and palette.
	farcall UpdateItemDescription
	ld a, [wMenuSelection]
	inc a ; -1 is Cancel
	jr z, .got_item ; NO_ITEM
	dec a
.got_item
	call GetItemIcon
	push de
	call DecompressItemIcon
	ld hl, vTiles2 tile PACK_ICON_TILE
	call RequestItemIcon
	hlcoord MART_ICON_X, MART_ICON_Y
	ld a, PACK_ICON_TILE
	call PlaceItemIconTiles
	pop hl
	jp LoadPackIconPalette

ShowItemIcon::
; Show the icon of [wCurItem] at the right of the open textbox, in place of
; nine accented glyphs that English text does not use. CloseText reloads the
; font and RestoreItemIconTextPal restores the text palette.
if !DEF(_FRENCH)
	ld a, [wCurItem]
	hlcoord OW_ICON_X, OW_ICON_Y
	call LoadAccentItemIcon
	ld de, wBGPals2 palette PAL_BG_TEXT + PAL_COLOR_SIZE
	call LoadItemIconColors_Pals2
	ld hl, wVramState
	set ITEM_ICON_PAL_F, [hl]
endc
	ret

RestoreItemIconTextPal::
; Copy the text palette's colours 1-2 back from wBGPals1 after ShowItemIcon.
	ld hl, wVramState
	bit ITEM_ICON_PAL_F, [hl]
	ret z
	res ITEM_ICON_PAL_F, [hl]
	ld hl, wBGPals1 palette PAL_BG_TEXT + PAL_COLOR_SIZE
	ld de, wBGPals2 palette PAL_BG_TEXT + PAL_COLOR_SIZE
	ld bc, 2 * PAL_COLOR_SIZE
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a
	call CopyBytes
	pop af
	ldh [rSVBK], a
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ret

UpdateSummaryItemIcon::
; Show the icon of held item e on the summary's item page, or none if e is 0
; (other pages pass 0). The icon has its own palette, PAL_SUMMARY_ICON, white
; behind it like in the bag; the summary screen uses no other palette 7.
if DEF(_FRENCH)
	ld e, NO_ITEM
endc
	ld a, e
	and a
	jr z, .got_pal ; the page's palette 0
	ld a, PAL_SUMMARY_ICON
.got_pal
	hlcoord SUMMARY_ICON_X, SUMMARY_ICON_Y, wAttrMap
	ld bc, SCREEN_WIDTH - 3
	ld d, 3
.row
	ld [hli], a
	ld [hli], a
	ld [hli], a
	add hl, bc
	dec d
	jr nz, .row
	ld a, e
	and a
	jr z, .transfer
	push de
	ld hl, .Palette
	ld de, wBGPals1 palette PAL_SUMMARY_ICON
	ld bc, 1 palettes
	ld a, BANK(wBGPals1)
	call FarCopyWRAM
	ld hl, .Palette
	ld de, wBGPals2 palette PAL_SUMMARY_ICON
	ld bc, 1 palettes
	ld a, BANK(wBGPals2)
	call FarCopyWRAM
	pop de
	ld a, e
	hlcoord SUMMARY_ICON_X, SUMMARY_ICON_Y
	call LoadAccentItemIcon
	assert PAL_SUMMARY_ICON == PAL_PACK_ICON
	call LoadPackIconPalette ; the item's colours 1-2 in both buffers
.transfer
	farcall HDMATransferAttrMapAndTileMapToWRAMBank3
	ret

.Palette:
	RGB 31, 31, 31
	RGB 31, 31, 31 ; colours 1-2 are the item's
	RGB 31, 31, 31
	RGB 00, 00, 00

LoadAccentItemIcon:
; Load the icon of item a over the glyphs at ACCENT_ICON_TILE and place it
; at hl. Return its two colours in hl.
	push hl
	call GetItemIcon
	push de
	call DecompressItemIcon
	ld hl, vTiles1 tile (ACCENT_ICON_TILE - $80)
	call RequestItemIcon
	pop de
	pop hl
	push de
	ld a, ACCENT_ICON_TILE
	call PlaceItemIconTiles
	pop hl
	ret

GetItemIcon:
; Return the icon of item a in b:hl and its two colours in de.
	cp TM01
	jr nc, .tmhm
	ld e, a
	ld d, 0
	ld hl, ItemIconPointers
	add hl, de
	add hl, de
	add hl, de
	push hl
	ld hl, ItemIconPalettes
	add hl, de
	add hl, de
	add hl, de
	add hl, de
	ld d, h
	ld e, l
	pop hl
	ld a, [hli]
	ld b, a
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ret

.tmhm
	sub TM01 - 1
	ld hl, wTempTMHM
	ld b, [hl]
	ld [hl], a
	push bc
	predef GetTMHMMove
	pop bc
	ld hl, wTempTMHM
	ld a, [hl]
	ld [hl], b
	; fallthrough

GetTMHMIcon:
; Return the TM/HM icon in b:hl and the colours of move a's type in de.
	ld l, a
	ld a, MOVE_TYPE
	call GetMoveAttribute
	and TYPE_MASK
	add a
	add a
	ld e, a
	ld d, 0
	ld hl, TMHMTypeIconPalettes
	add hl, de
	ld d, h
	ld e, l
	ld hl, TmHmIcon
	ld b, BANK(TmHmIcon)
	ret

PlaceItemIconTiles:
; Place the 3x3 icon tiles a, a+1, ... a+8 at hl.
	ld c, 3
.row
	ld [hli], a
	inc a
	ld [hli], a
	inc a
	ld [hli], a
	inc a
	ld de, SCREEN_WIDTH - 3
	add hl, de
	dec c
	jr nz, .row
	ret

DecompressItemIcon:
; Decompress the icon at b:hl to sScratch, leaving SRAM open.
	ld a, BANK(sScratch)
	call GetSRAMBank
	ld a, b
	ld de, sScratch
	jp FarDecompress

RequestItemIcon:
; Copy the icon from sScratch to VRAM at hl, then close SRAM.
	ld de, sScratch
	lb bc, BANK(RequestItemIcon), 9
	call Request2bpp
	jp CloseSRAM

ClearPackIcon:
	ld hl, NoItemIcon
	ld b, BANK(NoItemIcon)
	; fallthrough

LoadPackIcon:
; Load the icon at b:hl into the pack's icon box.
	call DecompressItemIcon
	ld hl, vTiles2 tile PACK_ICON_TILE
	jr RequestItemIcon

LoadPackIconPalette:
; Load the two icon colours at hl into palette PAL_PACK_ICON.
	call GetMonochromeIconColors
	push hl
	ld de, wBGPals1 palette PAL_PACK_ICON + PAL_COLOR_SIZE
	ld bc, 2 * PAL_COLOR_SIZE
	ld a, BANK(wBGPals1)
	call FarCopyWRAM
	pop hl
	ld de, wBGPals2 palette PAL_PACK_ICON + PAL_COLOR_SIZE
	jr _LoadItemIconColors_Pals2

LoadItemIconColors_Pals2:
; Load the two icon colours at hl into wBGPals2 at de.
	call GetMonochromeIconColors
_LoadItemIconColors_Pals2:
	ld bc, 2 * PAL_COLOR_SIZE
	ld a, BANK(wBGPals2)
	call FarCopyWRAM
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	ret

GetMonochromeIconColors:
; Replace the colours at hl with grey ones if the monochrome password is on.
	push de
	push hl
	ld de, .MonochromePassword
	ld hl, wMomsName
	ld c, 4
	call CompareBytes
	pop hl
	pop de
	ret nz
	ld hl, .MonochromeColors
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
