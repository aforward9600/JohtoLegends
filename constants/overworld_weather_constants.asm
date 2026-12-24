; Overworld weather (see engine/overworld/weather.asm), after Johto Frontier.
; wFieldWeather holds a battle WEATHER_* value (WEATHER_HAIL is snow on the
; overworld) or WEATHER_CHERRY_BLOSSOMS, which has no battle weather.

WEATHER_CHERRY_BLOSSOMS EQU $10

; Particle effects
	const_def
	const OVERWORLD_WEATHER_NONE
	const OVERWORLD_WEATHER_RAIN
	const OVERWORLD_WEATHER_SNOW
	const OVERWORLD_WEATHER_SANDSTORM
	const OVERWORLD_WEATHER_CHERRY_BLOSSOMS
NUM_OVERWORLD_WEATHER_TYPES EQU const_value

; Palette tints
	const_def
	const WEATHER_TINT_NONE
	const WEATHER_TINT_RAIN
	const WEATHER_TINT_SNOW
	const WEATHER_TINT_SANDSTORM
	const WEATHER_TINT_SUN
NUM_WEATHER_TINTS EQU const_value

; wWeatherFlags
WEATHER_PAUSED_F          EQU 0
WEATHER_IGNORE_PLAYER_Y_F EQU 1 ; a screen shake moves the camera, not the player
WEATHER_FADE_ACTIVE_F     EQU 2
WEATHER_SKIPPED_FRAME_F   EQU 3 ; skipped last frame to make room for a step
WEATHER_LIGHTNING_FADE_F  EQU 4 ; lightning fades BG and OBJ palettes
WEATHER_LIGHTNING_HOLD_F  EQU 5 ; display the white flash for one frame

; wWeatherChain
WEATHER_CHAIN_NOT_WALKED_F EQU 0 ; arrived by warp, fly or from a cave
WEATHER_CHAIN_ROLLING_F    EQU 1 ; rolling an outdoor map's weather

; One 25% lightning check each time the 60 fps weather timer wraps.
RAIN_LIGHTNING_CHECK_FRAME EQU $ff ; about once every 4.3 seconds
RAIN_LIGHTNING_CHANCE      EQU 64 ; 64 / 256 = 25%

; Reserved in VRAM bank 0 (tiles $48-$77 are free on the overworld)
OVERWORLD_WEATHER_TILE      EQU $6d
OVERWORLD_RAIN_SPLASH_TILE  EQU $6e
NUM_OVERWORLD_WEATHER_TILES EQU 2

RAINDROP_TILE   EQU OVERWORLD_WEATHER_TILE
RAINSPLASH_TILE EQU OVERWORLD_RAIN_SPLASH_TILE
SNOWFLAKE_TILE  EQU OVERWORLD_WEATHER_TILE
SANDSTORM_TILE  EQU OVERWORLD_WEATHER_TILE
CHERRYLEAF_TILE EQU OVERWORLD_WEATHER_TILE

; Particles use free OAM entries from the end, so map objects keep priority.
MAX_OVERWORLD_WEATHER_PARTICLES EQU 16
WEATHER_OAM_SIZE      EQU NUM_SPRITE_OAM_STRUCTS * SPRITEOAMSTRUCT_LENGTH
WEATHER_OAM_HIDDEN_Y  EQU SCREEN_HEIGHT_PX + 2 * TILE_WIDTH ; as _UpdateSprites hides
RESERVED_OAM_STRUCTS  EQU 12 ; wVramState bit 1 reserves the last 12 (see _UpdateSprites)
WEATHER_PAL_SLOT_NONE EQU $ff
PREFERRED_WEATHER_PAL_SLOT EQU 5

; Let old particles finish when the weather changes
OVERWORLD_WEATHER_COOLDOWN EQU 32
WEATHER_REROLL_SECONDS     EQU 10 * 60

NUM_WEATHER_FADE_PALETTES EQU 16
WEATHER_FADE_BUFFER_SIZE  EQU NUM_WEATHER_FADE_PALETTES * PALETTE_SIZE
WEATHER_FADE_STEPS        EQU 15

; Battles that start in map weather keep it this many turns.
MAP_WEATHER_BATTLE_TURNS EQU 5
