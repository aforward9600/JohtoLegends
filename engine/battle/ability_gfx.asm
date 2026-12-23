; Ability activation banner, ported from Polished Crystal.
; https://github.com/Rangi42/polishedcrystal

ABILITY_BANNER_WIDTH      EQU 11 ; tiles
ABILITY_BANNER_TILES      EQU ABILITY_BANNER_WIDTH * 2
ABILITY_BANNER_TEXT_WIDTH EQU (ABILITY_BANNER_WIDTH - 1) * TILE_WIDTH ; pixels
ABILITY_BANNER_OVERLAP    EQU 10 ; pixels

; tile ids in VRAM bank 1
ABILITY_BANNER_ENEMY_TILE  EQU $d4
ABILITY_BANNER_PLAYER_TILE EQU ABILITY_BANNER_ENEMY_TILE + ABILITY_BANNER_TILES

; screen positions
ABILITY_BANNER_ENEMY_X  EQU 9
ABILITY_BANNER_ENEMY_Y  EQU 3
ABILITY_BANNER_PLAYER_X EQU 0
ABILITY_BANNER_PLAYER_Y EQU 8

AnimateAbilityBanner::
; Slide in a banner naming the battler and its ability, hold it, then remove it.
; [hBattleTurn] is the side to show it for.
; wStringBufferBattle contains the ability name.
; Only the BG map in VRAM is changed, so wTileMap and wAttrMap stay intact.
	ldh a, [rSVBK]
	push af
	ld a, BANK(wAbilityBannerTiles)
	ldh [rSVBK], a
	ldh a, [hBGMapMode]
	push af
	xor a
	ldh [hBGMapMode], a

	; Swap the covered tiles for identical copies that can be drawn on.
	call BackupAbilityBannerCells
	call CaptureAbilityBannerTiles
	call UploadAbilityBannerTiles
	call InitAbilityBannerCells
	ld de, wAbilityBannerCells
	call WriteAbilityBannerCells

	ld de, SFX_ABILITY_SLIDEOUT
	call WaitPlaySFX
	call SlideAbilityBanner

	call SetAbilityBannerTextPalette
	ld de, wAbilityBannerCells
	call WriteAbilityBannerCells
	call PrintAbilityBannerText

	ld c, 60
	call DelayFrames

	ld de, wAbilityBannerBackup
	call WriteAbilityBannerCells

	pop af
	ldh [hBGMapMode], a
	pop af
	ldh [rSVBK], a
	ret

GetAbilityBannerBGMapAddress:
; Return the BG map address of the banner in hl. Preserves bc and de.
	push de
	ldh a, [hBattleTurn]
	and a
	ld de, ABILITY_BANNER_PLAYER_Y * BG_MAP_WIDTH + ABILITY_BANNER_PLAYER_X
	jr z, .got_offset
	ld de, ABILITY_BANNER_ENEMY_Y * BG_MAP_WIDTH + ABILITY_BANNER_ENEMY_X
.got_offset
	ldh a, [hBGMapAddress]
	ld l, a
	ldh a, [hBGMapAddress + 1]
	ld h, a
	add hl, de
	pop de
	ret

BackupAbilityBannerCells:
; Copy the banner area's tile ids, then its attributes, from VRAM.
	ld de, wAbilityBannerBackup
	xor a
	call .CopyBank
	ld a, 1
	call .CopyBank
	xor a
	ldh [rVBK], a
	ret

.CopyBank:
	ldh [rVBK], a
	call GetAbilityBannerBGMapAddress
	ld b, 2
.row
	ld c, ABILITY_BANNER_WIDTH
.col
	di
.wait
	ldh a, [rSTAT]
	and %10 ; wait until mode 0-1
	jr nz, .wait
	ld a, [hli]
	ei
	ld [de], a
	inc de
	dec c
	jr nz, .col
	push de
	ld de, BG_MAP_WIDTH - ABILITY_BANNER_WIDTH
	add hl, de
	pop de
	dec b
	jr nz, .row
	ret

WriteAbilityBannerCells:
; Copy tile ids, then attributes, from de to the banner area in VRAM.
; Do this just after the banner has been drawn, so the change isn't visible.
	ldh a, [hBattleTurn]
	and a
	ld b, (ABILITY_BANNER_PLAYER_Y + 2) * TILE_WIDTH
	jr z, .wait_ly
	ld b, (ABILITY_BANNER_ENEMY_Y + 2) * TILE_WIDTH
.wait_ly
	ldh a, [rLY]
	sub b
	cp 24
	jr nc, .wait_ly

	di
	xor a
	call .CopyBank
	ld a, 1
	call .CopyBank
	xor a
	ldh [rVBK], a
	ei
	ret

.CopyBank:
	ldh [rVBK], a
	call GetAbilityBannerBGMapAddress
	ld b, 2
.row
	ld c, ABILITY_BANNER_WIDTH
.col
	ldh a, [rSTAT]
	and %10 ; wait until mode 0-1
	jr nz, .col
	ld a, [de]
	ld [hli], a
	inc de
	dec c
	jr nz, .col
	push de
	ld de, BG_MAP_WIDTH - ABILITY_BANNER_WIDTH
	add hl, de
	pop de
	dec b
	jr nz, .row
	ret

CaptureAbilityBannerTiles:
; Copy the graphics currently shown in the banner area to wAbilityBannerTiles.
	ld hl, wAbilityBannerBackup
	ld de, wAbilityBannerTiles
	ld c, ABILITY_BANNER_TILES
.tile
	push bc
	push hl
	ld a, [hl]
	push af
	ld bc, ABILITY_BANNER_TILES
	add hl, bc
	ld a, [hl]
	and VRAM_BANK_1
	rrca
	rrca
	rrca
	ldh [rVBK], a
	pop af

	; ids $00-$7f are at vTiles2, and $80-$ff are at vTiles1
	swap a
	ld h, a
	and $f0
	ld l, a
	ld a, h
	and $0f
	bit 3, a
	jr nz, .got_block
	or $10
.got_block
	or HIGH(vTiles0)
	ld h, a

	ld c, LEN_2BPP_TILE
.byte
	di
.wait
	ldh a, [rSTAT]
	and %10 ; wait until mode 0-1
	jr nz, .wait
	ld a, [hli]
	ei
	ld [de], a
	inc de
	dec c
	jr nz, .byte

	pop hl
	inc hl
	pop bc
	dec c
	jr nz, .tile
	xor a
	ldh [rVBK], a

	; Text at the right edge can spill into one extra tile.
	ld h, d
	ld l, e
	ld bc, LEN_2BPP_TILE
	jp ByteFill

InitAbilityBannerCells:
; Point the banner area to its own tiles, keeping the palettes for now.
	ldh a, [hBattleTurn]
	and a
	ld a, ABILITY_BANNER_PLAYER_TILE
	jr z, .got_tile
	ld a, ABILITY_BANNER_ENEMY_TILE
.got_tile
	ld hl, wAbilityBannerCells
	ld c, ABILITY_BANNER_TILES
.id_loop
	ld [hli], a
	inc a
	dec c
	jr nz, .id_loop

	ld de, wAbilityBannerBackup + ABILITY_BANNER_TILES
	ld c, ABILITY_BANNER_TILES
.attr_loop
	ld a, [de]
	inc de
	and PALETTE_MASK
	or PRIORITY | VRAM_BANK_1
	ld [hli], a
	dec c
	jr nz, .attr_loop
	ret

SetAbilityBannerTextPalette:
	ld hl, wAbilityBannerCells + ABILITY_BANNER_TILES
	ld bc, ABILITY_BANNER_TILES
	ld a, PRIORITY | VRAM_BANK_1 | PAL_BATTLE_BG_TEXT
	jp ByteFill

UploadAbilityBannerTiles:
; Copy wAbilityBannerTiles to VRAM. Takes at least one frame.
	ldh a, [hBattleTurn]
	and a
	ld hl, vTiles0 tile ABILITY_BANNER_PLAYER_TILE
	jr z, .got_dest
	ld hl, vTiles0 tile ABILITY_BANNER_ENEMY_TILE
.got_dest
	ld a, 1
	ldh [rVBK], a
	ld de, wAbilityBannerTiles
	ldh a, [hROMBank]
	ld b, a
	ld c, ABILITY_BANNER_TILES
	call Get2bpp_2
	xor a
	ldh [rVBK], a
	ret

SlideAbilityBanner:
; Fill the banner one column at a time, with a slanted leading edge.
; The player's banner goes left to right, and the enemy's right to left.
	ldh a, [hBattleTurn]
	and a
	; start at the bottom row of the upper leftmost tile
	ld hl, wAbilityBannerTiles + LEN_2BPP_TILE - 1
	ld bc, 2 tiles
	jr z, .got_start
	; start at the bottom row of the upper rightmost tile
	ld hl, wAbilityBannerTiles + ABILITY_BANNER_WIDTH tiles - 1
	ld bc, 0
.got_start
	ld d, ABILITY_BANNER_WIDTH
	jr .draw_edge

.next_column
	call .FillColumn
	add hl, bc
.draw_edge
	push bc
	push de
	call .DrawEdge
	push hl
	call UploadAbilityBannerTiles
	pop hl
	pop de
	pop bc
	call DelayFrame
	dec d
	jr nz, .next_column
	ret

.FillColumn:
; Fill the previous column. hl points just past its lower tile.
; Return with hl just before its upper tile.
	push bc
	dec hl
	call .FillTile
	ld bc, -((ABILITY_BANNER_WIDTH - 1) tiles)
	add hl, bc
	call .FillTile
	pop bc
	ret

.FillTile:
	ld c, LEN_2BPP_TILE
	ld a, $ff
.fill_loop
	ld [hld], a
	dec c
	jr nz, .fill_loop
	ret

.DrawEdge:
; Draw an arrowhead, widest at the middle of the banner.
; Return with hl just past the lower tile.
	lb bc, $ff, TILE_WIDTH
.upper_loop
	ld a, [hl]
	or b
	ld [hld], a
	ld a, [hl]
	or b
	ld [hld], a
	call .ShiftEdge
	dec c
	jr nz, .upper_loop
	ld bc, ABILITY_BANNER_WIDTH tiles + 1
	add hl, bc
	lb bc, $ff, TILE_WIDTH
.lower_loop
	ld a, [hl]
	or b
	ld [hli], a
	ld a, [hl]
	or b
	ld [hli], a
	call .ShiftEdge
	dec c
	jr nz, .lower_loop
	ret

.ShiftEdge:
	ldh a, [hBattleTurn]
	and a
	jr nz, .enemy
	sla b
	ret
.enemy
	srl b
	ret

PrintAbilityBannerText:
; Print "<nickname>'s" on the upper row and the ability on the lower row.
	ldh a, [hBattleTurn]
	and a
	ld de, wBattleMonNick
	jr z, .got_nick
	ld de, wEnemyMonNick
.got_nick
	ld hl, wAbilityBannerName
	ld c, MON_NAME_LENGTH - 1
.copy_nick
	ld a, [de]
	cp "@"
	jr z, .copied_nick
	inc de
	ld [hli], a
	dec c
	jr nz, .copy_nick
.copied_nick
	ld a, "'s"
	ld [hli], a
	ld [hl], "@"

	; Center the combined text if it fits with some overlap.
	; b = left edge of the nickname, c = right edge of the ability
	ld de, wAbilityBannerName
	call GetAbilityBannerTextWidth
	ld b, a
	ld de, wStringBufferBattle
	call GetAbilityBannerTextWidth
	push af
	add b
	sub ABILITY_BANNER_OVERLAP
	jr c, .tiny
	cp ABILITY_BANNER_TEXT_WIDTH
	lb bc, 0, ABILITY_BANNER_TEXT_WIDTH
	jr nc, .got_edges
	jr .center
.tiny
	xor a
.center
	srl a
	add ABILITY_BANNER_TEXT_WIDTH / 2
	ld c, a
	ld a, ABILITY_BANNER_TEXT_WIDTH
	sub c
	ld b, a
.got_edges

	; Skip the slanted end.
	ldh a, [hBattleTurn]
	and a
	ld a, 1
	jr z, .got_margin
	ld a, TILE_WIDTH
.got_margin
	ld e, a
	add b
	ld b, a
	ld a, e
	add c
	ld c, a

	; Right-align the ability.
	pop de ; d = ability width
	sub d
	jr nc, .got_ability_x
	xor a
.got_ability_x
	push af
	ld c, b
	ld de, wAbilityBannerName
	ld hl, wAbilityBannerTiles
	call PlaceAbilityBannerString
	pop af
	ld c, a
	ld de, wStringBufferBattle
	ld hl, wAbilityBannerTiles + ABILITY_BANNER_WIDTH tiles
	; fallthrough

PlaceAbilityBannerString:
; Print string de on the banner row at hl, starting c pixels from the left.
; The text is shown one character at a time.
.loop
	ld a, [de]
	cp "@"
	ret z
	inc de
	push de
	push hl
	push hl
	call GetAbilityBannerGlyph
	ld d, h
	ld e, l
	pop hl
	ld a, [de]
	inc de
	ld b, a ; width

	; Stop at the right edge.
	add c
	cp ABILITY_BANNER_WIDTH * TILE_WIDTH + 1
	jr nc, .clip
	push af ; next offset

	; hl += c / 8 tiles
	push bc
	ld a, c
	and %11111000
	add a
	ld c, a
	ld b, 0
	rl b
	add hl, bc
	pop bc

	ld a, c
	and %00000111
	ld c, a
	ld b, TILE_WIDTH
.row
	push bc
	ld a, [de]
	inc de
	push de
	ld d, a
	ld e, 0
	inc c
.shift
	dec c
	jr z, .shifted
	srl d
	rr e
	jr .shift
.shifted
	; Invert the glyph's pixels in both bitplanes, for white on black.
	push hl
	ld bc, LEN_2BPP_TILE - 1
	ld a, [hl]
	xor d
	ld [hli], a
	ld a, [hl]
	xor d
	ld [hl], a
	add hl, bc
	ld a, [hl]
	xor e
	ld [hli], a
	ld a, [hl]
	xor e
	ld [hl], a
	pop hl
	inc hl
	inc hl
	pop de
	pop bc
	dec b
	jr nz, .row

	call UploadAbilityBannerTiles
	pop af
	ld c, a
	pop hl
	pop de
	jr .loop

.clip
	pop hl
	pop de
	ret

GetAbilityBannerTextWidth:
; Return the width in pixels of string de in a. Preserves bc.
	push bc
	ld c, 0
.loop
	ld a, [de]
	cp "@"
	jr z, .done
	inc de
	push de
	call GetAbilityBannerGlyph
	pop de
	ld a, [hl]
	add c
	ld c, a
	jr .loop
.done
	ld a, c
	pop bc
	ret

GetAbilityBannerGlyph:
; Return a pointer to character a's width and graphics in hl. Clobbers de.
	sub " "
	jr nc, .valid
	ld a, "?" - " "
.valid
	ld l, a
	ld h, 0
	ld d, h
	ld e, l
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, de
	ld de, AbilityBannerFont
	add hl, de
	ret

INCLUDE "gfx/font/ability_banner.asm"
