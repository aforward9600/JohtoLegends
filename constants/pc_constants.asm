; Newbox storage system (see engine/pc/storage.asm)

; Each pokedb holds this many entries. Entries are numbered from 1, so this has
; to stay below 256, and it must be a multiple of 8.
MONDB_ENTRIES   EQU 240
; Each pokedb is split between SRAM banks. These have to add up to MONDB_ENTRIES.
MONDB_ENTRIES_1A EQU 170
MONDB_ENTRIES_1B EQU 43
MONDB_ENTRIES_1C EQU 27
MONDB_ENTRIES_2A EQU 170
MONDB_ENTRIES_2B EQU 70

; newbox struct members (see macros/wram.asm)
NEWBOX_ENTRIES EQU 0
NEWBOX_BANKS   EQU MONS_PER_BOX
NEWBOX_NAME    EQU NEWBOX_BANKS + (MONS_PER_BOX + 7) / 8
NEWBOX_THEME   EQU NEWBOX_NAME + BOX_NAME_LENGTH
NEWBOX_LENGTH  EQU NEWBOX_THEME + 1

; savemon struct members (see macros/wram.asm)
SAVEMON_SPECIES_LOW    EQU 0
SAVEMON_ITEM           EQU 1
SAVEMON_MOVES_LOW      EQU 2
SAVEMON_ID             EQU 6
SAVEMON_EXP            EQU 8 ; the most significant bit is set for eggs
SAVEMON_EVS            EQU 11
SAVEMON_CAUGHTTIME     EQU 17 ; also gender, shininess and form
SAVEMON_ABILITY        EQU 18
; identical to party_struct before this point
SAVEMON_DVS            EQU 19
SAVEMON_MOVES_HIGH     EQU 21 ; bits 6-7 are PP Ups
SAVEMON_HAPPINESS      EQU 25
SAVEMON_PKRUS          EQU 26
SAVEMON_CAUGHTLEVEL    EQU 27
SAVEMON_CAUGHTLOCATION EQU 28
SAVEMON_LEVEL          EQU 29
SAVEMON_SPECIES_HIGH   EQU 30
SAVEMON_NICKNAME       EQU 31
SAVEMON_OT             EQU SAVEMON_NICKNAME + MON_NAME_LENGTH - 1
SAVEMON_STRUCT_LENGTH  EQU SAVEMON_OT + PLAYER_NAME_LENGTH - 1

SAVEMON_EGG_F EQU 7

; sStorageSavePhase values
STORAGE_SAVE_STARTED EQU 1

; Names are stored as 7-bit characters, so these three characters below $80 are
; replaced with textbox border characters, which can't be part of a name.
SAVEMON_SPACE EQU "┌"
SAVEMON_END   EQU "─"
SAVEMON_NULL  EQU "┐"

; storage system screen (see engine/pc/bills_pc_ui.asm)
BILLS_PC_LCD_CODE_LENGTH EQU 209
BILLS_PC_ITEM_NAME_TILES EQU 10

; box themes
	const_def
	const THEME_POKEDEX
	const THEME_POKEGEAR_M
	const THEME_POKEGEAR_F
	const THEME_PACK_M
	const THEME_PACK_F
	const THEME_TRAINER_CARD_M
	const THEME_TRAINER_CARD_F
	const THEME_NORMAL
	const THEME_FIGHTING
	const THEME_FLYING
	const THEME_POISON
	const THEME_GROUND
	const THEME_ROCK
	const THEME_BUG
	const THEME_GHOST
	const THEME_STEEL
	const THEME_FIRE
	const THEME_WATER
	const THEME_GRASS
	const THEME_ELECTRIC
	const THEME_PSYCHIC
	const THEME_ICE
	const THEME_DRAGON
	const THEME_DARK
NUM_BILLS_PC_THEMES EQU const_value
