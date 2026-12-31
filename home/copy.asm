; Functions to copy data from ROM.

Get2bpp_2::
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jp z, Copy2bpp

	homecall _Get2bpp

	ret

Get1bpp_2::
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jp z, Copy1bpp

	homecall _Get1bpp

	ret

FarCopyBytesDouble_DoubleBankSwitch::
	ldh [hBuffer], a
	ldh a, [hROMBank]
	push af
	ldh a, [hBuffer]
	rst Bankswitch

	call FarCopyBytesDouble

	pop af
	rst Bankswitch
	ret

ReplaceKrisSprite::
	farcall _ReplaceKrisSprite
	ret

LoadStandardFont::
	farcall _LoadStandardFont
	ret

LoadFontsBattleExtra::
	farcall _LoadFontsBattleExtra
	ret

LoadFontsExtra::
	farcall _LoadFontsExtra1
	farcall _LoadFontsExtra2
	ret

LoadFontsExtra2::
	farcall _LoadFontsExtra2
	ret

DecompressRequest2bpp::
	push de
	ld a, BANK(sScratch)
	call GetSRAMBank
	push bc

	ld de, sScratch
	ld a, b
	call FarDecompress

	pop bc
	pop hl

	ld de, sScratch
	call Request2bpp
	jp CloseSRAM

FarCopyBytes::
; copy bc bytes from a:hl to de

	ldh [hBuffer], a
	ldh a, [hROMBank]
	push af
	ldh a, [hBuffer]
	rst Bankswitch

	call CopyBytes

	pop af
	rst Bankswitch
	ret

FarCopyBytesDouble::
; Copy bc bytes from a:hl to bc*2 bytes at de,
; doubling each byte in the process.

	ldh [hBuffer], a
	ldh a, [hROMBank]
	push af
	ldh a, [hBuffer]
	rst Bankswitch

; switcheroo, de <> hl
	ld a, h
	ld h, d
	ld d, a
	ld a, l
	ld l, e
	ld e, a

	inc b
	inc c
	jr .dec

.loop
	ld a, [de]
	inc de
	ld [hli], a
	ld [hli], a
.dec
	dec c
	jr nz, .loop
	dec b
	jr nz, .loop

	pop af
	rst Bankswitch
	ret

CheckGDMA:
; Return carry if c 2bpp tiles from de to hl can be copied by GDMA in H-Blanks
; (from Johto Frontier's Newbox base). Preserves bc, de and hl.
	ldh a, [hCGB]
	and a
	ret z
	; Interrupts are off during the copy: not while LCD interrupt effects run.
	ldh a, [hLCDCPointer]
	and a
	ret nz
	; Source and destination must be 16-byte aligned.
	ld a, e
	or l
	and $f
	ret nz
	; GDMA can't read VRAM or $e000 and above.
	ld a, d
	cp $e0
	ret nc
	sub HIGH(VRAM_Begin)
	cp $20
	ccf
	ret nc
	; The destination must be VRAM.
	ld a, h
	sub HIGH(VRAM_Begin)
	cp $20
	ret nc
	; 1 to $80 tiles.
	ld a, c
	dec a
	add a
	ccf
	ret

SafeHDMATransfer:
; Copy c 2bpp tiles from b:de to hl using GDMA, 3 tiles per H-Blank.
; Assumes CheckGDMA passed ($00 < c <= $80).
	dec c
	ldh a, [hBGMapMode]
	push af
	xor a
	ldh [hBGMapMode], a
	ldh a, [hROMBank]
	push af
	ld a, b
	rst Bankswitch

	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jr z, .start

	; Interrupts are off while waiting for each H-Blank, and there are none
	; in VBlank: a copy reaching it would delay that frame's VBlank work.
	; Starting in VBlank is fine once its interrupt has run (the first H-Blank
	; is line 0's); otherwise it needs a line per 3 tiles before LY_VBLANK,
	; or a frame's wait.
	ldh a, [rLY]
	cp LY_VBLANK + 1
	jr nc, .start
	push bc
	ld b, a
	ld a, c
.count_lines
	inc b
	sub 3
	jr nc, .count_lines
	ld a, b
	pop bc
	cp LY_VBLANK - 2
	call nc, DelayFrame

.start
	; load the source and target MSB and LSB
	ld a, d
	ldh [rHDMA1], a ; source MSB
	ld a, e
	ldh [rHDMA2], a ; source LSB
	ld a, h
	ldh [rHDMA3], a ; target MSB
	ld a, l
	ldh [rHDMA4], a ; target LSB

	; if LCD is disabled, just run all of it
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jr nz, .lcd_enabled

	ld a, c
	ldh [rHDMA5], a
	jr .done

.lcd_enabled
	push de
	di
.loop
	ld a, c
	cp 3
	ld d, c
	jr c, .got_tilecopy
	ld d, 2
.got_tilecopy
	push bc
	lb bc, %11, LOW(rSTAT)
.wait_hblank1
	ld a, [c]
	and b
	jr z, .wait_hblank1
.wait_hblank2
	ld a, [c]
	and b
	jr nz, .wait_hblank2

	ld a, d
	ldh [rHDMA5], a
	pop bc
	ld a, c
	sub 3
	ld c, a
	jr nc, .loop
	ei
	pop de
.done
	pop af
	rst Bankswitch
	pop af
	ldh [hBGMapMode], a
	ret

Request2bpp::
; Load 2bpp at b:de to occupy c tiles of hl.
	ld a, $8
Request2bppAtRate::
; Same, serving a tiles per VBlank (6 during mobile link) when GDMA can't.
	push af
	call CheckGDMA
	jr nc, .vblank_copy
	pop af
	jr SafeHDMATransfer

.vblank_copy
	ld a, e
	ld [wRequested2bppSource], a
	ld a, d
	ld [wRequested2bppSource + 1], a
	ld a, l
	ld [wRequested2bppDest], a
	ld a, h
	ld [wRequested2bppDest + 1], a
	pop hl ; h = tiles per VBlank

	ldh a, [hBGMapMode]
	push af
	xor a
	ldh [hBGMapMode], a

	ldh a, [hROMBank]
	push af
	ld a, b
	rst Bankswitch

	ldh a, [hTilesPerCycle]
	push af
	ld a, h
	ldh [hTilesPerCycle], a

	ld a, [wLinkMode]
	cp LINK_MOBILE
	jr nz, .loop
	ldh a, [hMobile]
	and a
	jr nz, .loop
	ld a, $6
	ldh [hTilesPerCycle], a

; Battle Tower seems to get caught in a loop around here.
.loop
	ld a, c
	ld hl, hTilesPerCycle
	cp [hl]
	jr z, .last ; exactly one batch left: no empty request after it
	jr nc, .iterate

.last
	ld [wRequested2bpp], a
.wait
	call DelayFrame
	ld a, [wRequested2bpp]
	and a
	jr nz, .wait

	pop af
	ldh [hTilesPerCycle], a

	pop af
	rst Bankswitch

	pop af
	ldh [hBGMapMode], a
	ret

.iterate
	ldh a, [hTilesPerCycle]
	ld [wRequested2bpp], a

.wait2
	call DelayFrame
	ld a, [wRequested2bpp]
	and a
	jr nz, .wait2

	ld a, c
	ld hl, hTilesPerCycle
	sub [hl]
	ld c, a
	jr .loop

Request1bpp::
; Load 1bpp at b:de to occupy c tiles of hl.
	ldh a, [hBGMapMode]
	push af
	xor a
	ldh [hBGMapMode], a

	ldh a, [hROMBank]
	push af
	ld a, b
	rst Bankswitch

	ldh a, [hTilesPerCycle]
	push af

	ld a, $8
	ldh [hTilesPerCycle], a
	ld a, [wLinkMode]
	cp LINK_MOBILE
	jr nz, .NotMobile
	ldh a, [hMobile]
	and a
	jr nz, .NotMobile
	ld a, $6
	ldh [hTilesPerCycle], a

.NotMobile:
	ld a, e
	ld [wRequested1bppSource], a
	ld a, d
	ld [wRequested1bppSource + 1], a
	ld a, l
	ld [wRequested1bppDest], a
	ld a, h
	ld [wRequested1bppDest + 1], a
.loop
	ld a, c
	ld hl, hTilesPerCycle
	cp [hl]
	jr z, .last ; exactly one batch left: no empty request after it
	jr nc, .iterate

.last
	ld [wRequested1bpp], a
.wait
	call DelayFrame
	ld a, [wRequested1bpp]
	and a
	jr nz, .wait

	pop af
	ldh [hTilesPerCycle], a

	pop af
	rst Bankswitch

	pop af
	ldh [hBGMapMode], a
	ret

.iterate
	ldh a, [hTilesPerCycle]
	ld [wRequested1bpp], a

.wait2
	call DelayFrame
	ld a, [wRequested1bpp]
	and a
	jr nz, .wait2

	ld a, c
	ld hl, hTilesPerCycle
	sub [hl]
	ld c, a
	jr .loop

Get2bpp::
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jp nz, Request2bpp

Copy2bpp::
; copy c 2bpp tiles from b:de to hl

	push hl
	ld h, d
	ld l, e
	pop de

; bank
	ld a, b

; bc = c * $10
	push af
	swap c
	ld a, $f
	and c
	ld b, a
	ld a, $f0
	and c
	ld c, a
	pop af

	jp FarCopyBytes

Get1bpp::
	ldh a, [rLCDC]
	bit rLCDC_ENABLE, a
	jp nz, Request1bpp

Copy1bpp::
; copy c 1bpp tiles from b:de to hl

	push de
	ld d, h
	ld e, l

; bank
	ld a, b

; bc = c * $10 / 2
	push af
	ld h, 0
	ld l, c
	add hl, hl
	add hl, hl
	add hl, hl
	ld b, h
	ld c, l
	pop af

	pop hl
	jp FarCopyBytesDouble
