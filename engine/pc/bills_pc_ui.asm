; Storage system screen.
; Based on newbox from Polished Crystal and CrystalShireEngine.

; See engine/pc/storage.asm for how Pokémon are stored. This has to be in the same
; bank as that. Like there, most functions refer to a Pokémon with b as the box and
; c as the slot. b is 0 for the party, or 1-NUM_BOXES. In addition to that:
; - Box -1 is an icon that isn't in a slot. Slot 0 is the one held by the cursor,
;   and slot 1 is the one that is moving by itself (the "quick" animation).
; - Slot 0 is the name of the box.
; - Box 0, slot -1 is the bag.

; There are more icons than BG palettes, so the palettes change while the screen is
; being drawn (see BillsPC_LCDCode). Interrupts can't be disabled for long because of
; that, and graphics can't be loaded at any time (see BillsPC_LoadTiles).

; Sprites:
; 0-7:   cursor and what it's holding
; 8-12:  cursor mode
; 13-16: moving icon or item
; 17-20: bag
; 21:    item of the displayed mon
; 22:    "holding item" symbol
BILLS_PC_NUM_SPRITES EQU 23

; VRAM bank 1 tiles
BILLS_PC_CURSOR_TILE     EQU $04 ; 3 tiles
BILLS_PC_HELD_ICON_TILE  EQU $08
BILLS_PC_QUICK_ICON_TILE EQU $14
BILLS_PC_MAIL_TILE       EQU $1c
BILLS_PC_ITEM_TILE       EQU $1d
BILLS_PC_MODE_TILE       EQU $24 ; 11 tiles
BILLS_PC_BAG_TILE        EQU $2f ; 8 tiles
; vTiles5, displays item names
BILLS_PC_ITEM_NAME_TILE        EQU $31
BILLS_PC_CURSOR_ITEM_NAME_TILE EQU BILLS_PC_ITEM_NAME_TILE + BILLS_PC_ITEM_NAME_TILES

; VRAM bank 0 tiles
BILLS_PC_FRAME_TILE   EQU $31 ; 16 tiles
BILLS_PC_POKERUS_TILE EQU $40
BILLS_PC_SHINY_TILE   EQU $43

; object palettes
	const_def
	const PAL_PC_ITEM
	const PAL_PC_CURSOR_1
	const PAL_PC_CURSOR_2
	const PAL_PC_HELD_ICON
	const PAL_PC_BAG
	const PAL_PC_QUICK_ICON

; wBillsPC_CursorMode values
	const_def
	const PC_MENU_MODE
	const PC_SWAP_MODE
	const PC_ITEM_MODE
NUM_PC_MODES EQU const_value

; wBillsPC_CursorAnimFlag values
PCANIM_STATIC      EQU 0
PCANIM_ANIMATE     EQU 90 ; counts down from here
PCANIM_PICKUP      EQU 91 ; to here, the distance from this is how far to move down
PCANIM_PICKUP_NEXT EQU 98

; wBillsPC_QuickFrames starts from this. The icon is at the destination in the last
; frame.
PCANIM_QUICKFRAMES EQU 9

; wBillsPC_CursorPos values ($yx)
PCPOS_FIRST_SLOT EQU $12
PCPOS_BAG        EQU $21
PCPOS_FIRST_ROW  EQU $10 ; lower values are on the name of the box

; BillsPC_MenuStrings and BillsPC_MenuJumptable indexes
	const_def
	const BOXMENU_CANCEL
	const BOXMENU_WITHDRAW
	const BOXMENU_DEPOSIT
	const BOXMENU_STATS
	const BOXMENU_SWITCH
	const BOXMENU_ITEM
	const BOXMENU_RELEASE
	const BOXMENU_RENAME
	const BOXMENU_THEME
	const BOXMENU_RELEASEALL
	const BOXMENU_TAKEMAIL
	const BOXMENU_READMAIL
	const BOXMENU_MOVEITEM
	const BOXMENU_BAGITEM
	const BOXMENU_GIVEITEM

_BillsPC:
	ld a, [wPartyCount]
	and a
	jr nz, .can_use_pc
	ld hl, .GottaHavePokemonText
	jp MenuTextboxBackup

.can_use_pc
	ld hl, wOptions
	ld a, [hl]
	push af
	set NO_TEXT_SCROLL, [hl]
	call LoadStandardMenuHeader
	call DisableSpriteUpdates
	call UseBillsPC

	; The blocks of the map share memory with this screen.
	call ReturnToMapFromSubmenu
	pop af
	ld [wOptions], a
	jp CloseSubmenu

.GottaHavePokemonText:
	; Bzzzzt! You must have a #MON to use this!
	text_far UnknownText_0x1c1328
	text_end

UseBillsPC:
	call ClearBGPalettes
	call ClearSprites
	hlcoord 0, 0, wAttrMap
	ld bc, SCREEN_WIDTH * SCREEN_HEIGHT
	xor a
	call ByteFill
	call ClearTileMap

	; Nothing is held, and the cursor is on the first slot of the box.
	ld hl, wBillsPC_CurPals
	ld bc, wBillsPC_TileBank + 1 - wBillsPC_CurPals
	xor a ; PC_MENU_MODE
	call ByteFill
	ld a, PCPOS_FIRST_SLOT
	ld [wBillsPC_CursorPos], a
	ld a, PCANIM_ANIMATE
	ld [wBillsPC_CursorAnimFlag], a
	ld hl, BillsPC_LCDCode
	ld de, wBillsPC_LCDCode
	ld bc, BILLS_PC_LCD_CODE_LENGTH
	call CopyBytes

	; Pokémon pic
	hlcoord 0, 0, wAttrMap
	lb bc, 7, 7
	ld a, 2
	call FillBoxWithByte

	; Shiny and Pokérus symbols
	hlcoord 5, 8, wAttrMap
	ld a, 3
	ld [hli], a
	ld [hl], a

	; The names of the held item and the item of the displayed mon
	hlcoord 10, 2
	ld a, BILLS_PC_CURSOR_ITEM_NAME_TILE
	call .PlaceItemName
	hlcoord 10, 3
	ld a, BILLS_PC_ITEM_NAME_TILE
	call .PlaceItemName

	; Box
	hlcoord 7, 4
	lb bc, 12, 11
	ld de, .BoxTiles
	call .PlaceBox
	hlcoord 7, 6
	lb bc, $3e, 11
	call .PlaceSpecialRow
	hlcoord 8, 5, wAttrMap
	ld bc, 11
	ld a, PAL_BG_TEXT
	call ByteFill

	; Party
	hlcoord 0, 9
	lb bc, 7, 5
	ld de, .PartyTiles
	call .PlaceBox
	hlcoord 0, 10
	lb bc, $36, 5
	call .PlaceSpecialRow
	hlcoord 2, 9
	ld a, $38
	call .PlacePartyLabel
	hlcoord 2, 10
	call .PlacePartyLabel

	; Icons
	hlcoord 1, 11
	lb bc, 3, 2
	lb de, $80, 2 | VRAM_BANK_1
	call .PlaceIcons
	hlcoord 8, 7
	lb bc, 5, 4
	lb de, $98, 4 | VRAM_BANK_1
	call .PlaceIcons

	call BillsPC_LoadScreen
	call ManageBoxes

	call ClearPalettes
	call DelayFrame
	call BillsPC_DisableHBlankPals
	call ClearSprites
	jp ClearTileMap

.PlaceItemName:
	push hl
	ld b, BILLS_PC_ITEM_NAME_TILES
.item_name_loop
	ld [hli], a
	inc a
	dec b
	jr nz, .item_name_loop
	pop hl
	ld bc, wAttrMap - wTileMap
	add hl, bc
	ld bc, BILLS_PC_ITEM_NAME_TILES
	ld a, VRAM_BANK_1
	jp ByteFill

.PlacePartyLabel:
	ld [hli], a
	inc a
	ld [hli], a
	inc a
	ld [hli], a
	inc a
	ret

.PlaceBox:
; Draws a box with room for b rows of c tiles, and its attributes.
	push bc
	push hl
	call .PlaceBorders
	pop hl
	ld bc, wAttrMap - wTileMap
	add hl, bc
	pop bc
	ld de, .BoxAttributes
.PlaceBorders:
	call .PlaceBorderRow
.box_row
	push de
	call .PlaceBorderRow
	pop de
	dec b
	jr nz, .box_row
	inc de
	inc de
	inc de
.PlaceBorderRow:
	push bc
	push hl
	ld a, [de]
	inc de
	ld [hli], a
	ld a, [de]
	inc de
.border_tile
	ld [hli], a
	dec c
	jr nz, .border_tile
	ld a, [de]
	inc de
	ld [hl], a
	pop hl
	ld bc, SCREEN_WIDTH
	add hl, bc
	pop bc
	ret

.BoxTiles:
	db $33, $32, $33 ; top
	db $31, $7f, $31 ; middle
	db $33, $32, $33 ; bottom
.PartyTiles:
	db $35, $34, $35 ; top
	db $31, $7f, $31 ; middle
	db $33, $32, $33 ; bottom
.BoxAttributes:
	db 1, 1, 1 | X_FLIP ; top
	db 1, 2 | VRAM_BANK_1, 1 | X_FLIP ; middle
	db 1 | Y_FLIP, 1 | Y_FLIP, 1 | X_FLIP | Y_FLIP ; bottom

.PlaceSpecialRow:
; Draws a row of c tiles with borders, starting from tile b.
	ld a, b
	ld [hli], a
	inc a
	ld b, 0
	push bc
	push hl
	call ByteFill
	dec a
	ld [hl], a
	pop hl
	ld bc, wAttrMap - wTileMap
	add hl, bc
	pop bc
	ld a, 1
	jp ByteFill

.PlaceIcons:
; Draws b rows of c icons, starting from tile d with attributes e. Each column uses
; the next palette.
.icon_row
	push bc
	push de
	push hl
.icon_col
	push bc
	push hl
	ld a, d
	ld [hli], a
	inc a
	ld [hl], a
	inc a
	ld bc, SCREEN_WIDTH - 1
	add hl, bc
	ld [hli], a
	inc a
	ld [hl], a
	inc a
	ld d, a
	pop hl
	push hl
	ld bc, wAttrMap - wTileMap
	add hl, bc
	ld a, e
	inc e
	lb bc, 2, 2
	call FillBoxWithByte
	pop hl
	inc hl
	inc hl
	inc hl
	pop bc
	dec c
	jr nz, .icon_col
	pop hl
	ld bc, SCREEN_WIDTH * 2
	add hl, bc
	ld a, d
	pop de
	ld d, a
	pop bc
	dec b
	jr nz, .icon_row
	ret

BillsPC_LoadScreen:
; Loads everything except for the tilemap. The screen should be white.
	call LoadStandardFont
	call LoadFontsExtra
	ld de, FontBattleExtra tile $0e
	ld hl, vTiles2 tile $6e
	lb bc, BANK(FontBattleExtra), 11
	call Get2bpp_2

	xor a
	ld [wBillsPC_TileBank], a
	ld de, StatsScreenPageTilesGFX tile 14
	ld hl, vTiles2 tile BILLS_PC_SHINY_TILE
	lb bc, BANK(StatsScreenPageTilesGFX), 1
	call BillsPC_LoadTiles
	ld de, BillsPC_FrameGFX
	ld hl, vTiles2 tile BILLS_PC_FRAME_TILE
	lb bc, BANK(BillsPC_FrameGFX), 16
	call BillsPC_LoadTiles

	ld a, 1
	ld [wBillsPC_TileBank], a
	ld de, BillsPC_CursorGFX
	ld hl, vTiles3 tile BILLS_PC_CURSOR_TILE
	lb bc, BANK(BillsPC_CursorGFX), 3
	call BillsPC_LoadTiles
	ld de, HeldItemIcons
	ld hl, vTiles3 tile BILLS_PC_MAIL_TILE
	lb bc, BANK(HeldItemIcons), 2
	call BillsPC_LoadTiles
	ld de, BillsPC_ObjGFX
	ld hl, vTiles3 tile BILLS_PC_MODE_TILE
	lb bc, BANK(BillsPC_ObjGFX), 19
	call BillsPC_LoadTiles

	ld a, [wBillsPC_CursorItemIcon]
	and a
	jr z, .no_held_item
	ld a, [wBillsPC_CursorItem]
	call BillsPC_RenderItemName
	call BillsPC_LoadCursorItemName
	jr .got_held_item
.no_held_item
	call BillsPC_BlankCursorItemName
.got_held_item

	call SetPartyIcons
	call SetBoxIconsAndName
	call BillsPC_GetThemePals
	call _GetCursorMon

	; This is done right after vblank, so the screen is still at the top.
	; fallthrough
BillsPC_EnableHBlankPals:
	; Timer interrupts could make the palettes change too late. Only the Mobile Adapter
	; needs those.
	ld hl, rIE
	res LCD_STAT, [hl]
	res TIMER, [hl]
	ld a, 71
	ldh [rLYC], a
	ld hl, wBillsPC_PalList + (2 + 4) * 2 * PAL_COLOR_SIZE
	ld de, wBillsPC_CurPals
	ld bc, (2 + 4) * 2 * PAL_COLOR_SIZE
	call CopyBytes
	ld bc, wBillsPC_LCDCode
	jr BillsPC_SetLCDInterrupt

BillsPC_DisableHBlankPals:
	ld hl, rIE
	res LCD_STAT, [hl]
	set TIMER, [hl]
	ld bc, LCD
	; fallthrough
BillsPC_SetLCDInterrupt:
	ld hl, hLCDInterruptFunction + 1
	ld a, c
	ld [hli], a
	ld [hl], b
	ld hl, rIE
	set LCD_STAT, [hl]
	ret

BillsPC_PrepareTransition:
; Call this before opening another screen.
	call LoadStandardMenuHeader
	call ClearPalettes
.wait
	; DelayFrame could wait for two frames instead of one here, and the colors would
	; change again before the palettes are disabled.
	ldh a, [hCGBPalUpdate]
	and a
	jr nz, .wait
	call BillsPC_DisableHBlankPals
	jp ClearSprites

BillsPC_ReturnFromTransition:
	call ClearPalettes
	call DelayFrame
	call ClearSprites
	call ExitMenu
	xor a
	ldh [hBGMapMode], a
	call BillsPC_LoadScreen
	ld a, 1
	ldh [hBGMapMode], a
	ret

; Palettes

BillsPC_GetThemePals:
	call GetBoxTheme
	; fallthrough
BillsPC_GetThemePals_a:
; Loads the palettes for theme a, and the palettes that are always the same.
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, BillsPC_ThemePals
	add hl, de

	; Themes have no effect in monochrome mode.
	push hl
	ld de, .MonochromePassword
	ld hl, wMomsName
	ld c, 4
	call CompareBytes
	pop hl
	jr nz, .got_pals
	ld hl, .MonochromePals
.got_pals
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a

	; BG 0 has the background color as color 0 and 2, and the text color as 1 and 3.
	ld de, wBGPals1
	call .CopyTwoColors
	call .CopyTwoColors

	; BG 1 has the background, border and window colors.
	ld bc, 1 * PAL_COLOR_SIZE
	push hl
	call CopyBytes
	pop hl
	ld bc, 2 * PAL_COLOR_SIZE
	add hl, bc
	call CopyBytes_2Colors
	ld a, LOW(PALRGB_WHITE)
	ld [de], a
	inc de
	ld a, HIGH(PALRGB_WHITE)
	ld [de], a

	ld hl, .OBPals
	ld de, wOBPals1
	ld bc, 6 palettes
	call CopyBytes
	pop af
	ldh [rSVBK], a
	ret

.CopyTwoColors:
	push hl
	call CopyBytes_2Colors
	pop hl
	ret

.MonochromePassword:
	db "MONO"

.MonochromePals:
	RGB 11,11,11, 31,31,31, 00,00,00, 21,21,21

.OBPals:
	RGB 31,31,31, 31,19,10, 31,07,01, 00,00,00 ; PAL_PC_ITEM
	RGB 31,31,31, 31,31,31, 00,00,00, 00,00,00 ; PAL_PC_CURSOR_1
	RGB 31,31,31, 31,31,31, 00,00,00, 00,00,00 ; PAL_PC_CURSOR_2
	RGB 31,31,31, 31,31,31, 00,00,00, 00,00,00 ; PAL_PC_HELD_ICON
	RGB 31,31,31, 31,31,31, 07,19,07, 00,00,00 ; PAL_PC_BAG
	RGB 31,31,31, 31,31,31, 00,00,00, 00,00,00 ; PAL_PC_QUICK_ICON

CopyBytes_2Colors:
	ld bc, 2 * PAL_COLOR_SIZE
	jp CopyBytes

BillsPC_RefreshTheme:
	call BillsPC_GetThemePals
	; fallthrough
BillsPC_SetPals:
; Applies all palettes, including those of the first row of icons. The rest of the
; rows are always up to date. Preserves bc, de and hl.
	push hl
	push de
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a

	ld de, wBillsPC_PalList
	ld hl, wBGPals1 palette 2
	ld c, 6
.loop
	ld a, LOW(PALRGB_WHITE)
	ld [hli], a
	ld a, HIGH(PALRGB_WHITE)
	ld [hli], a
	ld b, 2 * PAL_COLOR_SIZE
.color_loop
	ld a, [de]
	inc de
	ld [hli], a
	dec b
	jr nz, .color_loop
	xor a
	ld [hli], a
	ld [hli], a
	dec c
	jr nz, .loop

	; The symbols that use BG 3 are on the main background.
	ld hl, wBGPals1
	ld de, wBGPals1 palette 3
	ld a, [hli]
	ld [de], a
	inc de
	ld a, [hl]
	ld [de], a

	ld hl, wBillsPC_HeldPal
	ld de, wOBPals1 palette PAL_PC_HELD_ICON + PAL_COLOR_SIZE
	call CopyBytes_2Colors
	ld de, wOBPals1 palette PAL_PC_QUICK_ICON + PAL_COLOR_SIZE
	call CopyBytes_2Colors

	ld a, [wBillsPC_CursorMode]
	add a
	add a
	ld c, a
	ld b, 0
	ld hl, .CursorColors
	add hl, bc
	ld de, wOBPals1 palette PAL_PC_CURSOR_1 + 2 * PAL_COLOR_SIZE
	ld bc, PAL_COLOR_SIZE
	call CopyBytes
	ld de, wOBPals1 palette PAL_PC_CURSOR_2 + 2 * PAL_COLOR_SIZE
	ld bc, PAL_COLOR_SIZE
	call CopyBytes

	pop af
	ldh [rSVBK], a
	call SetPalettes
	pop bc
	pop de
	pop hl
	ret

.CursorColors:
	; PC_MENU_MODE
	RGB 31,20,20
	RGB 31,10,06
	; PC_SWAP_MODE
	RGB 20,20,31
	RGB 06,10,31
	; PC_ITEM_MODE
	RGB 20,28,20
	RGB 06,26,10

BillsPC_LCDCode:
; Copied to wBillsPC_LCDCode. These run at the end of each line. Palettes can only be
; written until the next line starts.
	; This one waits for the last line of a row of icons.
	push af
	ldh a, [rSTAT]
	bit 2, a ; LYC == LY
	jr z, .not_yet
	push hl
	push bc
	ld c, LOW(rBGPD)
	ld hl, wBillsPC_CurMonPals + 1 * 2 * PAL_COLOR_SIZE
x = 5
rept 3
	ld a, 1 << rBGPI_AUTO_INCREMENT | x * 8 + PAL_COLOR_SIZE
	ldh [rBGPI], a
rept 2 * PAL_COLOR_SIZE
	ld a, [hli]
	ldh [c], a
endr
x = x + 1
endr
	ld a, LOW(wBillsPC_LCDCode + (.Second - BillsPC_LCDCode))
	ldh [hLCDInterruptFunction + 1], a
	ld a, HIGH(wBillsPC_LCDCode + (.Second - BillsPC_LCDCode))
	ldh [hLCDInterruptFunction + 2], a
	pop bc
	pop hl
.not_yet
	pop af
	reti

.Second:
	push af
	push hl
	push bc
	ld c, LOW(rBGPD)
	ld hl, wBillsPC_CurPartyPals
x = 2
rept 3
	ld a, 1 << rBGPI_AUTO_INCREMENT | x * 8 + PAL_COLOR_SIZE
	ldh [rBGPI], a
rept 2 * PAL_COLOR_SIZE
	ld a, [hli]
	ldh [c], a
endr
x = x + 1
endr

	; Get the next line to do this at.
	push de
	ldh a, [rLYC]
	cp 135
	jr nz, .next_row
	sub 16 * 5
.next_row
	add 16
	ldh [rLYC], a

	; Copy the palettes to write by then. The first row comes after the last one.
	sub 71 - 16
	cp 16 * 5
	jr c, .got_row
	xor a
.got_row
	; a is the row * 16, so multiply it by 1.5
	rrca
	ld c, a
	add a
	add c
	ld c, a
	ld b, 0
	ld hl, wBillsPC_PalList
	add hl, bc
	ld de, wBillsPC_CurPals
	ld c, (2 + 4) * 2 * PAL_COLOR_SIZE
	call CopyBytes
	ld a, LOW(wBillsPC_LCDCode + (.Third - BillsPC_LCDCode))
	ldh [hLCDInterruptFunction + 1], a
	ld a, HIGH(wBillsPC_LCDCode + (.Third - BillsPC_LCDCode))
	ldh [hLCDInterruptFunction + 2], a

	; That took longer than a line. Make sure that the next interrupt isn't late.
	ldh a, [rIF]
	res LCD_STAT, a
	ldh [rIF], a
	pop de
	pop bc
	pop hl
	pop af
	reti

.Third:
	; Color 0 of BG 3 is the main background at the top, but white in the party.
	push af
	push hl
	ldh a, [rSVBK]
	push af
	ld a, BANK(wBGPals1)
	ldh [rSVBK], a
	ldh a, [rLY]
	cp 135
	ld hl, wBGPals1 palette 3
	jr nc, .got_color
	ld hl, wBGPals1 palette 4
.got_color
	ld a, 1 << rBGPI_AUTO_INCREMENT | 3 * 8
	ldh [rBGPI], a
	ld a, [hli]
	ldh [rBGPD], a
	ld a, [hl]
	ldh [rBGPD], a
	pop af
	ldh [rSVBK], a
	ld a, LOW(wBillsPC_LCDCode)
	ldh [hLCDInterruptFunction + 1], a
	ld a, HIGH(wBillsPC_LCDCode)
	ldh [hLCDInterruptFunction + 2], a
	pop hl
	pop af
	reti
.End:
	assert .End - BillsPC_LCDCode == BILLS_PC_LCD_CODE_LENGTH

; Graphics

BillsPC_ApplyTilemap::
; Replaces ApplyTilemap while this screen is open.
	ld a, 1
	ldh [hBGMapMode], a
	; fallthrough
BillsPC_CopyTilemap:
; Updates the whole tilemap and attribute map in a single frame.
	call BillsPC_PadTilemap
	jr BillsPC_FinishCopyTilemap

BillsPC_CopyTilemapAndSetPals:
; Also applies the palettes in the same frame.
	call BillsPC_PadTilemap
	ldh a, [rLY]
	cp $60
	jr c, .enough_time
	cp LY_VBLANK
	call c, DelayFrame
.enough_time
	ld hl, wBillsPC_NextPokepicPal
	ld de, wBillsPC_PokepicPal
	call CopyBytes_2Colors
	call BillsPC_SetPals
	call BillsPC_UpdateSprites
	; fallthrough
BillsPC_FinishCopyTilemap:
	ldh a, [hVBlank]
	push af
	ld a, 7
	ldh [hVBlank], a
	call DelayFrame
	pop af
	ldh [hVBlank], a
	ret

BillsPC_PadTilemap:
; Copies the tilemap and attribute map to buffers that are as wide as the BG map.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wScratchTileMap)
	ldh [rSVBK], a
	hlcoord 0, 0
	ld de, wScratchTileMap
	call .Copy
	hlcoord 0, 0, wAttrMap
	ld de, wScratchAttrMap
	call .Copy
	pop af
	ldh [rSVBK], a
	ret

.Copy:
	ld a, SCREEN_HEIGHT
.row
	push af
	ld bc, SCREEN_WIDTH
	call CopyBytes
	ld a, e
	add BG_MAP_WIDTH - SCREEN_WIDTH
	ld e, a
	jr nc, .no_carry
	inc d
.no_carry
	pop af
	dec a
	jr nz, .row
	ret

BillsPC_VBlank::
; Called from VBlank7.
	call UpdateCGBPals
	ldh a, [rSVBK]
	push af
	ldh a, [rVBK]
	push af
	ld a, BANK(wScratchTileMap)
	ldh [rSVBK], a
	xor a
	ldh [rVBK], a
	ld a, HIGH(wScratchTileMap)
	call .Copy
	ld a, 1
	ldh [rVBK], a
	ld a, HIGH(wScratchAttrMap)
	call .Copy
	pop af
	ldh [rVBK], a
	pop af
	ldh [rSVBK], a
	ret

.Copy:
	assert LOW(wScratchTileMap) == 0 && LOW(wScratchAttrMap) == 0
	ldh [rHDMA1], a
	xor a
	ldh [rHDMA2], a
	ldh [rHDMA4], a
	ldh a, [hBGMapAddress + 1]
	ldh [rHDMA3], a
	ld a, SCREEN_HEIGHT * BG_MAP_WIDTH / $10 - 1
	ldh [rHDMA5], a
	ret

BillsPC_LoadTiles:
; Loads c tiles from b:de to hl, in VRAM bank [wBillsPC_TileBank]. This is quick, and
; doesn't get in the way of changing palettes.
.loop
	push bc
	push hl
	push de
	ld a, c
	cp 4
	jr c, .got_count
	ld a, 4
.got_count
	push af
	ld h, d
	ld l, e
	ld de, wBillsPC_TileBuffer
	swap a
	ld c, a
	ld a, b
	ld b, 0
	call FarCopyBytes
	pop af
	pop hl ; source
	ld bc, 4 tiles
	add hl, bc
	ld d, h
	ld e, l
	pop hl
	call BillsPC_SendTileBuffer
	ld bc, 4 tiles
	add hl, bc
	pop bc
	ld a, c
	sub 4
	ld c, a
	ret c
	jr nz, .loop
	ret

BillsPC_BlankTiles:
; Clears a * 4 tiles from hl.
	push af
	push hl
	ld hl, wBillsPC_TileBuffer
	ld bc, 4 tiles
	xor a
	call ByteFill
	pop hl
	pop af
.loop
	push af
	ld a, 4
	call BillsPC_SendTileBuffer
	ld bc, 4 tiles
	add hl, bc
	pop af
	dec a
	jr nz, .loop
	ret

BillsPC_SendTileBuffer:
; Copies a tiles (up to 4) from wBillsPC_TileBuffer to hl. Preserves de and hl.
	dec a
	ld b, a
	ld c, LOW(rSTAT)
.wait_for_line
	; Stay clear of the lines where palettes change.
	ldh a, [rLY]
	cp 71 - 3
	jr c, .got_line
	cp 135 + 5
	jr nc, .wait_for_line
	sub 71 - 3
	and $f
	cp 7
	jr c, .wait_for_line
.got_line
	di
	ld a, [wBillsPC_TileBank]
	ldh [rVBK], a
	ld a, HIGH(wBillsPC_TileBuffer)
	ldh [rHDMA1], a
	ld a, LOW(wBillsPC_TileBuffer)
	ldh [rHDMA2], a
	ld a, h
	ldh [rHDMA3], a
	ld a, l
	ldh [rHDMA4], a
	; Wait for the beginning of hblank.
.wait_no_hblank
	ldh a, [c]
	and %11
	jr z, .wait_no_hblank
.wait_hblank
	ldh a, [c]
	and %11
	jr nz, .wait_hblank
	ld a, b
	ldh [rHDMA5], a
	xor a
	ldh [rVBK], a
	; Interrupts for hblank do nothing on these lines, so skip those.
	ldh a, [rIF]
	res LCD_STAT, a
	ldh [rIF], a
	ei
	ret

BillsPC_BlankCursorItemName:
	ld hl, vTiles5 tile BILLS_PC_CURSOR_ITEM_NAME_TILE
	jr BillsPC_BlankItemName_hl

BillsPC_BlankItemName:
	ld hl, vTiles5 tile BILLS_PC_ITEM_NAME_TILE
	; fallthrough
BillsPC_BlankItemName_hl:
	push hl
	ld hl, wBillsPC_ItemVWF
	ld bc, BILLS_PC_ITEM_NAME_TILES tiles
	xor a
	call ByteFill
	pop hl
	jr BillsPC_LoadItemName_hl

BillsPC_LoadCursorItemName:
	ld hl, vTiles5 tile BILLS_PC_CURSOR_ITEM_NAME_TILE
	jr BillsPC_LoadItemName_hl

BillsPC_LoadItemName:
	ld hl, vTiles5 tile BILLS_PC_ITEM_NAME_TILE
	; fallthrough
BillsPC_LoadItemName_hl:
	ld de, wBillsPC_ItemVWF
	ld c, BILLS_PC_ITEM_NAME_TILES
	jp BillsPC_LoadTiles

BillsPC_RenderItemName:
; Draws the name of item a to wBillsPC_ItemVWF, using only as much space as each
; character needs. Otherwise, it wouldn't fit on the screen.
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	ld hl, wBillsPC_ItemVWF
	ld bc, (BILLS_PC_ITEM_NAME_TILES + 1) tiles
	xor a
	call ByteFill
	ld de, wStringBuffer1
	ld b, 0 ; x position
.loop
	ld a, [de]
	inc de
	cp "@"
	ret z
	cp "#"
	jr z, .poke
	call .PlaceChar
	jr .loop

.poke
	push de
	ld de, .Poke
.poke_loop
	ld a, [de]
	inc de
	cp "@"
	jr z, .poke_done
	call .PlaceChar
	jr .poke_loop
.poke_done
	pop de
	jr .loop

.Poke:
	db "Poké@"

.PlaceChar:
; Draws character a at x position b, and advances b.
	sub $80
	jp c, .space
	push de
	push bc
	; Copy the character from the font.
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	ld bc, Font
	add hl, bc
	ld de, wBillsPC_TileBuffer
	ld bc, LEN_1BPP_TILE
	ld a, BANK(Font)
	call FarCopyBytes

	; Combine all lines to see which columns are used.
	ld hl, wBillsPC_TileBuffer
	lb bc, 0, LEN_1BPP_TILE
.combine
	ld a, [hli]
	or b
	ld b, a
	dec c
	jr nz, .combine
	and a
	jr z, .empty

	; Skip empty columns on the left.
	ld e, 0
.left_loop
	add a
	jr c, .got_left
	inc e
	jr .left_loop
.got_left
	; Get the width, plus one to separate it from the next character.
	ld a, b
	ld d, 9
.right_loop
	rrca
	jr c, .got_right
	dec d
	jr .right_loop
.got_right
	ld a, d
	sub e
	ld d, a
	pop bc

	; Don't go past the end.
	ld a, b
	cp BILLS_PC_ITEM_NAME_TILES * 8
	jr nc, .done
	push bc
	push de
	; hl = wBillsPC_ItemVWF + x / 8 * 16
	and ~%111
	add a
	ld l, a
	ld h, 0
	jr nc, .no_carry
	inc h
.no_carry
	ld a, b
	and %111
	ld d, a
	ld bc, wBillsPC_ItemVWF
	add hl, bc
	; d = how far to shift right, e = how far to shift left
	ld bc, wBillsPC_TileBuffer
.line_loop
	ld a, [bc]
	inc bc
	push bc
	push de
	inc e
	jr .left_shift
.left_shift_loop
	add a
.left_shift
	dec e
	jr nz, .left_shift_loop
	ld c, 0
	inc d
	jr .right_shift
.right_shift_loop
	srl a
	rr c
.right_shift
	dec d
	jr nz, .right_shift_loop
	; Both planes are the same, to use color 3.
	ld b, a
	or [hl]
	ld [hli], a
	ld a, b
	or [hl]
	ld [hl], a
	ld de, $10 - 1
	add hl, de
	ld a, c
	or [hl]
	ld [hli], a
	ld a, c
	or [hl]
	ld [hl], a
	ld de, -$10 + 1
	add hl, de
	pop de
	pop bc
	ld a, c
	cp LOW(wBillsPC_TileBuffer + LEN_1BPP_TILE)
	jr nz, .line_loop
	pop de
	pop bc
	ld a, b
	add d
	ld b, a
.done
	pop de
	ret

.empty
	pop bc
	pop de
.space
	ld a, b
	add 3
	ld b, a
	ret

; Icons

BillsPC_GetIconEntry:
; Points hl to the icon index of box b, slot c. Preserves bc and de.
	push de
	ld hl, wBillsPC_HeldIcon
	ld a, b
	inc a
	jr z, .got_list
	ld hl, wBillsPC_PartyList - 2
	dec a
	jr z, .got_list
	ld hl, wBillsPC_BoxList - 2
.got_list
	ld e, c
	ld d, 0
	add hl, de
	add hl, de
	pop de
	ret

BillsPC_GetIconPal:
; Points hl to the middle colors for the icon in box b, slot c. Preserves bc and de.
	push de
	ld a, b
	inc a
	jr z, .not_in_slot
	dec a
	ld a, c
	ld c, 2
	ld hl, wBillsPC_PartyPals3
	jr z, .got_list
	ld c, 4
	ld hl, wBillsPC_MonPals1
.got_list
	push af
	dec a
	ld de, (2 + 4) * 2 * PAL_COLOR_SIZE
.row_loop
	sub c
	jr c, .got_row
	add hl, de
	jr .row_loop
.got_row
	add c
	call .AddOffset
	pop af
	ld c, a
	pop de
	ret

.not_in_slot
	ld a, c
	ld hl, wBillsPC_HeldPal
	call .AddOffset
	pop de
	ret

.AddOffset:
	add a
	add a
	ld e, a
	ld d, 0
	add hl, de
	ret

BillsPC_GetIconTiles:
; Points hl to the tiles for the icon in box b, slot c. Preserves bc and de.
	push bc
	ld a, b
	inc a
	jr z, .not_in_slot
	dec a
	ld hl, vTiles4 tile $00 - 4 tiles
	jr z, .got_tiles
	ld hl, vTiles4 tile $18 - 4 tiles
.got_tiles
	ld a, c
	ld bc, 4 tiles
	call AddNTimes
	pop bc
	ret

.not_in_slot
	ld hl, vTiles3 tile BILLS_PC_HELD_ICON_TILE
	dec c
	pop bc
	ret nz
	ld hl, vTiles3 tile BILLS_PC_QUICK_ICON_TILE
	ret

BillsPC_LoadIcon:
; Loads the tiles for the icon in box b, slot c. Preserves bc and de.
	push de
	push bc
	call BillsPC_GetIconTiles
	push hl
	call BillsPC_GetIconEntry
	ld a, [hli]
	ld b, [hl]
	ld c, a
	res 7, b
	ld a, BANK(IconPointers)
	ld hl, IconPointers
	call LoadDoubleIndirectPointer
	ld d, h
	ld e, l
	pop hl
	ld c, 4
	call BillsPC_LoadTiles
	pop bc
	pop de
	ret

BillsPC_GetBufferMonIndex:
; Returns the index of wBufferMon in hl, taking its form into account.
	ld a, [wBufferMonSpecies]
	call GetPokemonIndexFromID
	ld a, l
	cp LOW(TAUROS_P)
	ret nz
	ld a, h
	cp HIGH(TAUROS_P)
	ret nz
	ld a, [wBufferMonCaughtTime]
	and CAUGHT_FORM_1_MASK
	jr nz, .fire
	ld a, [wBufferMonCaughtTime]
	and CAUGHT_FORM_2_MASK
	ret z
	ld hl, TAUROS_P_WATER
	ret
.fire
	ld hl, TAUROS_P_FIRE
	ret

SetIcon:
; Loads the icon for wBufferMon to box b, slot c. Preserves bc and de.
	push de
	push bc
	ld hl, 0
	ld a, [wBufferMonAltSpecies]
	cp EGG
	call nz, BillsPC_GetBufferMonIndex
	push hl
	set 7, h
	ld d, h
	ld e, l
	call BillsPC_GetIconEntry
	ld a, e
	ld [hli], a
	ld [hl], d
	pop hl

	; Get its color.
	ld a, h
	or l
	ld de, MonMenuIconPals
	jr nz, .not_egg
	ld de, MonMenuIconPals - ($100 - EGG)
.not_egg
	add hl, de
	ld a, BANK(MonMenuIconPals)
	call GetFarByte
	ld d, a
	ld a, [wBufferMonCaughtTime]
	and CAUGHT_SHINY_MASK
	ld a, d
	jr nz, .shiny
	swap a
.shiny
	and $f
	ld hl, PartyMenuOBPals + PAL_COLOR_SIZE
	push bc
	ld bc, 1 palettes
	call AddNTimes
	pop bc
	push hl
	call BillsPC_GetIconPal
	ld d, h
	ld e, l
	pop hl
	ld bc, 2 * PAL_COLOR_SIZE
	ld a, BANK(PartyMenuOBPals)
	call FarCopyBytes
	pop bc
	pop de
	jp BillsPC_LoadIcon

BillsPC_PrintBoxName:
	hlcoord 9, 5
	ld bc, BOX_NAME_LENGTH
	ld a, " "
	call ByteFill
	call GetCurBoxName

	; Center the name.
	ld hl, wStringBuffer1
	ld b, 1
.loop
	ld a, [hli]
	inc b
	cp "@"
	jr nz, .loop
	srl b
	ld a, (BOX_NAME_LENGTH + 1) / 2
	sub b
	ld c, a
	ld b, 0
	hlcoord 9, 5
	add hl, bc
	ld de, wStringBuffer1
	jp PlaceString

SetPartyIcons:
	ld b, 0
	ld d, PARTY_LENGTH
	jr SetIcons

SetBoxIconsAndName:
	call BillsPC_PrintBoxName
	; fallthrough
SetBoxIcons:
	ld a, [wCurBox]
	inc a
	ld b, a
	ld d, MONS_PER_BOX
	; fallthrough
SetIcons:
; Loads icons for d slots of box b.
	ld c, 1
	push bc
	call BillsPC_GetIconEntry
	ld c, d
	sla c
	ld b, 0
	xor a
	call ByteFill
	pop bc
	push bc
	call BillsPC_GetIconTiles
	ld a, d
	call BillsPC_BlankTiles
	pop bc
.loop
	; Don't show the mon that the cursor is holding.
	ld a, [wBillsPC_CursorHeldBox]
	cp b
	jr nz, .not_held
	ld a, [wBillsPC_CursorHeldSlot]
	cp c
	jr z, .next
.not_held
	call GetStorageBoxMon
	call nz, SetIcon
.next
	inc c
	dec d
	jr nz, .loop
	ret

MoveIcon:
; Moves the icon from slot bc to slot de. If that is -1, only removes it.
	ld a, d
	and e
	inc a
	jr z, .remove

	push bc
	push de
	call BillsPC_GetIconEntry
	push hl
	call BillsPC_GetIconPal
	push hl
	ld b, d
	ld c, e
	call BillsPC_GetIconPal
	ld d, h
	ld e, l
	pop hl
	push bc
	call CopyBytes_2Colors
	pop bc
	call BillsPC_GetIconEntry
	ld d, h
	ld e, l
	pop hl
	ld a, [hli]
	ld [de], a
	inc de
	ld a, [hl]
	ld [de], a

	; Make sure that the palette is ready before the icon appears.
	call BillsPC_SetPals
	pop bc
	ld a, b
	inc a
	jr z, .sprite
	call DelayFrame
	call BillsPC_LoadIcon
	jr .loaded
.sprite
	call BillsPC_LoadIcon
	call BillsPC_UpdateSprites
	call DelayFrame
.loaded
	pop bc

.remove
	call BillsPC_GetIconEntry
	xor a
	ld [hli], a
	ld [hl], a
	ld a, b
	inc a
	ret z ; no need to clear the tiles of sprites
	call BillsPC_GetIconTiles
	ld a, 1
	jp BillsPC_BlankTiles

; Sprites

BillsPC_HideCursorAndMode:
; These stay hidden until BillsPC_UpdateSprites. Hide them before showing something
; that they would be on top of.
	call BillsPC_HideCursor
	; fallthrough
BillsPC_HideMode:
	ld hl, wVirtualOAMSprite08
	ld bc, 5 * SPRITEOAMSTRUCT_LENGTH
	xor a
	jp ByteFill

BillsPC_HideCursor:
	ld hl, wVirtualOAM
	ld bc, 8 * SPRITEOAMSTRUCT_LENGTH
	xor a
	jp ByteFill

BillsPC_UpdateSprites:
; Draws all sprites, and advances animations by one frame. Preserves bc, de, hl.
	push hl
	push de
	push bc
	; Wait if there isn't enough time left before vblank.
	ldh a, [rLY]
	cp LY_VBLANK
	jr nc, .enough_time
	cp LY_VBLANK - 16
	call nc, DelayFrame
.enough_time
	ld hl, wVirtualOAM
	ld bc, BILLS_PC_NUM_SPRITES * SPRITEOAMSTRUCT_LENGTH
	xor a
	call ByteFill
	call .DrawCursor
	call .DrawMode
	call .DrawQuickAnim
	call .DrawBag
	call .DrawItemIcons
	ld a, [wBillsPC_QuickFrames]
	and a
	call z, BillsPC_FinishQuickAnim
	pop bc
	pop de
	pop hl
	ret

.DrawCursor:
	call BillsPC_GetCursorSlot
	call BillsPC_GetSlotCoords
	ld b, e
	ld c, d
	ld hl, wBillsPC_CursorAnimFlag
	ld a, [hl]
	and a ; PCANIM_STATIC
	jr z, .got_cursor_coords
	cp PCANIM_PICKUP
	jr c, .not_picking_up
	; BillsPC_CursorPick1 and BillsPC_CursorPick2 change the flag in this case.
	sub PCANIM_PICKUP - 1
	add b
	ld b, a
	jr .got_cursor_coords

.not_picking_up
	cp PCANIM_ANIMATE / 2 + 1
	jr c, .top_position
	inc b
	inc b
.top_position
	dec [hl]
	jr nz, .got_cursor_coords
	ld [hl], PCANIM_ANIMATE

.got_cursor_coords
	xor a
	ld [wBillsPC_TileOffset], a
	ld hl, wVirtualOAM
	ld de, .CursorSprites
	call .DrawSprites
	ld a, [wBillsPC_CursorItemIcon]
	and a
	ld de, .CursorItemSprite
	jr nz, .DrawSpritesWithOffset
	ld a, [wBillsPC_HeldIcon + 1]
	and a
	ret z
	xor a
	ld de, .HeldIconSprites
	jr .DrawSpritesWithOffset

.DrawMode:
	ld hl, wVirtualOAMSprite08
	ld de, .ModeSprites
	lb bc, 17 * 8 + 16, 1 * 8 + 8
	xor a
	call .DrawSpritesWithOffset
	ld a, [wBillsPC_CursorMode]
	ld d, a
	add a
	add d
	ld de, .ModeNameSprites
	; fallthrough
.DrawSpritesWithOffset:
	ld [wBillsPC_TileOffset], a
	; fallthrough
.DrawSprites:
; Draws the sprites in de to hl, at y = b, x = c. Adds wBillsPC_TileOffset to tiles.
	ld a, [de]
	inc de
.sprite_loop
	push af
	ld a, [de]
	inc de
	add b
	ld [hli], a
	ld a, [de]
	inc de
	add c
	ld [hli], a
	push bc
	ld a, [wBillsPC_TileOffset]
	ld b, a
	ld a, [de]
	inc de
	add b
	pop bc
	ld [hli], a
	ld a, [de]
	inc de
	ld [hli], a
	pop af
	dec a
	jr nz, .sprite_loop
	ret

.DrawBag:
	call BillsPC_CheckBagDisplay
	ret nz
	ld hl, wVirtualOAMSprite17
	ld de, .BagSprites
	lb bc, 9 * 8 + 16, 5 * 8 + 8
	ld a, [wPlayerGender]
	and 1 << PLAYERGENDER_FEMALE_F
	add a
	add a
	jr .DrawSpritesWithOffset

.DrawItemIcons:
	ld a, [wBillsPC_HoverItemIcon]
	and a
	ld hl, wVirtualOAMSprite21
	ld de, .ItemSprite
	lb bc, 3 * 8 + 16, 8 * 8 + 8
	call nz, .DrawSpritesWithOffset
	ld a, [wBillsPC_CursorItemIcon]
	and a
	ret z
	xor a
	ld hl, wVirtualOAMSprite22
	ld de, .HoldingItemSprite
	lb bc, 2 * 8 + 16, 8 * 8 + 8
	jr .DrawSpritesWithOffset

.DrawQuickAnim:
; The position is the destination + the distance to it * frames left / 8.
	ld hl, wBillsPC_QuickFrames
	ld a, [hl]
	and a
	ret z
	dec [hl]
	ld a, [wBillsPC_QuickFromY]
	ld d, a
	ld a, [wBillsPC_QuickToY]
	ld e, a
	call .GetQuickPosition
	ld b, a
	ld a, [wBillsPC_QuickFromX]
	ld d, a
	ld a, [wBillsPC_QuickToX]
	ld e, a
	push bc
	call .GetQuickPosition
	pop bc
	ld c, a
	ld hl, wVirtualOAMSprite13
	ld a, [wBillsPC_QuickItemIcon]
	and a
	ld de, .ItemSprite
	jp nz, .DrawSpritesWithOffset
	ld a, [wBillsPC_QuickIcon + 1]
	and a
	ret z
	xor a
	ld de, .QuickIconSprites
	jp .DrawSpritesWithOffset

.GetQuickPosition:
	ld a, d
	sub e
	ld c, a
	sbc a
	ld b, a
	ld hl, 0
	ld a, [wBillsPC_QuickFrames]
	and a
	jr z, .got_distance
.multiply
	add hl, bc
	dec a
	jr nz, .multiply
.got_distance
	ld a, l
rept 3
	sra h
	rra
endr
	add e
	ret

pc_sprite: MACRO ; y, x, tile, attributes
	db \1, \2, \3, (\4) | VRAM_BANK_1
ENDM

.CursorSprites:
	db 4
	pc_sprite -18, 0, BILLS_PC_CURSOR_TILE + 0, PAL_PC_CURSOR_1
	pc_sprite -18, 8, BILLS_PC_CURSOR_TILE + 0, PAL_PC_CURSOR_2 | X_FLIP
	pc_sprite -10, 0, BILLS_PC_CURSOR_TILE + 1, PAL_PC_CURSOR_1
	pc_sprite -10, 8, BILLS_PC_CURSOR_TILE + 1, PAL_PC_CURSOR_2 | X_FLIP

.HeldIconSprites:
	db 4
	pc_sprite -8, 0, BILLS_PC_HELD_ICON_TILE + 0, PAL_PC_HELD_ICON
	pc_sprite -8, 8, BILLS_PC_HELD_ICON_TILE + 1, PAL_PC_HELD_ICON
	pc_sprite 0, 0, BILLS_PC_HELD_ICON_TILE + 2, PAL_PC_HELD_ICON
	pc_sprite 0, 8, BILLS_PC_HELD_ICON_TILE + 3, PAL_PC_HELD_ICON

.CursorItemSprite:
	db 1
	pc_sprite -2, 4, 0, PAL_PC_ITEM

.ItemSprite:
	db 1
	pc_sprite 0, 0, 0, PAL_PC_ITEM

.HoldingItemSprite:
	db 1
	pc_sprite 0, 0, BILLS_PC_CURSOR_TILE + 2, PAL_PC_CURSOR_2

.ModeSprites:
	db 2
	pc_sprite 0, 0, BILLS_PC_MODE_TILE + 0, PAL_PC_CURSOR_2
	pc_sprite 0, 8, BILLS_PC_MODE_TILE + 1, PAL_PC_CURSOR_2

.ModeNameSprites:
	db 3
	pc_sprite 0, 16, BILLS_PC_MODE_TILE + 2, PAL_PC_CURSOR_2
	pc_sprite 0, 24, BILLS_PC_MODE_TILE + 3, PAL_PC_CURSOR_2
	pc_sprite 0, 32, BILLS_PC_MODE_TILE + 4, PAL_PC_CURSOR_2

.QuickIconSprites:
	db 4
	pc_sprite 0, 0, BILLS_PC_QUICK_ICON_TILE + 0, PAL_PC_QUICK_ICON
	pc_sprite 0, 8, BILLS_PC_QUICK_ICON_TILE + 1, PAL_PC_QUICK_ICON
	pc_sprite 8, 0, BILLS_PC_QUICK_ICON_TILE + 2, PAL_PC_QUICK_ICON
	pc_sprite 8, 8, BILLS_PC_QUICK_ICON_TILE + 3, PAL_PC_QUICK_ICON

.BagSprites:
	db 4
	pc_sprite 0, 0, BILLS_PC_BAG_TILE + 0, PAL_PC_BAG
	pc_sprite 0, 8, BILLS_PC_BAG_TILE + 1, PAL_PC_BAG
	pc_sprite 8, 0, BILLS_PC_BAG_TILE + 2, PAL_PC_BAG
	pc_sprite 8, 8, BILLS_PC_BAG_TILE + 3, PAL_PC_BAG

BillsPC_CursorPick1:
; Plays the first half of the pickup animation, moving the cursor down.
	ld hl, wBillsPC_CursorAnimFlag
	ld a, [hl]
	cp PCANIM_ANIMATE / 2 + 1
	ld a, PCANIM_PICKUP + 1
	sbc 0
	ld [hl], a
.loop
	call BillsPC_UpdateSprites
	call DelayFrame
	ld a, [hl]
	cp PCANIM_PICKUP_NEXT
	ret z
	inc [hl]
	jr .loop

BillsPC_CursorPick2:
; Plays the second half, moving the cursor back up. The cursor starts bopping again
; afterwards, unless it's holding something.
	ld hl, wBillsPC_CursorAnimFlag
	jr .start
.loop
	call BillsPC_UpdateSprites
	call DelayFrame
.start
	dec [hl]
	ld a, [hl]
	cp PCANIM_PICKUP
	jr nc, .loop
	; This is now PCANIM_ANIMATE.
	ld a, [wBillsPC_CursorHeldSlot]
	and a
	ret z
	ld [hl], PCANIM_STATIC
	ret

BillsPC_PerformQuickAnim:
; Moves an icon from slot bc to slot de, and waits for it to get there.
	call BillsPC_PrepareQuickAnim
	; fallthrough
BillsPC_WaitQuickAnim:
	ld a, [wBillsPC_QuickFrames]
	and a
	ret z
	call BillsPC_UpdateSprites
	call DelayFrame
	jr BillsPC_WaitQuickAnim

BillsPC_PrepareQuickAnim:
; Starts moving an icon, or an item if one is held, from slot bc to slot de.
	call BillsPC_WaitQuickAnim
	push bc
	ld hl, wBillsPC_QuickFrom
	call .SetCoords
	push de
	ld b, d
	ld c, e
	ld hl, wBillsPC_QuickTo
	call .SetCoords
	pop de
	pop bc
	ld a, PCANIM_QUICKFRAMES
	ld [wBillsPC_QuickFrames], a
	call BillsPC_IsHoldingItem
	jr nz, .item
	lb de, -1, 1
	jp MoveIcon

.item
	inc b
	ld a, [wBillsPC_HoverItemIcon]
	jr nz, .got_item_icon
	ld hl, wBillsPC_CursorItemIcon
	ld a, [hl]
	ld [hl], 0
.got_item_icon
	ld [wBillsPC_QuickItemIcon], a
	jp BillsPC_UpdateSprites

.SetCoords:
; Writes slot bc and its coordinates to hl.
	push de
	ld a, b
	ld [hli], a
	ld a, c
	ld [hli], a
	call BillsPC_GetSlotCoords
	call BillsPC_IsHoldingItem
	jr z, .got_coords
	; Items are smaller, and held lower.
	ld a, 4
	add d
	ld d, a
	ld a, 4
	add e
	ld e, a
	ld a, b
	inc a
	jr nz, .got_coords
	inc e
	inc e
.got_coords
	ld a, d
	ld [hli], a
	ld [hl], e
	pop de
	ret

BillsPC_FinishQuickAnim:
; Places the moving icon in its destination, if that is on the screen.
	xor a
	ld [wBillsPC_QuickItemIcon], a
	ld a, [wBillsPC_QuickIcon + 1]
	and a
	ret z
	ld hl, wBillsPC_QuickTo
	ld a, [hli]
	ld e, [hl]
	ld d, a
	and a
	jr z, .on_screen
	ld a, [wCurBox]
	inc a
	cp d
	jr z, .on_screen
	lb de, -1, -1
.on_screen
	lb bc, -1, 1
	jp MoveIcon

BillsPC_GetSlotCoords:
; Returns the sprite coordinates of box b, slot c in d (x) and e (y).
; Preserves bc and hl.
	ld a, b
	inc a
	jr nz, .not_cursor

	; What the cursor holds is a bit above the slot.
	push bc
	call BillsPC_GetCursorSlot
	call BillsPC_GetSlotCoords
	pop bc
	ld a, e
	sub PCANIM_PICKUP_NEXT - PCANIM_PICKUP + 1
	ld e, a
	ret

.not_cursor
	push bc
	res 7, b
	ld a, b
	and a
	jr z, .party
	ld a, c
	and a
	jr z, .box_name

	; Anything in another box moves towards the name instead.
	ld a, [wCurBox]
	inc a
	cp b
	jr nz, .box_name
	lb de, 9 * 8, 9 * 8
	ld b, 4
	jr .got_first_slot

.box_name
	lb de, 13 * 8 + 4, 7 * 8
	pop bc
	ret

.party
	ld a, c
	inc a
	lb de, 6 * 8, 11 * 8 ; bag
	jr z, .done
	lb de, 2 * 8, 13 * 8
	ld b, 2
.got_first_slot
	; Each row has b slots.
	ld a, c
	dec a
.row_loop
	sub b
	jr c, .got_row
	ld c, a
	ld a, e
	add 16
	ld e, a
	ld a, c
	jr .row_loop
.got_row
	add b
	; Columns are 24 pixels apart.
	ld c, a
	add a
	add c
	add a
	add a
	add a
	add d
	ld d, a
.done
	pop bc
	ret

; Cursor

BillsPC_GetCursorHeldSlot:
; Returns the slot that the held mon or item is from in bc, or z if nothing is held.
	ld a, [wBillsPC_CursorHeldBox]
	ld b, a
	ld a, [wBillsPC_CursorHeldSlot]
	ld c, a
	and a
	ret

BillsPC_IsHoldingItem:
; Returns nz if the cursor is holding an item. Preserves bc, de, hl.
	ld a, [wBillsPC_CursorHeldBox]
	and 1 << 7
	ret

BillsPC_ClearHeldSlot:
	xor a
	ld [wBillsPC_CursorHeldBox], a
	ld [wBillsPC_CursorHeldSlot], a
	ret

BillsPC_GetCursorFromTo:
; Returns the slot of what is being held in de, and the slot of the cursor in bc.
	call BillsPC_GetCursorHeldSlot
	ld d, b
	ld e, c
	; fallthrough
BillsPC_GetCursorSlot:
; Returns the slot of the cursor in bc. Returns carry if it's on the box name.
; Preserves de and hl.
	ld a, [wCurBox]
	inc a
	ld b, a
	ld c, 0
	ld a, [wBillsPC_CursorPos]
	sub PCPOS_FIRST_ROW
	ret c

	push de
	ld d, a
	swap a
	and $f
	ld e, a ; row
	ld a, d
	and $f ; column
	cp 2
	jr c, .party
	; c = row * 4 + column - 1
	sla e
	add e
	add e
	dec a
	jr .got_slot

.party
	; c = row * 2 + column - 3, and the bag is where slot 0 would be
	ld b, 0
	add e
	add e
	sub 3
	jr nz, .got_slot
	dec a
.got_slot
	ld c, a
	pop de
	and a
	ret

BillsPC_IsCursorPosValid:
; Returns z if the cursor can be at position a.
	ld b, a
	cp $60
	jr nc, .invalid
	and $f
	cp 6
	jr nc, .invalid
	cp 2
	jr nc, .valid
	ld a, b
	cp $30
	jr nc, .valid
	cp PCPOS_BAG
	jr z, BillsPC_IsBagAvailable
.invalid
	or 1
	ret
.valid
	xor a
	ret

BillsPC_CheckBagDisplay:
; Returns z if the bag should be visible. Preserves bc, de, hl.
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_BAG
	ret z
	; fallthrough
BillsPC_IsBagAvailable:
; Returns z in item mode, or while holding an item.
	call BillsPC_IsHoldingItem
	jr z, .check_mode
	xor a
	ret
.check_mode
	ld a, [wBillsPC_CursorMode]
	cp PC_ITEM_MODE
	ret

BillsPC_LoadCursorMon:
; Loads the mon at the cursor to wBufferMon. Returns z if the slot is empty. Returns nz
; if the cursor isn't on a slot.
	call BillsPC_GetCursorSlot
	jr c, .not_slot
	ld a, c
	inc a
	jp nz, GetStorageBoxMon
.not_slot
	or 1
	ret

GetCursorMon:
; Displays the mon at the cursor. While holding a mon, that one stays on the screen.
	call BillsPC_GetCursorHeldSlot
	jr z, _GetCursorMon
	bit 7, b
	jr nz, _GetCursorMon
	call BillsPC_UpdateSprites
	; fallthrough
BillsPC_SetBoxArrows:
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_FIRST_ROW
	ld a, " "
	ld b, a
	jr nc, .got_arrows
	ld a, "◀"
	ld b, "▶"
.got_arrows
	hlcoord 8, 5
	ld [hl], a
	hlcoord 18, 5
	ld [hl], b
	ret

_GetCursorMon:
	; Move the cursor right away.
	call BillsPC_UpdateSprites
	xor a
	ldh [hBGMapMode], a
	call BillsPC_LoadCursorMon
	jr z, .no_mon
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_FIRST_ROW
	jr c, .no_mon
	cp PCPOS_BAG
	jr nz, .has_mon

.no_mon
	call BillsPC_BlankItemName
	call .ClearInfo
	jp .Finish

.has_mon
	; Load the pic to the bank that isn't on the screen.
	ld a, [wBufferMonAltSpecies]
	ld [wCurPartySpecies], a
	ld hl, wBufferMonDVs
	ld bc, wBufferMonCaughtTime
	predef GetUnownLetter
	farcall PrepareFrontpic
	ld a, [wAttrMap]
	xor VRAM_BANK_1
	and VRAM_BANK_1
	jr z, .got_bank
	ld a, 1
.got_bank
	ld [wBillsPC_TileBank], a
	ld a, BANK(sPaddedEnemyFrontPic)
	call OpenSRAM
	ld de, sPaddedEnemyFrontPic
	ld hl, vTiles2 tile $00
	lb bc, BANK(@), 7 * 7
	call BillsPC_LoadTiles
	call CloseSRAM
	ld a, 1
	ld [wBillsPC_TileBank], a

	; Item
	call .GetItem
	jr z, .no_item
	push af
	call BillsPC_RenderItemName
	pop af
	call BillsPC_GetItemIcon
	push af
	call BillsPC_LoadItemName
	pop af
	jr .got_item
.no_item
	push af
	call BillsPC_BlankItemName
	pop af
.got_item
	push af
	call .ClearInfo
	pop af
	ld [wBillsPC_HoverItemIcon], a

	; Pic
	hlcoord 0, 0
	ld b, 7
	xor a
.pic_row
	ld c, 7
	push hl
.pic_col
	ld [hli], a
	add 7
	dec c
	jr nz, .pic_col
	sub 7 * 7 - 1
	pop hl
	ld de, SCREEN_WIDTH
	add hl, de
	dec b
	jr nz, .pic_row
	ld a, [wAttrMap]
	xor VRAM_BANK_1
	hlcoord 0, 0, wAttrMap
	lb bc, 7, 7
	call FillBoxWithByte
	farcall BillsPC_GetPokepicPal

	hlcoord 8, 0
	ld de, wBufferMonNick
	call PlaceString
	ld a, [wBufferMonAltSpecies]
	cp EGG
	jr z, .Finish

	ld a, [wBufferMonSpecies]
	ld [wNamedObjectIndexBuffer], a
	call GetPokemonName
	hlcoord 8, 1
	ld a, "/"
	ld [hli], a
	ld de, wStringBuffer1
	call PlaceString

	ld a, [wBufferMonLevel]
	ld [wTempMonLevel], a
	hlcoord 0, 8
	call PrintLevel

	ld a, BOXMON
	ld [wMonType], a
	farcall GetGender
	jr c, .genderless
	ld a, "♂"
	jr nz, .got_gender
	ld a, "♀"
.got_gender
	hlcoord 4, 8
	ld [hl], a
.genderless
	hlcoord 5, 8
	ld a, [wBufferMonCaughtTime]
	and CAUGHT_SHINY_MASK
	jr z, .not_shiny
	ld [hl], BILLS_PC_SHINY_TILE
.not_shiny
	inc hl
	ld a, [wBufferMonPokerusStatus]
	and a
	jr z, .Finish
	ld [hl], "." ; cured
	and $f
	jr z, .Finish
	ld [hl], BILLS_PC_POKERUS_TILE
	; fallthrough

.Finish:
	call BillsPC_SetBoxArrows
	call BillsPC_CopyTilemapAndSetPals
	ld a, 1
	ldh [hBGMapMode], a
	ret

.GetItem:
; Returns the item of the mon in a, or z if there is none or the cursor is holding it.
	call BillsPC_GetCursorFromTo
	ld a, d
	xor 1 << 7
	cp b
	jr nz, .not_held
	ld a, e
	cp c
	ld a, 0
	ret z
.not_held
	ld a, [wBufferMonItem]
	and a
	ret

.ClearInfo:
	xor a
	ld [wBillsPC_HoverItemIcon], a
	hlcoord 7, 0
	lb bc, 2, 13
	call ClearBox
	hlcoord 0, 0
	lb bc, 9, 7
	jp ClearBox

BillsPC_GetItemIcon:
; Returns the tile for the icon of item a in a.
	call BillsPC_ItemIsMail
	ld a, BILLS_PC_MAIL_TILE
	ret c
	assert BILLS_PC_ITEM_TILE == BILLS_PC_MAIL_TILE + 1
	inc a
	ret

BillsPC_ItemIsMail:
; Returns carry if item a is Mail. Preserves bc, de, hl.
	push hl
	push de
	push bc
	ld d, a
	farcall ItemIsMail
	pop bc
	pop de
	pop hl
	ret

ManageBoxes:
	call BillsPC_UpdateSprites
	call DelayFrame
	call JoyTextDelay
.check_input
	ldh a, [hJoyPressed]
	rrca
	jr c, .pressed_a
	rrca
	jr c, .pressed_b
	rrca
	jr c, .pressed_select
	rrca
	jp c, .pressed_start
	rrca
	jp c, .pressed_right
	rrca
	jp c, .pressed_left
	rrca
	jp c, .pressed_up
	rrca
	jp c, .pressed_down
	jr ManageBoxes

.pressed_a
	call .SelectSlot
	jr ManageBoxes

.pressed_b
	ld a, [wBillsPC_CursorHeldSlot]
	and a
	jr z, .exit
	call BillsPC_AbortSelection
	jr ManageBoxes

.exit
	ld hl, .ContinueText
	call BillsPC_AskYesNo
	ret c
	jr ManageBoxes

.pressed_select
	; The bag could disappear, so don't allow this if the cursor is on it.
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_BAG
	jr z, ManageBoxes

	; While holding something, don't switch from or to item mode.
	ld a, [wBillsPC_CursorHeldSlot]
	and a
	ld a, [wBillsPC_CursorMode]
	jr z, .not_holding
	cp PC_ITEM_MODE
	jr z, ManageBoxes
	xor PC_MENU_MODE ^ PC_SWAP_MODE
	jr .set_mode
.not_holding
	inc a
	cp NUM_PC_MODES
	jr nz, .set_mode
	xor a ; PC_MENU_MODE
.set_mode
	ld [wBillsPC_CursorMode], a
	call BillsPC_SetPals
	jr ManageBoxes

.pressed_right
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_FIRST_ROW
	jr nc, .move_right
	ld a, [wCurBox]
	inc a
	cp NUM_BOXES
	jr c, .set_box
	xor a
	jr .set_box
.move_right
	inc a ; invalid columns are skipped below
	and ~$8
	jr .set_cursor_pos

.pressed_left
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_FIRST_ROW
	jr nc, .move_left
	ld a, [wCurBox]
	and a
	jr nz, .previous_box
	ld a, NUM_BOXES
.previous_box
	dec a
.set_box
	ld [wCurBox], a
	xor a
	ldh [hBGMapMode], a
	call BillsPC_PrintBoxName
	call BillsPC_GetThemePals
	call BillsPC_CopyTilemapAndSetPals
	call SetBoxIcons
	call BillsPC_SetPals
	ld a, 1
	ldh [hBGMapMode], a
	jp ManageBoxes

.move_left
	or $8
	dec a
	and ~$8
	jr .set_cursor_pos

.pressed_start
	; Go to the name of the box.
	ld a, [wBillsPC_CursorPos]
	and $f
	cp 2
	jr nc, .set_cursor_pos
	ld a, 2
	jr .set_cursor_pos

.pressed_up
	ld a, [wBillsPC_CursorPos]
	sub $10
	jr .set_cursor_pos

.pressed_down
	ld a, [wBillsPC_CursorPos]
	add $10
	; fallthrough
.set_cursor_pos
	ld [wBillsPC_CursorPos], a
	call BillsPC_IsCursorPosValid
	jp nz, .check_input ; keep moving in the same direction
	call GetCursorMon
	jp ManageBoxes

.SelectSlot:
	ld a, [wBillsPC_CursorHeldSlot]
	and a
	jp nz, BillsPC_PlaceHeldMon

	call BillsPC_LoadCursorMon
	ret z
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_FIRST_ROW
	ld hl, .BoxMenu
	jr c, .open_menu

	ld a, [wBillsPC_CursorMode]
	and a ; PC_MENU_MODE
	jr z, .mon_menu
	dec a ; PC_SWAP_MODE
	jr z, .switch

	; PC_ITEM_MODE
	ld a, [wBillsPC_CursorPos]
	cp PCPOS_BAG
	jr z, .move_item
	ld a, [wBufferMonItem]
	and a
	ret z
.move_item
	call PlayClickSFX
	jp BillsPC_MoveItem

.switch
	call PlayClickSFX
	jp BillsPC_Switch

.mon_menu
	ld a, [wBillsPC_CursorPos]
	and $f
	cp 2
	ld hl, .PartyMonMenu
	jr c, .open_menu
	call BillsPC_HideCursor
	ld hl, .StorageMonMenu
.open_menu
	call PlayClickSFX
	ld b, 1
	jp BillsPC_Menu

.ContinueText:
if DEF(_FRENCH)
	text "Continuer à gérer"
	line "la Boîte?"
	done
else
	text "Continue Box"
	line "operations?"
	done
endc

.StorageMonMenu:
	db MENU_BACKUP_TILES ; flags
	menu_coords 9, 4, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1
	dw .StorageMonMenuData
	db 1 ; default option

.StorageMonMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .StorageMonItems
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.PartyMonMenu:
	db MENU_BACKUP_TILES ; flags
	menu_coords 10, 4, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1
	dw .PartyMonMenuData
	db 1 ; default option

.PartyMonMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .PartyMonItems
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.BoxMenu:
	db MENU_BACKUP_TILES ; flags
	menu_coords 9, 8, SCREEN_WIDTH - 1, SCREEN_HEIGHT - 1
	dw .BoxMenuData
	db 1 ; default option

.BoxMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .BoxItems
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.StorageMonItems:
	db 6
	db BOXMENU_WITHDRAW
	db BOXMENU_STATS
	db BOXMENU_SWITCH
	db BOXMENU_ITEM
	db BOXMENU_RELEASE
	db BOXMENU_CANCEL
	db -1

.PartyMonItems:
	db 6
	db BOXMENU_DEPOSIT
	db BOXMENU_STATS
	db BOXMENU_SWITCH
	db BOXMENU_ITEM
	db BOXMENU_RELEASE
	db BOXMENU_CANCEL
	db -1

.BoxItems:
	db 4
	db BOXMENU_RENAME
	db BOXMENU_THEME
	db BOXMENU_RELEASEALL
	db BOXMENU_CANCEL
	db -1

BillsPC_MenuStrings:
; entries correspond to BOXMENU_* constants
if DEF(_FRENCH)
	db "Retour@"
	db "Retirer@"
	db "Stocker@"
	db "Stats@"
	db "Bouger@"
	db "Objet@"
	db "Libérer@"
	db "Renommer@"
	db "Thème@"
	db "Libérer@"
	db "Prendre@"
	db "Lire@"
	db "Bouger@"
	db "Sac@"
	db "Donner@"
else
	db "Cancel@"
	db "Withdraw@"
	db "Deposit@"
	db "Stats@"
	db "Switch@"
	db "Item@"
	db "Release@"
	db "Rename@"
	db "Theme@"
	db "Release@"
	db "Take@"
	db "Read@"
	db "Move@"
	db "Pack@"
	db "Give@"
endc

BillsPC_MenuJumptable:
; entries correspond to BOXMENU_* constants
	dw DoNothing_BillsPC
	dw BillsPC_Withdraw
	dw BillsPC_Deposit
	dw BillsPC_Stats
	dw BillsPC_Switch
	dw BillsPC_Item
	dw BillsPC_Release
	dw BillsPC_Rename
	dw BillsPC_Theme
	dw BillsPC_ReleaseAll
	dw BillsPC_TakeMail
	dw BillsPC_ReadMail
	dw BillsPC_MoveItem
	dw BillsPC_BagItem
	dw BillsPC_GiveItem

BillsPC_Menu:
; Opens the menu at hl, and runs what was selected after closing b windows.
	push bc
	call LoadMenuHeader
	xor a
	ld [wWhichIndexSet], a
	call DoNthMenu
	pop bc
	push af
.close_loop
	push bc
	call ExitMenu
	pop bc
	dec b
	jr nz, .close_loop
	call BillsPC_UpdateSprites
	call BillsPC_ApplyTilemap
	pop af
	ret c
	ld a, [wMenuSelection]
	ld hl, BillsPC_MenuJumptable
	rst JumpTable
DoNothing_BillsPC:
	ret

BillsPC_PrintText:
; Displays text hl, which should end with a prompt.
	push hl
	call BillsPC_HideCursorAndMode
	pop hl
	call MenuTextbox
	; fallthrough
BillsPC_CloseText:
; Preserves af.
	call BillsPC_UpdateSprites
	jp CloseWindow

BillsPC_AskYesNo:
; Asks hl, and returns carry if the answer is no.
	push hl
	call BillsPC_HideCursorAndMode
	pop hl
	call MenuTextbox
	call YesNoBox
	push af
	call BillsPC_CloseText
	pop af
	ret

BillsPC_NoYesBox:
; Same as YesNoBox, but "no" is the default. Don't make it easy to release mons.
	ld hl, .MenuHeader
	call LoadMenuHeader
	jp InterpretTwoOptionMenu

.MenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 14, 7, SCREEN_WIDTH - 1, 11
	dw .MenuData
	db 2 ; default option

.MenuData:
	db STATICMENU_CURSOR | STATICMENU_NO_TOP_SPACING ; flags
	db 2 ; items
if DEF(_FRENCH)
	db "Oui@"
	db "Non@"
else
	db "Yes@"
	db "No@"
endc

BillsPC_AskToSave:
; Returns z if the game was saved.
	call BillsPC_HideCursorAndMode
	ld hl, .MustSaveText
	call MenuTextbox
	call YesNoBox
	jr c, .done
	farcall Link_SaveGame
	push af
	ld hl, wOptions
	set NO_TEXT_SCROLL, [hl]
	pop af
.done
	push af
	call BillsPC_CloseText
	pop af
	sbc a
	ret

.MustSaveText:
if DEF(_FRENCH)
	text "Sauvegarder avant"
	line "de continuer?"
	done
else
	text "Save the game to"
	line "do this?"
	done
endc

BillsPC_EnsureStorageSpace:
; Makes sure that a entries are free, saving the game if necessary. Returns nz if the
; player doesn't want to. Preserves bc and de.
	push de
	push bc
.loop
	push af
	call EnsureStorageSpace
	pop bc
	jr z, .done
	push bc
	call BillsPC_AskToSave
	pop bc
	ld a, b
	jr z, .loop
.done
	pop bc
	pop de
	ret

; Moving mons

BillsPC_Withdraw:
	ld b, 0
	jr BillsPC_MoveCursorMon

BillsPC_Deposit:
	ld a, [wCurBox]
	inc a
	ld b, a
	; fallthrough
BillsPC_MoveCursorMon:
; Moves the mon at the cursor to the first free slot of box b.
	push bc
	call BillsPC_GetCursorSlot
	ld d, b
	ld e, c
	pop bc
	ld c, 0
	call BillsPC_SwapStorage
	ret nz

	; Animate it from de to b:a.
	ld h, b
	ld l, a
	ld b, d
	ld c, e
	ld d, h
	ld e, l
	call BillsPC_PerformQuickAnim
	call CheckPartyShift
	jp GetCursorMon

CheckPartyShift:
; There are never empty slots between party mons, but only this moves their icons.
	ld e, 0
.loop
	ld a, e
	inc e
	cp PARTY_LENGTH - 1
	ret z
	call .IsSlotEmpty
	jr nz, .loop
	ld c, e
.find_next
	ld a, c
	inc c
	cp PARTY_LENGTH
	ret z
	call .IsSlotEmpty
	jr z, .find_next
	ld b, 0
	ld d, b
	push de
	call BillsPC_PerformQuickAnim
	pop de
	jr .loop

.IsSlotEmpty:
	ld hl, wBillsPC_PartyList + 1
	add a
	add l
	ld l, a
	jr nc, .no_carry
	inc h
.no_carry
	ld a, [hl]
	and a
	ret

BillsPC_Switch:
; Pick up the mon at the cursor.
	call BillsPC_GetCursorSlot
	ld a, b
	ld [wBillsPC_CursorHeldBox], a
	ld a, c
	ld [wBillsPC_CursorHeldSlot], a
	push bc
	call BillsPC_CursorPick1
	pop bc
	lb de, -1, 0
	call MoveIcon
	jp BillsPC_CursorPick2

BillsPC_AbortSelection:
; Returns what is being held to where it was.
	call BillsPC_IsHoldingItem
	call nz, BillsPC_BlankCursorItemName
	call BillsPC_GetCursorHeldSlot
	ld d, b
	ld e, c
	lb bc, -1, 0
	call BillsPC_PerformQuickAnim
	; fallthrough
BillsPC_StopHolding:
	call BillsPC_ClearHeldSlot
	ld a, PCANIM_ANIMATE
	ld [wBillsPC_CursorAnimFlag], a

	; Leave the bag if it's not available anymore.
	ld hl, wBillsPC_CursorPos
	ld a, [hl]
	cp PCPOS_BAG
	jp nz, GetCursorMon
	call BillsPC_IsBagAvailable
	jp z, GetCursorMon
	ld [hl], PCPOS_BAG + $10
	jp GetCursorMon

BillsPC_PlaceHeldMon:
; Places the held mon or item at the cursor. If there already is one, they swap.
	call BillsPC_GetCursorFromTo
	call BillsPC_SwapStorage
	ret nz

	inc c
	jr z, .on_bag
	dec c
	jr nz, .on_slot

	; It was placed somewhere in the box, so move it from the name to there.
	ld d, b
	ld e, a
	lb bc, -1, 0
	call BillsPC_PerformQuickAnim
	jr .done

.on_slot
	; If there's something there, move it to where this one is from.
	push bc
	call BillsPC_IsHoldingItem
	ld a, [wBillsPC_HoverItemIcon]
	jr nz, .got_icon
	call BillsPC_GetIconEntry
	inc hl
	ld a, [hl]
.got_icon
	and a
	call nz, BillsPC_PrepareQuickAnim
	pop bc
	jr .place
.on_bag
	dec c
.place
	push bc
	call BillsPC_CursorPick1
	pop de
	call BillsPC_IsHoldingItem
	jr nz, .item
	lb bc, -1, 0
	call MoveIcon
	call BillsPC_ClearHeldSlot
	jr .placed

.item
	xor a
	ld [wBillsPC_CursorItemIcon], a
	call BillsPC_BlankCursorItemName
	call BillsPC_ClearHeldSlot
	call GetCursorMon
.placed
	call BillsPC_CursorPick2
	call BillsPC_WaitQuickAnim
.done
	call BillsPC_ClearHeldSlot
	call CheckPartyShift
	jr BillsPC_StopHolding

BillsPC_SwapStorage:
; Swaps slots bc and de. If c is 0, moves de to any slot of box b instead.
; Returns z on success, with the slot in a. Preserves bc and de.
	push de
	push bc
	call BillsPC_IsHoldingItem
	jr nz, .item
	call SwapStorageBoxSlots
	jr .got_result
.item
	call BillsPC_PlaceItem
	pop bc
	push bc
.got_result
	and a
	ld l, c
	pop bc
	pop de
	jr nz, .failed
	xor a
	ld a, l
	ret

.failed
	cp -1
	jr z, .done
	push de
	push bc
	dec a
	jr z, .must_save
	dec a
	add a
	ld c, a
	ld b, 0
	ld hl, .Texts
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	call BillsPC_PrintText
	pop bc
	pop de
.done
	or 1
	ret

.must_save
	call BillsPC_AskToSave
	pop bc
	pop de
	jr z, BillsPC_SwapStorage
	ret

.Texts:
; entries correspond to errors from SwapStorageBoxSlots and BillsPC_PlaceItem
	dw .PartyFullText              ; 2
	dw .BoxFullText                ; 3
	dw BillsPC_LastPartyMonText    ; 4
	dw .HoldingMailText            ; 5
	dw BillsPC_CantStoreMailText   ; 6
	dw BillsPC_EggsCantHoldItemsText ; 7
	dw .MailWouldLoseMessageText   ; 8
	dw BillsPC_PackFullText        ; 9

.PartyFullText:
if DEF(_FRENCH)
	text "Équipe complète."
	prompt
else
	text "The party is full."
	prompt
endc

.BoxFullText:
if DEF(_FRENCH)
	text "La Boîte est"
	line "pleine."
	prompt
else
	text "The Box is full."
	prompt
endc

.HoldingMailText:
if DEF(_FRENCH)
	text "Enlève d'abord la"
	line "Lettre tenue."
	prompt
else
	text "Held Mail must be"
	line "removed first."
	prompt
endc

.MailWouldLoseMessageText:
if DEF(_FRENCH)
	text "La Lettre perdrait"
	line "son message."
	prompt
else
	text "The Mail would"
	line "lose its message."
	prompt
endc

BillsPC_LastPartyMonText:
if DEF(_FRENCH)
	text "C'est ton dernier"
	line "#mon en forme!"
	prompt
else
	text "That's your last"
	line "healthy #mon!"
	prompt
endc

BillsPC_CantStoreMailText:
if DEF(_FRENCH)
	text "Pas de Lettre dans"
	line "les Boîtes."
	prompt
else
	text "Can't place Mail"
	line "in storage."
	prompt
endc

BillsPC_EggsCantHoldItemsText:
if DEF(_FRENCH)
	text "Un Oeuf ne peut"
	line "rien tenir."
	prompt
else
	text "Eggs can't hold"
	line "items."
	prompt
endc

BillsPC_PackFullText:
if DEF(_FRENCH)
	text "Le Sac est plein."
	prompt
else
	text "The Pack is full."
	prompt
endc

BillsPC_PlaceItem:
; Moves the item of slot de to slot bc, and the other way around. Returns 0 in a if
; successful, -1 if nothing should happen, or an error (see BillsPC_SwapStorage).
	res 7, d
	ld a, c
	and a
	jr z, .ignore ; name of the box
	inc a
	jr nz, .not_bag

	; Items from the bag simply return there.
	ld a, e
	inc a
	ret z
	ld b, d
	ld c, e
	call BillsPC_MoveItemToBag
	ld a, 0
	ret z
.ignore
	ld a, -1
	ret

.not_bag
	; Is it the same mon?
	ld a, b
	cp d
	jr nz, .different
	ld a, c
	cp e
	ld a, 0
	ret z
.different
	call GetStorageBoxMon
	jr z, .ignore
	ld a, [wBufferMonAltSpecies]
	cp EGG
	ld a, 7
	ret z

	; Each modified mon in a box needs an entry.
	ld a, b
	and a
	jr z, .enough_space
	ld a, d
	and a
	ld a, 1
	jr z, .got_entries
	inc a
.got_entries
	call BillsPC_EnsureStorageSpace
	jr nz, .ignore
.enough_space
	ld a, e
	inc a
	jr z, .from_bag

	; Check both items. e's item goes to bc, c's item goes to de.
	push bc
	ld b, d
	ld c, e
	call GetStorageBoxMon
	pop bc
	ld a, [wBufferMonItem]
	ld h, a
	ld a, b
	and a
	ld a, h
	call nz, BillsPC_ItemIsMail
	ld a, 6
	ret c
	call GetStorageBoxMon
	ld a, [wBufferMonItem]
	ld l, a
	ld a, d
	and a
	ld a, l
	call nz, BillsPC_ItemIsMail
	ld a, 6
	ret c
	ld a, b
	or d
	call z, SwapPartyMonMail
	ld a, h
	push hl
	push de
	ld [wBufferMonItem], a
	call UpdateStorageBoxMonFromTemp
	pop bc
	call GetStorageBoxMon
	pop hl
	ld a, l
	ld [wBufferMonItem], a
	call UpdateStorageBoxMonFromTemp
	xor a
	ret

.from_bag
	call GetStorageBoxMon
	ld a, b
	and a
	ld a, [wBillsPC_CursorItem]
	call nz, BillsPC_ItemIsMail
	ld a, 6
	ret c

	; The item that the mon is already holding goes to the bag.
	ld a, [wBufferMonItem]
	and a
	jr z, .no_item
	call BillsPC_ItemIsMail
	ld a, 8
	ret c
	ld a, [wBufferMonItem]
	call BillsPC_ReceiveItem
	ld a, 9
	ret nc
.no_item
	ld a, [wBillsPC_CursorItem]
	; fallthrough
BillsPC_GiveItemToBufferMon:
; Takes item a from the bag, and gives it to wBufferMon. Returns 0 in a.
	ld [wCurItem], a
	ld [wBufferMonItem], a
	push af
	call UpdateStorageBoxMonFromTemp
	ld a, 1
	ld [wItemQuantityChangeBuffer], a
	ld hl, wNumItems
	call TossItem
	pop af
	call BillsPC_ItemIsMail
	jr nc, .done

	; Only party mons can hold Mail.
	call BillsPC_SetPartyMon
	ld a, [wBufferMonSpecies]
	ld [wCurPartySpecies], a
	call BillsPC_IsScreenActive
	push af
	call c, BillsPC_PrepareTransition
	farcall ComposeMailMessage
	pop af
	call c, BillsPC_ReturnFromTransition
.done
	xor a
	ret

BillsPC_IsScreenActive:
; Returns carry if this screen is open, or nc if BillsPC_PrepareTransition was called.
	ldh a, [hLCDInterruptFunction + 2]
	cp HIGH(WRAM0_Begin)
	ccf
	ret

BillsPC_SetPartyMon:
; Sets wCurPartyMon to the slot of wBufferMon.
	ld a, [wBufferMonSlot]
	dec a
	ld [wCurPartyMon], a
	ret

BillsPC_ReceiveItem:
; Adds item a to the bag. Returns carry if successful.
	ld [wCurItem], a
	ld a, 1
	ld [wItemQuantityChangeBuffer], a
	ld hl, wNumItems
	jp ReceiveItem

; Menu options

BillsPC_Stats:
	call BillsPC_PrepareTransition
	call BillsPC_SetPartyMon
	ld a, [wBufferMonAltSpecies]
	ld [wCurPartySpecies], a
	ld a, [wBufferMonBox]
	and a
	assert PARTYMON == 0
	jr z, .got_type
	ld a, BOXMON
.got_type
	ld [wMonType], a
	call LowVolume
	predef StatsScreenInit
	call MaxVolume
	jp BillsPC_ReturnFromTransition

BillsPC_Item:
	ld a, [wBufferMonAltSpecies]
	cp EGG
	ld hl, BillsPC_EggsCantHoldItemsText
	jp z, BillsPC_PrintText
	call BillsPC_HideCursorAndMode

	ld a, [wBufferMonItem]
	and a
	ld hl, .CanHoldItemText
	ld de, .NoItemMenu
	jr z, .got_menu
	ld [wNamedObjectIndexBuffer], a
	call BillsPC_ItemIsMail
	push af
	call GetItemName
	pop af
	ld hl, .ItemSelectedText
	ld de, .ItemMenu
	jr nc, .got_menu
	ld de, .MailMenu
.got_menu
	push de
	call MenuTextbox
	pop hl
	ld b, 2
	jp BillsPC_Menu

.ItemSelectedText:
if DEF(_FRENCH)
	text_ram wStringBuffer1
	text " est"
	line "sélectionné."
	done
else
	text_ram wStringBuffer1
	text " is"
	line "selected."
	done
endc

.CanHoldItemText:
if DEF(_FRENCH)
	text_ram wBufferMonNick
	text " peut"
	line "tenir un objet."
	done
else
	text_ram wBufferMonNick
	text " can"
	line "hold an item."
	done
endc

.MailMenu:
	db MENU_BACKUP_TILES ; flags
if DEF(_FRENCH)
	menu_coords 10, 3, SCREEN_WIDTH - 1, 12
else
	menu_coords 11, 3, SCREEN_WIDTH - 1, 12
endc
	dw .MailMenuData
	db 1 ; default option

.MailMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .MailItems
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.ItemMenu:
	db MENU_BACKUP_TILES ; flags
	menu_coords 11, 5, SCREEN_WIDTH - 1, 12
	dw .ItemMenuData
	db 1 ; default option

.ItemMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .Items
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.NoItemMenu:
	db MENU_BACKUP_TILES ; flags
	menu_coords 11, 7, SCREEN_WIDTH - 1, 12
	dw .NoItemMenuData
	db 1 ; default option

.NoItemMenuData:
	db STATICMENU_WRAP ; flags
	db 0 ; items
	dw .NoItemItems
	dw PlaceMenuStrings
	dw BillsPC_MenuStrings

.MailItems:
	db 4
	db BOXMENU_MOVEITEM
	db BOXMENU_TAKEMAIL
	db BOXMENU_READMAIL
	db BOXMENU_CANCEL
	db -1

.Items:
	db 3
	db BOXMENU_MOVEITEM
	db BOXMENU_BAGITEM
	db BOXMENU_CANCEL
	db -1

.NoItemItems:
	db 2
	db BOXMENU_GIVEITEM
	db BOXMENU_CANCEL
	db -1

BillsPC_SelectItem:
; Lets the player pick an item from the bag. Returns nz if there is one in wCurItem.
	farcall DepositSellInitPackBuffers
.loop
	farcall DepositSellPack
	ld a, [wPackUsedItem]
	and a
	ret z
	ld a, [wCurPocket]
	cp KEY_ITEM_POCKET
	jr z, .cant_be_held
	call CheckTossableItem
	ld a, [wItemAttributeParamBuffer]
	and a
	jr nz, .cant_be_held
	or 1
	ret

.cant_be_held
	ld hl, .CantBeHeldText
	call MenuTextboxBackup
	jr .loop

.CantBeHeldText:
	; This item can't be held.
	text_far UnknownText_0x1c1c09
	text_end

BillsPC_GiveItem:
	call BillsPC_GetCursorSlot
	ld a, b
	and a
	jr z, .enough_space
	ld a, 1
	call BillsPC_EnsureStorageSpace
	ret nz
.enough_space
	call BillsPC_PrepareTransition
.loop
	call BillsPC_SelectItem
	jr z, .done
	call BillsPC_LoadCursorMon
	ld a, [wBufferMonBox]
	and a
	ld a, [wCurItem]
	call nz, BillsPC_ItemIsMail
	jr nc, .item_ok
	ld hl, BillsPC_CantStoreMailText
	call MenuTextboxBackup
	jr .loop

.item_ok
	farcall PartyMonItemName
	ld hl, wBufferMonNick
	ld de, wMonOrItemNameBuffer
	ld bc, MON_NAME_LENGTH
	call CopyBytes
	ld hl, .MadeHoldText
	call MenuTextboxBackup
	call BillsPC_LoadCursorMon
	ld a, [wCurItem]
	call BillsPC_GiveItemToBufferMon
.done
	jp BillsPC_ReturnFromTransition

.MadeHoldText:
	; Made @ hold @.
	text_far UnknownText_0x1c1b57
	text_end

BillsPC_MoveItem:
; Pick up the item of the mon at the cursor, or one from the bag.
	call BillsPC_GetCursorSlot
	ld a, c
	inc a
	jr nz, .not_bag
	call BillsPC_PrepareTransition
	call BillsPC_SelectItem
	ld a, [wCurItem]
	ld [wBillsPC_CursorItem], a
	push af
	call BillsPC_ReturnFromTransition
	pop af
	ret z
	call BillsPC_GetCursorSlot
	jr .got_item

.not_bag
	; Changing the item of a boxed mon takes an entry.
	ld a, b
	and a
	jr z, .enough_space
	ld a, 1
	call BillsPC_EnsureStorageSpace
	ret nz
.enough_space
	call GetStorageBoxMon
	ld a, [wBufferMonItem]
	ld [wBillsPC_CursorItem], a
.got_item
	ld a, b
	or 1 << 7
	ld [wBillsPC_CursorHeldBox], a
	ld a, c
	ld [wBillsPC_CursorHeldSlot], a
	call BillsPC_CursorPick1
	ld a, [wBillsPC_CursorItem]
	push af
	call BillsPC_GetItemIcon
	ld [wBillsPC_CursorItemIcon], a
	pop af
	call BillsPC_RenderItemName
	call BillsPC_LoadCursorItemName
	call GetCursorMon
	jp BillsPC_CursorPick2

BillsPC_BagItem:
	call BillsPC_GetCursorSlot
	ld a, [wBufferMonItem]
	push af
	call BillsPC_MoveItemToBag
	pop bc
	ret nz
	ld a, b
	ld [wNamedObjectIndexBuffer], a
	call GetItemName
	ld hl, .MovedToPackText
	jp BillsPC_PrintText

.MovedToPackText:
if DEF(_FRENCH)
	text_ram wStringBuffer1
	text " va"
	line "dans le Sac."
	prompt
else
	text "Moved @"
	text_ram wStringBuffer1
	text_start
	line "to the Pack."
	prompt
endc

BillsPC_MoveItemToBag:
; Takes the item from box b, slot c. Returns z if successful.
	ld a, b
	and a
	jr z, .enough_space
	ld a, 1
	call BillsPC_EnsureStorageSpace
	ret nz
.enough_space
	call GetStorageBoxMon
	ld a, [wBufferMonItem]
	call BillsPC_ItemIsMail
	jr nc, .not_mail
	call BillsPC_TakeMail
	ccf
	sbc a
	ret

.not_mail
	push bc
	ld a, [wBufferMonItem]
	call BillsPC_ReceiveItem
	pop bc
	jr nc, .full
	xor a
	ld [wBufferMonItem], a
	call UpdateStorageBoxMonFromTemp
	call GetCursorMon
	xor a
	ret

.full
	ld hl, BillsPC_PackFullText
	call BillsPC_PrintText
	or 1
	ret

BillsPC_TakeMail:
; Returns carry if Mail was taken from the party mon in wBufferMon.
	call BillsPC_SetPartyMon
	ld hl, .SendToPCText
	call BillsPC_AskYesNo
	jr c, .remove_mail
	farcall SendMailToPC
	ld hl, .MailboxFullText
	jr c, .failed
	ld hl, .SentToPCText
	jr .took_mail

.remove_mail
	ld hl, .LoseMessageText
	call BillsPC_AskYesNo
	ccf
	ret nc
	ld a, MON_ITEM
	call GetPartyParamLocation
	push hl
	ld a, [hl]
	call BillsPC_ReceiveItem
	pop hl
	jr nc, .bag_full
	ld [hl], 0
	call GetCurNick
	ld hl, .DetachedText
.took_mail
	call BillsPC_PrintText
	call GetCursorMon
	scf
	ret

.bag_full
	ld hl, .NoSpaceText
.failed
	call BillsPC_PrintText
	and a
	ret

.LoseMessageText:
	; The Mail will lose its message. OK?
	text_far UnknownText_0x1c1c22
	text_end

.DetachedText:
	; Mail detached from @.
	text_far UnknownText_0x1c1c47
	text_end

.NoSpaceText:
	; There's no space for removing Mail.
	text_far UnknownText_0x1c1c62
	text_end

.SendToPCText:
	; Send the removed Mail to your PC?
	text_far UnknownText_0x1c1c86
	text_end

.MailboxFullText:
	; Your PC's Mailbox is full.
	text_far UnknownText_0x1c1ca9
	text_end

.SentToPCText:
	; The Mail was sent to your PC.
	text_far UnknownText_0x1c1cc4
	text_end

BillsPC_ReadMail:
	call BillsPC_SetPartyMon
	call BillsPC_PrepareTransition
	farcall ReadPartyMonMail
	jp BillsPC_ReturnFromTransition

BillsPC_CanReleaseMon:
; Loads box b, slot c to wBufferMon, and checks if it can be released.
; Preserves bc and de. Returns in a:
; 0: Can be released
; 1: Last healthy party mon
; 2: Egg
; 3: Knows an HM move
; 4: Empty slot
	call GetStorageBoxMon
	ld a, 4
	jr z, .done

	push de
	push bc
	ld a, b
	and a
	jr nz, .not_last_healthy
	call BillsPC_SetPartyMon
	farcall CheckCurPartyMonFainted
	ld a, 1
	jr c, .pop_and_return
.not_last_healthy
	ld a, [wBufferMonAltSpecies]
	cp EGG
	ld a, 2
	jr z, .pop_and_return

	ld hl, wBufferMonMoves
	ld b, NUM_MOVES
.move_loop
	ld a, [hli]
	and a
	jr z, .pop_and_return
	push hl
	push bc
	call IsHMMove
	pop bc
	pop hl
	ld a, 3
	jr c, .pop_and_return
	dec b
	jr nz, .move_loop
	xor a
.pop_and_return
	pop bc
	pop de
.done
	and a
	ret

BillsPC_Release:
	call BillsPC_GetCursorSlot
	call BillsPC_CanReleaseMon
	ld hl, BillsPC_LastPartyMonText
	dec a
	jp z, BillsPC_PrintText
	ld hl, .CantReleaseEggText
	dec a
	jp z, BillsPC_PrintText
	ld hl, .CantReleaseHMText
	dec a
	jp z, BillsPC_PrintText

	call BillsPC_HideCursorAndMode
	ld hl, .ReallyReleaseText
	call MenuTextbox
	call BillsPC_NoYesBox
	jp c, BillsPC_CloseText

	ld hl, wBufferMonNick
	ld de, wStringBuffer1
	ld bc, MON_NAME_LENGTH
	call CopyBytes
	call BillsPC_GetCursorSlot
	push bc
	call RemoveStorageBoxMon
	ld hl, .WasReleasedText
	call PrintText
	call BillsPC_CloseText
	pop bc
	lb de, -1, -1
	call MoveIcon
	call CheckPartyShift
	jp GetCursorMon

.CantReleaseEggText:
if DEF(_FRENCH)
	text "Impossible de"
	line "libérer un Oeuf!"
	prompt
else
	text "You can't release"
	line "an Egg!"
	prompt
endc

.CantReleaseHMText:
if DEF(_FRENCH)
	text "Impossible: ce"
	line "<PK><MN> a une CS!"
	prompt
else
	text "You can't release"
	line "<PK><MN> with HM moves!"
	prompt
endc

.ReallyReleaseText:
if DEF(_FRENCH)
	text "Vraiment libérer"
	line "@"
	text_ram wBufferMonNick
	text "?"
	done
else
	text "Really release"
	line "@"
	text_ram wBufferMonNick
	text "?"
	done
endc

.WasReleasedText:
if DEF(_FRENCH)
	text_ram wStringBuffer1
	text " a été"
	line "relâché dehors."
	cont "Salut, @"
	text_ram wStringBuffer1
	text "!"
	prompt
else
	text_ram wStringBuffer1
	text " was"
	line "released outside."
	cont "Bye, @"
	text_ram wStringBuffer1
	text "!"
	prompt
endc

BillsPC_ReleaseAll:
	call BillsPC_HideCursorAndMode
	ld hl, .ReallyReleaseBoxText
	call MenuTextbox
	call BillsPC_NoYesBox
	jp c, BillsPC_CloseText
	ld hl, .CantRecallText
	call PrintText
	call BillsPC_NoYesBox
	jp c, BillsPC_CloseText

	; Count how many could be released in d, and the rest in e.
	ld de, 0
	call BillsPC_GetCursorSlot ; slot 0, because the cursor is on the name
.loop
	inc c
	call BillsPC_CanReleaseMon
	jr nz, .cant_release
	inc d
	push de
	push bc
	call RemoveStorageBoxMon
	lb de, -1, -1
	call MoveIcon
	pop bc
	pop de
	jr .next
.cant_release
	cp 4 ; empty slot
	jr z, .next
	inc e
.next
	ld a, c
	cp MONS_PER_BOX
	jr nz, .loop

	ld a, d
	ld [wDeciramBuffer], a
	or e
	ld hl, .BoxEmptyText
	jr z, .print
	ld a, d
	and a
	ld hl, .NothingReleasedText
	jr z, .print
	push de
	ld hl, .ReleasedText
	call PrintText
	pop de
	ld a, e
	and a
	jp z, BillsPC_CloseText
	ld hl, .RestText
.print
	call PrintText
	jp BillsPC_CloseText

.ReallyReleaseBoxText:
if DEF(_FRENCH)
	text "Vraiment libérer"
	line "toute la Boîte?"
	done
else
	text "Really release the"
	line "entire Box?"
	done
endc

.CantRecallText:
if DEF(_FRENCH)
	text "Un #mon relâché"
	line "ne revient plus."
	cont "Continuer?"
	done
else
	text "You can't recall"
	line "released #mon."
	cont "Are you sure?"
	done
endc

.BoxEmptyText:
if DEF(_FRENCH)
	text "La Boîte est vide."
	prompt
else
	text "The Box is empty."
	prompt
endc

.NothingReleasedText:
if DEF(_FRENCH)
	text "Les Oeufs et #-"
	line "mon avec CS ne"
	cont "sont pas libérés."
	prompt
else
	text "You can't release"
	line "Eggs or #mon"
	cont "with HM moves."
	prompt
endc

.ReleasedText:
if DEF(_FRENCH)
	text "#mon libérés:@"
	text_decimal wDeciramBuffer, 1, 2
	text_start
	prompt
else
	text "Released @"
	text_decimal wDeciramBuffer, 1, 2
	text_start
	line "#mon."
	prompt
endc

.RestText:
if DEF(_FRENCH)
	text "Le reste: Oeufs ou"
	line "#mon avec CS."
	prompt
else
	text "The rest are Eggs"
	line "or know HM moves."
	prompt
endc

BillsPC_Rename:
	call BillsPC_PrepareTransition
	ld b, NAME_BOX
	ld de, wStringBuffer2
	farcall NamingScreen
	ld hl, wStringBuffer2
	ld a, [hl]
	cp "@"
	jr z, .done ; no name was entered
	ld de, wStringBuffer1
	ld bc, BOX_NAME_LENGTH
	call CopyBytes
	ld a, [wCurBox]
	inc a
	ld b, a
	call SetStorageBoxName
.done
	jp BillsPC_ReturnFromTransition

BillsPC_Theme:
	call BillsPC_HideCursorAndMode
	call LoadStandardMenuHeader
	ld hl, .PickThemeText
	call PrintText
	ld hl, .MenuHeader
	call CopyMenuHeader
	call InitScrollingMenu
	call GetBoxTheme
	ld [wMenuScrollPosition], a
	call ScrollingMenu
	call BillsPC_CloseText

	ld a, [wMenuJoypad]
	cp B_BUTTON
	jr z, .refresh ; back to the previous theme
	ld a, [wScrollingMenuCursorPosition]
	call SetBoxTheme
.refresh
	jp BillsPC_RefreshTheme

.PickThemeText:
	; The menu covers most of the first line.
if DEF(_FRENCH)
	text "Choix"
	line "du thème."
	done
else
	text "Please"
	line "pick a theme."
	done
endc

.MenuHeader:
	db MENU_BACKUP_TILES ; flags
	menu_coords 8, 1, 18, 13
	dw .MenuData
	db 1 ; default option

.MenuData:
	db SCROLLINGMENU_ENABLE_FUNCTION3 | SCROLLINGMENU_DISPLAY_ARROWS ; flags
	db 6, 0 ; rows, columns
	db SCROLLINGMENU_ITEMS_NORMAL ; item format
	dba .ThemeList
	dba .PlaceThemeName
	dba NULL
	dba .PreviewTheme

.ThemeList:
	db NUM_BILLS_PC_THEMES
x = 1
rept NUM_BILLS_PC_THEMES
	db x
x = x + 1
endr
	db -1 ; end

.PlaceThemeName:
	ld a, [wMenuSelection]
	dec a
	push de
	ld hl, BillsPC_ThemeNames
	call GetNthString
	ld d, h
	ld e, l
	pop hl
	jp PlaceString

.PreviewTheme:
	ld a, [wMenuSelection]
	cp -1
	jp z, BillsPC_RefreshTheme
	dec a
	call BillsPC_GetThemePals_a
	jp BillsPC_SetPals

INCLUDE "data/pc/theme_names.asm"

BillsPC_ThemePals:
INCLUDE "gfx/pc/themes.pal"
