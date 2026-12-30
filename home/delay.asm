DelayFrame::
; Wait for one frame
	ld a, 1
	ld [wVBlankOccurred], a
	; Clear any overrun flag (LY is never $FF). Set after the wait flag,
	; so a VBlank in between can't flag a frame this wait pays for.
	ldh a, [rLY]
	ldh [hDelayFrameLY], a

; Wait for the next VBlank, halting to conserve battery
.halt
	halt ; rgbasm adds a nop after this instruction by default
	ld a, [wVBlankOccurred]
	and a
	jr nz, .halt
	ret

Delay2::
	ld c, 2

DelayFrames::
; Wait c frames
	call DelayFrame
	dec c
	jr nz, DelayFrames
	ret
