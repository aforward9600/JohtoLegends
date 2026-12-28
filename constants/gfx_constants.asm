TILE_WIDTH EQU 8 ; pixels
LEN_1BPP_TILE EQU 1 * TILE_WIDTH ; bytes
LEN_2BPP_TILE EQU 2 * TILE_WIDTH ; bytes

NUM_PAL_COLORS EQU 4
PAL_COLOR_SIZE EQU 2
PALETTE_SIZE EQU NUM_PAL_COLORS * PAL_COLOR_SIZE

PALRGB_WHITE EQUS "palred 31 + palgreen 31 + palblue 31" ; $7fff
PALRGB_NIGHT EQUS "palred 15 + palgreen 15 + palblue 20"

SCREEN_WIDTH  EQU 20 ; tiles
SCREEN_HEIGHT EQU 18 ; tiles
SCREEN_WIDTH_PX  EQU SCREEN_WIDTH  * TILE_WIDTH ; pixels
SCREEN_HEIGHT_PX EQU SCREEN_HEIGHT * TILE_WIDTH ; pixels

BG_MAP_WIDTH  EQU 32 ; tiles
BG_MAP_HEIGHT EQU 32 ; tiles

METATILE_WIDTH EQU 4 ; tiles
SCREEN_META_WIDTH EQU 6 ; metatiles
SCREEN_META_HEIGHT EQU 5 ; metatiles
SURROUNDING_WIDTH  EQU SCREEN_META_WIDTH * METATILE_WIDTH ; tiles
SURROUNDING_HEIGHT EQU SCREEN_META_HEIGHT * METATILE_WIDTH ; tiles

HP_BAR_LENGTH  EQU 6 ; tiles
EXP_BAR_LENGTH EQU 8 ; tiles
HP_BAR_LENGTH_PX  EQU HP_BAR_LENGTH  * TILE_WIDTH ; pixels
EXP_BAR_LENGTH_PX EQU EXP_BAR_LENGTH * TILE_WIDTH ; pixels

; GetHPPal return values (see home.asm)
HP_GREEN  EQU 0
HP_YELLOW EQU 1
HP_RED    EQU 2

; sprite_oam_struct members (see macros/wram.asm)
	const_def
	const SPRITEOAMSTRUCT_YCOORD     ; 0
	const SPRITEOAMSTRUCT_XCOORD     ; 1
	const SPRITEOAMSTRUCT_TILE_ID    ; 2
	const SPRITEOAMSTRUCT_ATTRIBUTES ; 3
SPRITEOAMSTRUCT_LENGTH EQU const_value
NUM_SPRITE_OAM_STRUCTS EQU 40 ; see wVirtualOAM

SPRITE_GFX_LIST_CAPACITY EQU 32 ; see wUsedSprites

; Each object struct owns one overworld sprite slot (see GetSpriteVTile).
; Units are 4 tiles: units $00-$3f are VRAM bank 1, $40-$7f are bank 0.
SPRITE_SLOT_UNITS EQU 24 / 4 ; a walking sprite: 12 standing + 12 walking tiles
FIRST_VRAM0_OBJECT_STRUCT EQU 10
VRAM0_SPRITE_SLOT_BASE EQU $40

; Bag item icon (see engine/items/item_icons.asm)
PACK_ICON_TILE EQU $40 ; 3x3 tiles in vTiles2, blank in gfx/pack/pack_menu.png
PAL_PACK_NAME  EQU 6   ; pocket name in the header
PAL_PACK_ICON  EQU 7
; Mart buy menu icon: PACK_ICON_TILE and PAL_PACK_ICON, top left
MART_ICON_X    EQU 1
MART_ICON_Y    EQU 0
; Overworld and summary icons replace the font glyphs "à" to "ï" ($c0-$c8),
; which only French text uses
ACCENT_ICON_TILE EQU $c0
OW_ICON_X      EQU 16 ; right of the textbox
OW_ICON_Y      EQU 13
SUMMARY_ICON_X EQU 2 ; item page: centred in the empty area under "Move"
SUMMARY_ICON_Y EQU 13 ; (columns 0-7, rows 11-17)
PAL_SUMMARY_ICON EQU 7 ; unused elsewhere on the summary screen

; PokeAnims indexes (see engine/gfx/pic_animation.asm)
	const_def
	const ANIM_MON_SLOW
	const ANIM_MON_NORMAL
	const ANIM_MON_MENU
	const ANIM_MON_TRADE
	const ANIM_MON_EVOLVE
	const ANIM_MON_HATCH
	const ANIM_MON_HOF
	const ANIM_MON_EGG1
	const ANIM_MON_EGG2
