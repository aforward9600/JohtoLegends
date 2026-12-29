; PPS (Pokémon Pager System): the first Pokégear card. One row per Call, in
; the order of PPS_*_F (constants/wram_constants.asm), unlocked by the
; ENGINE_*_CALL* flags. The card uses the phone's layout and the phone's
; list variables, since the phone card can't be reached.

PPS_DISPLAY_HEIGHT EQU 4 ; rows on screen
PPS_ICON_TILE EQU $20 ; 8 tiles per visible row
PPS_ICON_OAM EQU 4 ; the mode arrow takes the first 4 OAM slots
PPS_ICON_PAL EQU 4 ; OBJ palettes 4-7, one per visible row

_PokegearPPS:
	ld a, [wJumptableIndex]
	cp POKEGEARSTATE_PPSINIT
	jr nz, PokegearPPS_Joypad
	ld hl, wJumptableIndex
	inc [hl]
	xor a
	ld [wPokegearPhoneScrollPosition], a
	ld [wPokegearPhoneCursorPosition], a
	; fallthrough

PokegearPPS_Draw:
	farcall InitPokegearTilemap ; draws the list (PokegearPPS_DrawCard)
	farcall ExitPokegearRadio_HandleMusic
	jp PokegearPPS_InitRowSprites

PokegearPPS_DrawCard::
; called by InitPokegearTilemap, inside the card's layout
	call PokegearPPS_UpdateDisplayList
	jp PokegearPPS_PrintDescription

PokegearPPS_Joypad:
	ld hl, hJoyPressed
	ld a, [hl]
	and B_BUTTON
	jr nz, .quit
	ld a, [hl]
	and A_BUTTON
	jr nz, .a
	ld hl, hJoyLast
	ld a, [hl]
	and D_RIGHT
	jr nz, .right
	ld a, [hl]
	and D_UP
	jr nz, .up
	ld a, [hl]
	and D_DOWN
	ret z

; down
	ld hl, wPokegearPhoneCursorPosition
	ld a, [hl]
	cp PPS_DISPLAY_HEIGHT - 1
	jr c, .move_cursor_down
	ld hl, wPokegearPhoneScrollPosition
	ld a, [hl]
	cp NUM_PPS_ROWS - PPS_DISPLAY_HEIGHT
	ret nc
.move_cursor_down
	inc [hl]
	jr .moved

.up
	ld hl, wPokegearPhoneCursorPosition
	ld a, [hl]
	and a
	jr nz, .move_cursor_up
	ld hl, wPokegearPhoneScrollPosition
	ld a, [hl]
	and a
	ret z
.move_cursor_up
	dec [hl]
.moved
; hl = the variable that changed
	xor a
	ldh [hBGMapMode], a
	ld a, l
	cp LOW(wPokegearPhoneScrollPosition)
	jr z, .scrolled
	farcall PokegearPhone_UpdateCursor
	jr .print_description

.scrolled
	call PokegearPPS_UpdateDisplayList
	call PokegearPPS_UpdateRowIcons
.print_description
	call PokegearPPS_PrintDescription
	jp WaitBGMap

.right
	lb bc, POKEGEARCARD_CLOCK, POKEGEARSTATE_CLOCKINIT
	farcall Pokegear_SwitchPage
	ret

.quit
	ld hl, wJumptableIndex
	set 7, [hl]
	ret

.a
	call PokegearPPS_GetRow
	call PokegearPPS_IsRowUnlocked
	ret c
	ld d, 0
	ld hl, PPSRowEffects
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	xor a
	ld [wFieldMoveSucceeded], a
	push de
	call PokegearPPS_IsFlyMap
	jr nz, .call_effect
	; the Fly map draws to vBGMap0, with the window hidden
	xor a ; LOW(vBGMap0)
	ldh [hBGMapAddress], a
	ld a, HIGH(vBGMap0)
	ldh [hBGMapAddress + 1], a
	ld a, SCREEN_HEIGHT_PX
	ldh [hWY], a
.call_effect
	ld a, BANK(PidgeotCallEffect)
	rst FarCall
	pop de
	xor a
	ld [wUsingHMItem], a
	ld a, [wFieldMoveSucceeded]
	cp 1
	jr z, .used
	call PokegearPPS_IsFlyMap
	ret nz ; only a message, in the text box
	; the Fly map was closed: draw the card again, keeping the cursor
	ld a, [wPokegearPhoneScrollPosition]
	ld d, a
	ld a, [wPokegearPhoneCursorPosition]
	ld e, a
	push de
	farcall PokeGear.InitTilemap
	pop de
	ld a, d
	ld [wPokegearPhoneScrollPosition], a
	ld a, e
	ld [wPokegearPhoneCursorPosition], a
	ld a, POKEGEARSTATE_PPSJOYPAD
	ld [wJumptableIndex], a
	jp PokegearPPS_Draw

.used
	; leave the Pokégear and the start menu, so that the queued script runs
	ld a, TRUE
	ld [wPackUsedItem], a
	ld hl, wJumptableIndex
	set 7, [hl]
	ret

PokegearPPS_IsFlyMap:
; Return z if row e is the Pidgeot Call and the Fly map will open (outdoors).
	ld a, e
	and a
	ret nz
	call GetMapEnvironment
	jp CheckOutdoorMap

PokegearPPS_GetRow:
; Return the selected row in e.
	ld a, [wPokegearPhoneScrollPosition]
	ld hl, wPokegearPhoneCursorPosition
	add [hl]
	ld e, a
	ret

PokegearPPS_GetListRow:
; Return the row shown on screen line [wPokegearPhoneLoadNameBuffer] in e.
	ld a, [wPokegearPhoneScrollPosition]
	ld hl, wPokegearPhoneLoadNameBuffer
	add [hl]
	ld e, a
	ret

PokegearPPS_IsRowUnlocked:
; Return carry if the Call of row e is still locked. Preserves de.
	push de
	ld d, 0
	ld hl, ENGINE_PIDGEOT_CALL
	add hl, de
	ld d, h
	ld e, l
	farcall CheckEngineFlag
	pop de
	ret

PokegearPPS_PrintDescription:
; The selected Call's item description, or nothing if it's locked.
	hlcoord 1, 13
	lb bc, 4, 18
	call ClearBox
	call PokegearPPS_GetRow
	call PokegearPPS_IsRowUnlocked
	ret c
	ld d, 0
	ld hl, PPSRowItems
	add hl, de
	ld a, [hl]
	ld [wCurSpecies], a
	decoord 1, 14
	farcall PrintItemDescription
	ret

PokegearPPS_UpdateDisplayList:
	hlcoord 1, 3
	ld b, PPS_DISPLAY_HEIGHT * 2 + 1
	ld a, " "
.clear_row
	ld c, SCREEN_WIDTH - 2
.clear_col
	ld [hli], a
	dec c
	jr nz, .clear_col
	inc hl
	inc hl
	dec b
	jr nz, .clear_row
	xor a
	ld [wPokegearPhoneLoadNameBuffer], a
.loop
	call PokegearPPS_GetListRow
	call PokegearPPS_IsRowUnlocked
	ld hl, PPSLockedName
	jr c, .got_name
	ld a, e
	ld hl, PPSRowNames
	call GetNthString
.got_name
	ld d, h
	ld e, l
	hlcoord 5, 4
	ld a, [wPokegearPhoneLoadNameBuffer]
	ld bc, 2 * SCREEN_WIDTH
	call AddNTimes
	call PlaceString
	ld hl, wPokegearPhoneLoadNameBuffer
	inc [hl]
	ld a, [hl]
	cp PPS_DISPLAY_HEIGHT
	jr c, .loop
	farcall PokegearPhone_UpdateCursor ; draws the cursor of the same variable
	ret

PokegearPPS_InitRowSprites:
; One icon sprite per visible line. The list scrolls, so each line's icon
; is loaded again into the same tiles.
	xor a
.loop
	push af
	swap a ; line * 16
	add 7 * 8 - 4
	ld d, a
	ld e, 4 * 8
	ld a, SPRITE_ANIM_INDEX_PARTY_MON
	call _InitSpriteAnimStruct
	ld hl, SPRITEANIMSTRUCT_ANIM_SEQ_ID
	add hl, bc
	ld [hl], SPRITE_ANIM_SEQ_NULL
	pop af
	push af
	add a
	add a
	add a
	add PPS_ICON_TILE
	ld hl, SPRITEANIMSTRUCT_TILE_ID
	add hl, bc
	ld [hl], a
	pop af
	inc a
	cp PPS_DISPLAY_HEIGHT
	jr c, .loop
	; fallthrough

PokegearPPS_UpdateRowIcons:
; Show the icon of each visible line's Call, or hide it if the Call is locked.
	xor a
	ld [wPokegearPhoneLoadNameBuffer], a
.loop
	ld a, [wPokegearPhoneLoadNameBuffer]
	ld hl, wSpriteAnim2 + SPRITEANIMSTRUCT_YCOORD
	ld bc, SPRITEANIMSTRUCT_LENGTH
	call AddNTimes
	push hl
	call PokegearPPS_GetListRow
	call PokegearPPS_IsRowUnlocked
	ld a, 0 ; y = 0 hides the sprite
	jr c, .got_y
	call PokegearPPS_LoadRowIcon
	ld a, [wPokegearPhoneLoadNameBuffer]
	swap a
	add 7 * 8 - 4
.got_y
	pop hl
	ld [hl], a
	ld hl, wPokegearPhoneLoadNameBuffer
	inc [hl]
	ld a, [hl]
	cp PPS_DISPLAY_HEIGHT
	jr c, .loop
	ret

PokegearPPS_LoadRowIcon:
; Load the icon of row e into line [wPokegearPhoneLoadNameBuffer]'s tiles,
; and its colors into the line's OBJ palette.
	ld d, 0
	ld hl, PPSRowSpecies
	add hl, de
	add hl, de
	ld a, [hli]
	ld b, [hl]
	ld c, a
	push bc
	; tiles
	ld a, [wPokegearPhoneLoadNameBuffer]
	ld l, a
	ld h, 0
rept 7 ; 8 tiles per line
	add hl, hl
endr
	ld de, vTiles0 tile PPS_ICON_TILE
	add hl, de
	push hl
	ld hl, IconPointers
	ld a, BANK(IconPointers)
	call LoadDoubleIndirectPointer
	ld d, h
	ld e, l
	pop hl
	ld c, 8
	call Request2bpp
	; colors
	pop hl
	ld de, MonMenuIconPals
	add hl, de
	ld a, BANK(MonMenuIconPals)
	call GetFarByte
	swap a ; never shiny
	and $f
	ld hl, PartyMenuOBPals
	ld bc, 1 palettes
	call AddNTimes
	ld a, [wPokegearPhoneLoadNameBuffer]
	add PPS_ICON_PAL
	push af
	add a
	add a
	add a
	add LOW(wOBPals1)
	ld e, a
	adc HIGH(wOBPals1)
	sub e
	ld d, a
	ldh a, [rSVBK]
	push af
	ld a, BANK(wOBPals1)
	ldh [rSVBK], a
	push de
	ld bc, 1 palettes
	ld a, BANK(PartyMenuOBPals)
	call FarCopyBytes
	pop hl
	ld de, wOBPals2 - wOBPals1
	push hl
	add hl, de
	ld d, h
	ld e, l
	pop hl
	ld bc, 1 palettes
	call CopyBytes
	pop af
	ldh [rSVBK], a
	ld a, TRUE
	ldh [hCGBPalUpdate], a
	; the icon's OAM data keeps the attributes already there
	ld a, [wPokegearPhoneLoadNameBuffer]
	swap a ; 4 sprites of 4 bytes
	add LOW(wVirtualOAMSprite00Attributes + PPS_ICON_OAM * SPRITEOAMSTRUCT_LENGTH)
	ld l, a
	ld h, HIGH(wVirtualOAMSprite00Attributes)
	pop af
	ld de, SPRITEOAMSTRUCT_LENGTH
	ld c, 4
.attributes
	ld [hl], a
	add hl, de
	dec c
	jr nz, .attributes
	ret

GivePPSCall:
; Unlock the Call of PPS row [wScriptVar], and put its name in wStringBuffer4.
	ld a, [wScriptVar]
	ld e, a
	ld d, 0
	push de
	ld hl, ENGINE_PIDGEOT_CALL
	add hl, de
	ld d, h
	ld e, l
	ld b, SET_FLAG
	farcall EngineFlagAction
	pop de
	ld a, e
	ld hl, PPSRowNames
	call GetNthString
	ld d, h
	ld e, l
	ld hl, wStringBuffer4
	jp CopyName2

ReceivePPSCallScript::
; see givecall (macros/scripts/events.asm)
	callasm GivePPSCall
	writetext .ReceivedText
	waitsfx
	playsound SFX_ITEM
	waitsfx
	waitbutton
	end

.ReceivedText:
	; <PLAYER> received @ .
	text_far UnknownText_0x1c4719
	text_end

INCLUDE "data/pokegear/pps.asm"
