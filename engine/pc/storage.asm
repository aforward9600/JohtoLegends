; Pokémon storage system.
; Based on newbox from Polished Crystal and CrystalShireEngine.

; Boxed Pokémon are kept in two databases ("pokedb") of MONDB_ENTRIES entries.
; Boxes only contain pointers to entries: d is the database (1-2), e is the
; entry (1-MONDB_ENTRIES), or 0 for an empty slot.
; Boxes exist twice. Playing uses sNewBox*, saving copies those to sBackupNewBox*.
; Entries are never modified, and they stay in use as long as either copy refers
; to them, so that resetting always returns to the last save.

; Most functions refer to a Pokémon with b as the box and c as the slot.
; b is 0 for the party, or 1-NUM_BOXES. c starts from 1.

SwapStorageBoxSlots:
; Swaps slots de and bc. Preserves de, while bc is changed to a proper slot if c
; is 0 ("put anywhere in the party/box"), otherwise preserved. Returns in a:
; 0: Successful swap
; 1: Save is required to perform the swap
; 2: The party is full
; 3: The box is full
; 4: Doing this would remove the last healthy mon in party
; 5: Can't move a party mon to a box, because it's holding Mail
	; Check if we're moving something to where it already is.
	ld h, -1
	ld a, b
	cp d
	ld a, c
	jr nz, .not_equal
	ld h, e
	cp e
	jr nz, .not_equal
.done
	xor a
	ret

.not_equal
	; Convert destination slot 0 to a real destination, if we can.
	push de
	and a ; destination slot
	jr nz, .got_dest

	ld e, PARTY_LENGTH
	ld a, b
	and a
	jr z, .dest_loop
	ld e, MONS_PER_BOX
.dest_loop
	inc c
	call GetStorageBoxMon
	jr z, .got_dest
	ld a, c
	cp h
	jr nz, .dest_next

	; We found the source before any empty slot, so there's nothing to do.
	pop de
	jr .done

.dest_next
	cp e
	jr nz, .dest_loop

	; The party or box is full.
	pop de
	cp MONS_PER_BOX
	ld a, 2
	ret c
	inc a
	ret

.got_dest
	pop de
	push de
	push bc
	call .Swap
	pop bc
	pop de
	ret

.Swap:
	; Ensure that b <= d, so that party->box is handled the same as box->party.
	ld a, d
	cp b
	jr nc, .dont_swap
	push bc
	ld b, d
	ld c, e
	pop de
.dont_swap
	ld a, d
	and a
	jp z, .party_swap
	ld a, b
	and a
	jp nz, .box_swap

	; We're swapping party slot bc with box slot de.
	push de
	push bc
	ld a, c
	dec a
	ld [wCurPartyMon], a

	; This also loads the party mon to wBufferMon.
	call GetStorageBoxMon
	jr z, .not_last_healthy

	; Mail can't be stored.
	ld a, [wBufferMonItem]
	ld d, a
	farcall ItemIsMail
	ld a, 5
	jr c, .pop_bcde_and_return

	; Check if it's our last healthy mon.
	farcall CheckCurPartyMonFainted
	jr nc, .not_last_healthy

	; This is fine if we're getting a healthy mon in return.
	pop bc
	pop de
	push de
	push bc
	push bc
	ld b, d
	ld c, e
	call GetStorageBoxMon
	jr z, .no_boxmon
	ld hl, wBufferMonHP
	ld a, [hli]
	or [hl]
.no_boxmon
	pop bc

	; Load the party mon again.
	push af
	call GetStorageBoxMon
	pop af
	jr nz, .not_last_healthy

	ld a, 4
.pop_bcde_and_return
	pop bc
	pop de
	ret

.not_last_healthy
	pop bc

	; Allocate a new entry, unless the party slot is empty.
	ld de, 0
	ld a, [wBufferMonSlot]
	and a
	call nz, NewStoragePointer
	jr nc, .found_entry

	; There are no free entries left until the game is saved.
	pop de
	ld a, 1
	ret

.found_entry
	call AddStorageMon

	; Write the new pointer to the box, and what it replaced to the party.
	pop hl ; box slot
	push bc ; party slot
	ld b, h
	ld c, l
	push de ; new pointer
	call GetStorageBoxPointer
	ld h, d
	ld l, e
	pop de
	push hl ; previous pointer
	call SetStorageBoxPointer
	pop de
	pop bc
	call SetStorageBoxPointer
	xor a
	ret

.party_swap
	; Placing a mon in an empty party slot moves it to the end of the party.
	ld a, [wPartyCount]
	cp c
	jr c, .party_shift
	cp e
	jr c, .party_shift_other
	call SwapPartyMons
	xor a
	ret

.party_shift
	ld c, e
.party_shift_other
	call ShiftPartySlotToEnd
	xor a
	ret

.box_swap
	push de
	call GetStorageBoxPointer
	pop hl ; slot de
	push bc
	ld b, h
	ld c, l
	push de ; pointer from bc
	call GetStorageBoxPointer
	ld h, d
	ld l, e
	pop de
	push hl ; pointer from de
	call SetStorageBoxPointer
	pop de
	pop bc
	call SetStorageBoxPointer
	xor a
	ret

SwapPartyMonMail:
; Swaps the Mail of party slots c and e. Preserves bc, de, hl.
	push hl
	push de
	push bc
	dec c
	dec e
	ld d, c
	jr DoMailSwap

SwapPartyMons:
; Swaps party slots c and e. Preserves bc, de, hl.
	push hl
	push de
	push bc
	dec c
	dec e
	ld d, c

	ld hl, wPartyMon1
	ld bc, PARTYMON_STRUCT_LENGTH
	call DoPartySwap
	ld hl, wPartyMonNicknames
	ld bc, MON_NAME_LENGTH
	call DoPartySwap
	ld hl, wPartyMonOT
	ld bc, NAME_LENGTH
	call DoPartySwap
	ld hl, wPartySpecies
	ld bc, 1
	call DoPartySwap
	; fallthrough

DoMailSwap:
	ld a, BANK(sPartyMail)
	call OpenSRAM
	ld hl, sPartyMail
	ld bc, MAIL_STRUCT_LENGTH
	call DoPartySwap
	pop bc
	pop de
	pop hl
	jp CloseSRAM

DoPartySwap:
; Swaps bc bytes between hl + d * bc and hl + e * bc. Preserves de.
	push de
	push hl
	ld a, d
	call AddNTimes
	ld a, e
	ld d, h
	ld e, l
	pop hl
	call AddNTimes
	call SwapBytes
	pop de
	ret

NewStorageBoxPointer:
; Sets bc to an empty box slot and de to an unused entry, starting from the
; current box. Preserves wBufferMon. Returns:
; nc|z:  The current box has space
; nc|nz: The current box is full, space was found elsewhere
; c|z:   Every box is full
; c|nz:  There's an empty slot, but no unused entry until the game is saved
	ld a, [wCurBox]
	inc a
	ld b, a
	ld d, NUM_BOXES
.box_loop
	ld c, 1
.slot_loop
	push de
	call GetStorageBoxPointer
	ld a, e
	pop de
	and a
	jr z, .found_slot
	ld a, c
	inc c
	cp MONS_PER_BOX
	jr nz, .slot_loop
	ld a, b
	inc b
	cp NUM_BOXES
	jr nz, .dont_wrap
	ld b, 1
.dont_wrap
	dec d
	jr nz, .box_loop
	scf
	ret

.found_slot
	call NewStoragePointer
	jr nc, .found_entry
	or 1
	scf
	ret

.found_entry
	ld a, [wCurBox]
	inc a
	cp b
	ret z
	or 1
	ret

NewStoragePointer:
; Sets de to an unused entry. Returns carry if there is none.
; Preserves bc, hl and wBufferMon.
	call .Find
	ret nc
	call FlushStorageSystem
	; fallthrough
.Find:
	ld d, 1
.db_loop
	ld e, 1
.entry_loop
	call IsStorageUsed
	jr z, .found
	inc e
	ld a, e
	cp MONDB_ENTRIES + 1
	jr nz, .entry_loop
	inc d
	ld a, d
	cp 3
	jr nz, .db_loop
	scf
	ret
.found
	and a
	ret

FlushStorageSystem:
; Frees entries that no box refers to. This must run before using the storage
; system after loading a game. Preserves all registers except af.
	push hl
	push de
	push bc

	ldh a, [rSVBK]
	push af
	ld a, BANK(wPokeDBUsedEntries)
	ldh [rSVBK], a
	ld hl, wPokeDBUsedEntries
	ld bc, wPokeDBUsedEntriesEnd - wPokeDBUsedEntries
	xor a
	call ByteFill
	pop af
	ldh [rSVBK], a

	; The backup boxes come right after the regular ones.
	ld b, 1
.box_loop
	ld c, 1
.slot_loop
	call GetStorageBoxPointer
	call SetStorageAllocationFlag ; does nothing for empty slots
	ld a, c
	inc c
	cp MONS_PER_BOX
	jr nz, .slot_loop
	ld a, b
	inc b
	cp NUM_BOXES * 2
	jr nz, .box_loop

	pop bc
	pop de
	pop hl
	ret

OpenStorageBox:
; Opens SRAM and points hl to box b. Preserves bc and de.
	ld a, BANK(sNewBox1)
	call OpenSRAM
	push bc
	ld a, b
	dec a
	ld hl, sNewBox1
	ld bc, NEWBOX_LENGTH
	call AddNTimes
	pop bc
	ret

GetFlagAddress:
; Points hl to the byte with flag c (from 0) in flag array hl, with its mask in a.
; Clobbers bc.
	ld a, c
	and %111
	inc a
	ld b, a
	push bc
	srl c
	srl c
	srl c
	ld b, 0
	add hl, bc
	pop bc
	xor a
	scf
.loop
	rla
	dec b
	jr nz, .loop
	ret

GetStorageBoxPointer:
; Returns the pointer in box b, slot c in de. Preserves bc and hl.
	; The party doesn't have pointers.
	ld a, b
	and a
.crash
	jr z, .crash

	push hl
	push bc
	call OpenStorageBox
	dec c
	ld b, 0
	push hl
	add hl, bc
	ld e, [hl]
	pop hl
	ld a, c
	ld c, NEWBOX_BANKS
	add hl, bc
	ld c, a
	call GetFlagAddress
	ld d, 1
	and [hl]
	jr z, .got_database
	inc d
.got_database
	pop bc
	pop hl
	jp CloseSRAM

UpdateStorageBoxMonFromTemp:
; Writes wBufferMon back to where it was loaded from. Returns z if successful,
; or nz if a new entry was needed and there is none until the game is saved.
	ld a, [wBufferMonSlot]
	ld c, a
	ld a, [wBufferMonBox]
	ld b, a
	and a
	jr nz, .box
	call CopyBetweenPartyAndTemp
	xor a
	ret

.box
	; Empty the slot before looking for an entry. This ensures that further
	; updates of the same mon can reuse the entry that the first one took.
	call GetStorageBoxPointer
	push de
	ld e, 0
	call SetStorageBoxPointer
	call NewStoragePointer
	jr nc, .found_entry
	pop de
	call SetStorageBoxPointer
	or 1
	ret

.found_entry
	call AddStorageMon
	call SetStorageBoxPointer
	pop de
	xor a
	ret

RemoveStorageBoxMon:
; Removes the mon in box b, slot c.
	ld e, 0
	; fallthrough
SetStorageBoxPointer:
; Sets box b, slot c to pointer de. For the party, this loads the entry to the
; slot, or removes the mon in the slot if the pointer is empty.
; Preserves bc, de, hl, but not wBufferMon.
	push hl
	push de
	push bc
	ld a, b
	and a
	jr z, .party

	call OpenStorageBox
	dec c
	ld b, 0
	push hl
	add hl, bc
	ld [hl], e
	pop hl
	ld a, c
	ld c, NEWBOX_BANKS
	add hl, bc
	ld c, a
	call GetFlagAddress
	dec d
	jr z, .database_1
	or [hl]
	jr .got_flags
.database_1
	cpl
	and [hl]
.got_flags
	ld [hl], a
	call CloseSRAM
	jr .done

.party
	call GetStorageMon
	jr nz, .not_empty

	; Removing an already empty slot does nothing.
	ld a, [wPartyCount]
	cp c
	jr c, .done
	call ShiftPartySlotToEnd
	ld hl, wPartyCount
	dec [hl]
	jr .terminate

.not_empty
	; A mon placed in an empty slot goes to the end of the party.
	ld a, [wPartyCount]
	cp c
	jr nc, .got_slot
	inc a
	ld c, a
	ld [wPartyCount], a
.got_slot
	ld b, 0
	call CopyBetweenPartyAndTemp

.terminate
	ld a, [wPartyCount]
	ld c, a
	ld b, 0
	ld hl, wPartySpecies
	add hl, bc
	ld [hl], -1
.done
	pop bc
	pop de
	pop hl
	ret

ShiftPartySlotToEnd:
; Moves party slot c to the end of the party. Clobbers c and e.
	ld a, [wPartyCount]
	cp c
	ret z
	ld e, c
	inc c
	call SwapPartyMons
	jr ShiftPartySlotToEnd

CopyBetweenPartyAndTemp:
; Copies between party slot c and wBufferMon. Clobbers all registers.
; This doesn't update the party count.
; If bit 0 of b is set, copies from the party, otherwise to the party.
; If bit 7 of b is set, uses the opponent's party.
	assert wOTPartySpecies - wOTPartyMons == wPartySpecies - wPartyMons
	assert wOTPartyMonOT - wOTPartyMons == wPartyMonOT - wPartyMons
	assert wOTPartyMonNicknames - wOTPartyMons == wPartyMonNicknames - wPartyMons
	dec c
	ld hl, wPartyMon1
	ld de, wBufferMon
	ld a, PARTYMON_STRUCT_LENGTH
	call .Copy
	ld hl, wPartyMonNicknames
	ld de, wBufferMonNick
	ld a, MON_NAME_LENGTH
	call .Copy
	ld hl, wPartyMonOT
	ld de, wBufferMonOT
	ld a, NAME_LENGTH
	call .Copy
	ld hl, wPartySpecies
	ld de, wBufferMonAltSpecies
	ld a, 1
	; fallthrough
.Copy:
; Copies a bytes between hl + c * a and de. Preserves bc.
	push bc
	bit 7, b
	jr z, .got_party
	push bc
	ld bc, wOTPartyMons - wPartyMons
	add hl, bc
	pop bc
.got_party
	push bc
	ld b, 0
	push af
	ld a, c
	pop bc
	ld c, b
	ld b, 0
	call AddNTimes
	pop af ; b from before
	rra
	call nc, SwapHLDE
	call CopyBytes
	pop bc
	ret

AddStorageMon:
; Writes wBufferMon to entry de, which must be unused. Does nothing if the
; pointer is empty. Preserves bc, de, hl and wBufferMon.
	ld a, e
	and a
	ret z
	call IsStorageUsed
.crash
	jr nz, .crash
	call SetStorageAllocationFlag

	push hl
	push de
	push bc
	push de
	farcall EncodeBufferMon
	pop de
	call OpenPokeDB
	ld d, h
	ld e, l
	ld hl, wEncodedBufferMon
	ld bc, SAVEMON_STRUCT_LENGTH
	call CopyBytes
	call CloseSRAM
	farcall DecodeBufferMon
	pop bc
	pop de
	pop hl
	ret

OpenPokeDB:
; Opens SRAM and points hl to entry de.
	ld hl, .Database1
	dec d
	jr z, .got_database
	ld hl, .Database2
.got_database
	ld a, e
	dec a
.loop
	ld c, a
	sub [hl]
	inc hl
	jr c, .found
	inc hl
	inc hl
	inc hl
	jr .loop
.found
	ld a, [hli]
	call OpenSRAM
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, c
	ld bc, SAVEMON_STRUCT_LENGTH
	jp AddNTimes

pokedb_section: MACRO ; entries, label
	db \1
	dba \2
ENDM

.Database1:
	assert MONDB_ENTRIES_1A + MONDB_ENTRIES_1B + MONDB_ENTRIES_1C == MONDB_ENTRIES
	pokedb_section MONDB_ENTRIES_1A, sPokeDB1A
	pokedb_section MONDB_ENTRIES_1B, sPokeDB1B
	pokedb_section MONDB_ENTRIES_1C, sPokeDB1C
.Database2:
	assert MONDB_ENTRIES_2A + MONDB_ENTRIES_2B == MONDB_ENTRIES
	pokedb_section MONDB_ENTRIES_2A, sPokeDB2A
	pokedb_section MONDB_ENTRIES_2B, sPokeDB2B

EnsureStorageSpace:
; Returns z if at least a entries are unused. Flushing is slow, so avoid it
; unless it's needed.
	ld b, a
	call _CheckFreeDatabaseEntries
	cp b
	sbc a
	ret z
	call CheckFreeDatabaseEntries
	cp b
	sbc a
	ret

GetFreeStorageSpace:
; Returns in c how many more mons can be stored, or 255 if there's space for more.
	ld e, 0
	ld b, 1
.box_loop
	ld c, 1
.slot_loop
	push de
	call GetStorageBoxPointer
	ld a, e
	pop de
	and a
	jr nz, .next
	inc e
	jr nz, .next
	dec e
.next
	ld a, c
	inc c
	cp MONS_PER_BOX
	jr nz, .slot_loop
	ld a, b
	inc b
	cp NUM_BOXES
	jr nz, .box_loop

	; Each of them also needs an unused entry.
	call CheckFreeDatabaseEntries
	ld c, a
	cp e
	ret c
	ld c, e
	ret

CheckFreeDatabaseEntries:
; Returns the number of unused entries in a, or 255 if there are more.
; Preserves bc, de, hl.
	call FlushStorageSystem
	; fallthrough
_CheckFreeDatabaseEntries:
	push hl
	push de
	push bc
	ldh a, [rSVBK]
	push af
	ld a, BANK(wPokeDBUsedEntries)
	ldh [rSVBK], a
	ld hl, wPokeDBUsedEntries
	ld de, 0
	ld c, wPokeDBUsedEntriesEnd - wPokeDBUsedEntries
.byte_loop
	ld a, [hli]
	ld b, 8
.bit_loop
	add a
	jr c, .used
	inc de
.used
	dec b
	jr nz, .bit_loop
	dec c
	jr nz, .byte_loop
	pop af
	ldh [rSVBK], a
	ld a, d
	and a
	ld a, e
	jr z, .got_count
	ld a, 255
.got_count
	pop bc
	pop de
	pop hl
	ret

IsStorageUsed:
; Returns z if entry de is unused, or if the pointer is empty.
; Preserves bc, de, hl.
	ld a, e
	and a
	ret z
	push hl
	push de
	push bc
	call GetStorageAllocationFlag
	and [hl]
	jr FinishStorageAllocationFlag

SetStorageAllocationFlag:
; Marks entry de as used. Does nothing if the pointer is empty.
; Preserves bc, de, hl.
	ld a, e
	and a
	ret z
	push hl
	push de
	push bc
	call GetStorageAllocationFlag
	or [hl]
	ld [hl], a
	; fallthrough
FinishStorageAllocationFlag:
	ld c, a
	ld a, b
	ldh [rSVBK], a
	ld a, c
	and a
	pop bc
	pop de
	pop hl
	ret

GetStorageAllocationFlag:
; Points hl to the byte with the flag for entry de, with its mask in a.
; Switches WRAM bank, and returns the previous one in b.
	ld hl, wPokeDB1UsedEntries
	dec d
	jr z, .got_database
	ld hl, wPokeDB2UsedEntries
.got_database
	ld c, e
	dec c
	call GetFlagAddress
	ld c, a
	ldh a, [rSVBK]
	ld b, a
	ld a, BANK(wPokeDBUsedEntries)
	ldh [rSVBK], a
	ld a, c
	ret

GetStorageBoxMon:
; Loads the mon in box b, slot c to wBufferMon. The opponent's party is box $80.
; Returns z if the slot is empty, otherwise nz. Returns carry for a Bad Egg.
; Preserves bc, de, hl.
	xor a
	ld [wBufferMonSlot], a
	ld a, b
	ld [wBufferMonBox], a
	and $7f
	jr z, .party
	push de
	call GetStorageBoxPointer
	call GetStorageMon
	pop de
	ret z
	ld a, c
	ld [wBufferMonSlot], a
	ret

.party
	ld a, [wPartyCount]
	bit 7, b
	jr z, .got_count
	ld a, [wOTPartyCount]
.got_count
	cp c
	jr nc, .not_empty
	xor a
	ret

.not_empty
	ld a, c
	ld [wBufferMonSlot], a
	push hl
	push de
	push bc
	inc b ; copy from the party
	call CopyBetweenPartyAndTemp
	ld a, [wBufferMonCaughtTime]
	ld [wBufferMonForm], a
	ld a, [wBufferMonSpecies]
	ld [wCurSpecies], a
	call GetBaseData
	pop bc
	pop de
	pop hl
	or 1
	ret

GetStorageMon:
; Loads entry de to wBufferMon.
; Returns z if it's unused, otherwise nz. Returns carry for a Bad Egg.
; Preserves bc, de, hl.
	call ReadStorageMon
	ret z
	push hl
	push de
	push bc
	farcall DecodeBufferMon
	pop bc
	pop de
	pop hl
	ret

PeekStorageBoxMon:
; Copies the mon in box b, slot c to wEncodedBufferMon without decoding it. This
; is much faster than GetStorageBoxMon, so use it to search through all boxes.
; It doesn't check for Bad Eggs, so use GetStorageBoxMon for the mons you find.
; Returns z if the slot is empty. Preserves bc, de, hl.
	push de
	call GetStorageBoxPointer
	call ReadStorageMon
	pop de
	ret

ReadStorageMon:
; Copies entry de to wEncodedBufferMon. Returns z if it's unused, otherwise nz|nc.
; Preserves bc, de, hl.
	call IsStorageUsed
	ret z
	push hl
	push de
	push bc
	call OpenPokeDB
	ld de, wEncodedBufferMon
	ld bc, SAVEMON_STRUCT_LENGTH
	call CopyBytes
	call CloseSRAM
	pop bc
	pop de
	pop hl
	or 1
	ret

PrevStorageBoxMon:
; Loads the closest mon before the one in wBufferMon.
; Returns z, without changing wBufferMonSlot, if there is none.
	push bc
	ld a, [wBufferMonBox]
	ld b, a
	ld a, [wBufferMonSlot]
	ld c, a
	push af
.loop
	dec c
	jr z, RestoreStorageBoxSlot
	call GetStorageBoxMon
	jr z, .loop
	jr FoundStorageBoxMon

NextStorageBoxMon:
; Loads the closest mon after the one in wBufferMon.
; Returns z, without changing wBufferMonSlot, if there is none.
	push bc
	ld a, [wBufferMonBox]
	ld b, a
	ld a, [wBufferMonSlot]
	ld c, a
	push af
.loop
	ld a, c
	inc c
	cp MONS_PER_BOX
	jr z, RestoreStorageBoxSlot
	call GetStorageBoxMon
	jr z, .loop
	; fallthrough
FoundStorageBoxMon:
	pop bc
	pop bc
	ret

RestoreStorageBoxSlot:
	pop af
	ld [wBufferMonSlot], a
	pop bc
	xor a
	ret

InitializeBoxes:
; Sets up empty boxes with default names and themes for a new game.
	; The previous game can still be continued if this one is never saved, so
	; don't leave it relying on the regular boxes.
	call FinishStorageSave

	ld b, 1
.box_loop
	call OpenStorageBox
	push bc
	push hl
	ld bc, NEWBOX_NAME
	xor a
	call ByteFill
	ld bc, BOX_NAME_LENGTH
	ld a, "@"
	call ByteFill
	pop hl
	ld bc, NEWBOX_NAME
	add hl, bc
	pop bc
	push hl
	ld de, .Box
	call CopyName2
	dec hl
	ld a, b
	ld c, "0" - 1
.tens_loop
	inc c
	sub 10
	jr nc, .tens_loop
	; Adding 10 gives the last digit, and adding "0" its character.
	assert LOW("0") == LOW(-10)
	ld d, a
	ld a, c
	cp "0"
	jr z, .got_tens
	ld [hli], a
.got_tens
	ld [hl], d
	ld hl, DefaultBoxThemes - 1
	ld e, b
	ld d, 0
	add hl, de
	ld a, [hl]
	pop hl
	ld de, NEWBOX_THEME - NEWBOX_NAME
	add hl, de
	ld [hl], a
	ld a, b
	inc b
	cp NUM_BOXES
	jr nz, .box_loop

	; SRAM is filled with garbage if this is a new cartridge. Make sure that
	; the backup boxes don't refer to entries that don't exist.
.backup_loop
	call OpenStorageBox
	ld c, MONS_PER_BOX
.entry_loop
	ld a, [hl]
	cp MONDB_ENTRIES + 1
	jr c, .valid
	xor a
.valid
	ld [hli], a
	dec c
	jr nz, .entry_loop
	ld a, b
	inc b
	cp NUM_BOXES * 2
	jr nz, .backup_loop
	call CloseSRAM
	jp FlushStorageSystem

.Box:
if DEF(_FRENCH)
	db "Boîte@"
else
	db "Box@"
endc

INCLUDE "data/pc/default_box_themes.asm"

GetBoxTheme:
; Returns the theme of the current box in a.
	call GetBoxThemeAddress
	ld a, [hl]
	jp CloseSRAM

SetBoxTheme:
; Sets the theme of the current box to a.
	push af
	call GetBoxThemeAddress
	pop af
	ld [hl], a
	jp CloseSRAM

GetBoxThemeAddress:
	ld a, [wCurBox]
	inc a
	ld b, a
	call OpenStorageBox
	ld bc, NEWBOX_THEME
	add hl, bc
	ret

GetCurBoxName:
; Copies the name of the current box to wStringBuffer1.
	ld a, [wCurBox]
	inc a
	ld b, a
	; fallthrough
GetStorageBoxName:
; Copies the name of box b to wStringBuffer1.
	call GetBoxNameAddress
	ld de, wStringBuffer1
	ld bc, BOX_NAME_LENGTH
	call CopyBytes
	ld a, "@"
	ld [de], a
	jp CloseSRAM

SetStorageBoxName:
; Copies the name in wStringBuffer1 to box b.
	call GetBoxNameAddress
	ld d, h
	ld e, l
	ld hl, wStringBuffer1
	ld bc, BOX_NAME_LENGTH
	call CopyBytes
	jp CloseSRAM

GetBoxNameAddress:
	call OpenStorageBox
	ld bc, NEWBOX_NAME
	add hl, bc
	ret

CurBoxFullCheck:
; Call this after adding a mon to storage, with its box in wBufferMonBox.
; Returns z if it went to the current box. Otherwise, changes the current box to
; the one it went to, and returns nz with the previous one's name in
; wStringBuffer1.
	ld a, [wBufferMonBox]
	and a
	ret z
	dec a
	ld b, a
	ld a, [wCurBox]
	cp b
	ret z
	push bc
	call GetCurBoxName
	pop bc
	ld a, b
	ld [wCurBox], a
	or 1
	ret

; Saving

; Boxes must match the rest of the save. The order of saving has to be:
; - Write the main save, except for its checksum
; - StartStorageSave
; - Write the checksum of the main save
; - SaveStorageSystem
; If this is interrupted while the main save is valid, LoadStorageSystem does the
; last step.

StartStorageSave:
	ld a, BANK(sStorageSavePhase)
	call OpenSRAM
	ld a, STORAGE_SAVE_STARTED
	ld [sStorageSavePhase], a
	jp CloseSRAM

LoadStorageSystem:
; Call this after loading a valid main save.
	call FinishStorageSave
	ld hl, sBackupNewBox1
	ld de, sNewBox1
	call CopyStorageSystem
	jp FlushStorageSystem

FinishStorageSave:
; Copies the boxes if saving was interrupted before that was done.
	ld a, BANK(sStorageSavePhase)
	call OpenSRAM
	ld a, [sStorageSavePhase]
	call CloseSRAM
	cp STORAGE_SAVE_STARTED
	ret nz
	; fallthrough
SaveStorageSystem:
	ld hl, sNewBox1
	ld de, sBackupNewBox1
	call CopyStorageSystem
	ld a, BANK(sStorageSavePhase)
	call OpenSRAM
	xor a
	ld [sStorageSavePhase], a
	jp CloseSRAM

CopyStorageSystem:
	ld a, BANK(sNewBox1)
	call OpenSRAM
	ld bc, NEWBOX_LENGTH * NUM_BOXES
	call CopyBytes
	jp CloseSRAM
