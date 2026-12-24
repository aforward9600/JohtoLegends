; overworld_sprite struct members (see data/sprites.asm)
	const_def
	const SPRITEDATA_ADDR    ; 0
	const SPRITEDATA_ADDR_HI ; 1
	const SPRITEDATA_SIZE    ; 2
	const SPRITEDATA_BANK    ; 3
	const SPRITEDATA_TYPE    ; 4
	const SPRITEDATA_PALETTE ; 5
NUM_SPRITEDATA_FIELDS EQU const_value

; sprite types
	const_def 1
	const WALKING_SPRITE  ; 1
	const STANDING_SPRITE ; 2
	const STILL_SPRITE    ; 3
	const POKEMON_SPRITE  ; 4

; overworld object palettes (see engine/gfx/dynamic_pals.asm)
; MapObjectPals indexes (see gfx/overworld/npc_sprites.pal)
; Effects whose OAM uses a fixed OBJ palette pin PAL_OW_RED to PAL_OW_ROCK
; into the OBJ palette of the same number.
	const_def
	const PAL_OW_RED    ; 00
	const PAL_OW_BLUE   ; 01
	const PAL_OW_GREEN  ; 02
	const PAL_OW_BROWN  ; 03
	const PAL_OW_PINK   ; 04
	const PAL_OW_SILVER ; 05
	const PAL_OW_TREE   ; 06
	const PAL_OW_ROCK   ; 07
	const PAL_OW_PURPLE ; 08
	const PAL_OW_GRAY   ; 09
	const PAL_OW_TEAL   ; 0a
	const PAL_OW_YELLOW ; 0b
	const PAL_OW_ORANGE ; 0c
	const PAL_OW_AZURE  ; 0d
	const PAL_OW_WHITE  ; 0e
	const PAL_OW_BLACK  ; 0f
NUM_OW_TIME_OF_DAY_PALS EQU const_value
; copies of the map's BG palettes
FIRST_COPY_BG_PAL EQU const_value
	const COPY_BG_GRAY   ; 10
	const COPY_BG_RED    ; 11
	const COPY_BG_GREEN  ; 12
	const COPY_BG_WATER  ; 13
	const COPY_BG_YELLOW ; 14
	const COPY_BG_BROWN  ; 15
	const COPY_BG_ROOF   ; 16
	const COPY_BG_TEXT   ; 17
NUM_OW_PALS EQU const_value

NUM_OBJ_PALS EQU 8

; object_event colors, and SetPlayerPalette values: PAL_OW_* + 1
; (0 is the sprite's default palette)
npc_pal: MACRO
PAL_NPC_\1 EQU PAL_OW_\1 + 1
ENDM
	npc_pal RED
	npc_pal BLUE
	npc_pal GREEN
	npc_pal BROWN
	npc_pal PINK
	npc_pal SILVER
	npc_pal TREE
	npc_pal ROCK
	npc_pal PURPLE
	npc_pal GRAY
	npc_pal TEAL
	npc_pal YELLOW
	npc_pal ORANGE
	npc_pal AZURE
	npc_pal WHITE
	npc_pal BLACK
PAL_NPC_COPY_BG_GRAY   EQU COPY_BG_GRAY + 1
PAL_NPC_COPY_BG_RED    EQU COPY_BG_RED + 1
PAL_NPC_COPY_BG_GREEN  EQU COPY_BG_GREEN + 1
PAL_NPC_COPY_BG_WATER  EQU COPY_BG_WATER + 1
PAL_NPC_COPY_BG_YELLOW EQU COPY_BG_YELLOW + 1
PAL_NPC_COPY_BG_BROWN  EQU COPY_BG_BROWN + 1
PAL_NPC_COPY_BG_ROOF   EQU COPY_BG_ROOF + 1
PAL_NPC_COPY_BG_TEXT   EQU COPY_BG_TEXT + 1
