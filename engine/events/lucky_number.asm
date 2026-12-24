CheckForLuckyNumberWinners:
	xor a
	ld [wScriptVar], a
	ld a, [wPartyCount]
	and a
	ret z
	ld d, a
	ld hl, wPartyMon1ID
	ld bc, wPartySpecies
.PartyLoop:
	ld a, [bc]
	inc bc
	cp EGG
	call nz, .CompareLuckyNumberToMonID
	push bc
	ld bc, PARTYMON_STRUCT_LENGTH
	add hl, bc
	pop bc
	dec d
	jr nz, .PartyLoop

	; de is the box and slot of the best match, or 0 if it's in the party.
	; Going through the boxes can change species IDs, so load it again at the end.
	ld de, 0
	ld b, 1
.BoxLoop:
	ld c, 1
.BoxMonLoop:
	; There can't be a match unless the last two digits are the same. Checking
	; this first avoids a long wait.
	farcall PeekStorageBoxMon
	jr z, .SkipBoxMon
	push bc
	ld hl, wLuckyIDNumber
	call .GetLastTwoDigits
	ld b, a
	ld hl, wEncodedBufferMon + SAVEMON_ID
	call .GetLastTwoDigits
	cp b
	pop bc
	jr nz, .SkipBoxMon

	farcall GetStorageBoxMon
	jr c, .SkipBoxMon ; Bad Egg
	ld a, [wBufferMonAltSpecies]
	cp EGG
	jr z, .SkipBoxMon
	ld hl, wBufferMonID
	call .CompareLuckyNumberToMonID ; sets wScriptVar appropriately
	jr nc, .SkipBoxMon
	ld d, b
	ld e, c

.SkipBoxMon:
	ld a, c
	inc c
	cp MONS_PER_BOX
	jr nz, .BoxMonLoop
	ld a, b
	inc b
	cp NUM_BOXES
	jr nz, .BoxLoop

	ld a, [wScriptVar]
	and a
	ret z ; found nothing
	push de
	farcall StubbedTrainerRankings_LuckyNumberShow
	pop bc
	ld hl, .FoundPartymonText
	ld a, b
	and a
	jr z, .print
	farcall GetStorageBoxMon
	ld a, [wBufferMonSpecies]
	ld [wCurPartySpecies], a
	ld hl, .FoundBoxmonText
.print
	ld a, [wCurPartySpecies]
	ld [wNamedObjectIndexBuffer], a
	push hl
	call GetPokemonName
	pop hl
	jp PrintText

.GetLastTwoDigits:
; Returns the big-endian number at hl modulo 100 in a. Preserves b and de.
	ld a, [hli]
	ld l, [hl]
	ld h, a
	xor a
	ld c, 16
.digits_loop
	add hl, hl
	rla
	cp 100
	jr c, .digits_next
	sub 100
.digits_next
	dec c
	jr nz, .digits_loop
	ret

.CompareLuckyNumberToMonID:
	push bc
	push de
	push hl
	ld d, h
	ld e, l
	ld hl, wBuffer1
	lb bc, PRINTNUM_LEADINGZEROS | 2, 5
	call PrintNum
	ld hl, wLuckyNumberDigitsBuffer
	ld de, wLuckyIDNumber
	lb bc, PRINTNUM_LEADINGZEROS | 2, 5
	call PrintNum
	ld b, 5
	ld c, 0
	ld hl, wLuckyNumberDigitsBuffer + 4
	ld de, wBuffer1 + 4
.loop
	ld a, [de]
	cp [hl]
	jr nz, .done
	dec de
	dec hl
	inc c
	dec b
	jr nz, .loop

.done
	pop hl
	push hl
	ld de, -6
	add hl, de
	ld a, [hl]
	pop hl
	pop de
	push af
	ld a, c
	ld b, 1
	cp 5
	jr z, .okay
	ld b, 2
	cp 3
	jr nc, .okay
	ld b, 3
	cp 2
	jr nz, .nomatch

.okay
	inc b
	ld a, [wScriptVar]
	and a
	jr z, .bettermatch
	cp b
	jr c, .nomatch

.bettermatch
	dec b
	ld a, b
	ld [wScriptVar], a
	pop bc
	ld a, b
	ld [wCurPartySpecies], a
	pop bc
	scf
	ret

.nomatch
	pop bc
	pop bc
	and a
	ret

.FoundPartymonText:
	; Congratulations! We have a match with the ID number of @  in your party.
	text_far UnknownText_0x1c1261
	text_end

.FoundBoxmonText:
	; Congratulations! We have a match with the ID number of @  in your PC BOX.
	text_far UnknownText_0x1c12ae
	text_end

PrintTodaysLuckyNumber:
	ld hl, wStringBuffer3
	ld de, wLuckyIDNumber
	lb bc, PRINTNUM_LEADINGZEROS | 2, 5
	call PrintNum
	ld a, "@"
	ld [wStringBuffer3 + 5], a
	ret
