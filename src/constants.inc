;
; FILE: constants.inc
;
; DESCRIPTION:
; kGB game constants and the work-RAM memory map. All mutable game state
; lives in work RAM at the addresses defined here.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

DEF wShadowOAM    EQU $C000                            ; shadow OAM, 160 bytes ($C000-$C09F)
DEF wInput        EQU $C0A0                            ; current pressed-button bitmask
DEF wPrevInput    EQU $C0A1                            ; previous frame button bitmask
DEF wPlayerX      EQU $C0A2                            ; player X position in pixels
DEF wPlayerY      EQU $C0A3                            ; player Y position in pixels
DEF wPlayerDir    EQU $C0A4                            ; player facing (0 down 1 up 2 left 3 right)
DEF wRNG          EQU $C0A5                            ; 16-bit RNG state ($C0A5-$C0A6)
DEF wHealth       EQU $C0A7                            ; player health
DEF wScore        EQU $C0A8                            ; enemies defeated this run
DEF wLevel        EQU $C0A9                            ; current level number (1-based)
DEF wEnemyX       EQU $C0AA                            ; enemy X positions (2 bytes)
DEF wEnemyY       EQU $C0AC                            ; enemy Y positions (2 bytes)
DEF wEnemyAlive   EQU $C0AE                            ; enemy alive flags (2 bytes)
DEF wBulletX      EQU $C0B0                            ; bullet X position
DEF wBulletY      EQU $C0B1                            ; bullet Y position
DEF wBulletDir    EQU $C0B2                            ; bullet travel direction
DEF wBulletActive EQU $C0B3                            ; bullet active flag
DEF wResult       EQU $C0B4                            ; self-check result byte
DEF wMode         EQU $C0B5                            ; game mode (0 playing 1 won 2 lost)
DEF wPassword     EQU $C0B6                            ; 4-byte level password ($C0B6-$C0B9)
DEF wSelfTest     EQU $C0BA                            ; password round-trip self-test result

DEF hOAMDMA       EQU $FF80                            ; OAM DMA routine copied into HRAM

DEF PADF_RIGHT    EQU %00010000                        ; d-pad right pressed
DEF PADF_LEFT     EQU %00100000                        ; d-pad left pressed
DEF PADF_UP       EQU %01000000                        ; d-pad up pressed
DEF PADF_DOWN     EQU %10000000                        ; d-pad down pressed
DEF PADF_A        EQU %00000001                        ; A button pressed
DEF PADF_B        EQU %00000010                        ; B button pressed
DEF PADF_SELECT   EQU %00000100                        ; select button pressed
DEF PADF_START    EQU %00001000                        ; start button pressed

DEF PLAYER_X0     EQU 80                                ; player start X
DEF PLAYER_Y0     EQU 72                                ; player start Y
DEF PLAYER_XMIN   EQU 8                                 ; minimum player X
DEF PLAYER_XMAX   EQU 152                               ; maximum player X
DEF PLAYER_YMIN   EQU 8                                 ; minimum player Y
DEF PLAYER_YMAX   EQU 128                               ; maximum player Y

DEF ENEMY_COUNT   EQU 2                                 ; number of enemies per level
DEF LEVEL_COUNT   EQU 3                                 ; number of levels
DEF HEALTH_START  EQU 100                               ; starting health
DEF HIT_RANGE     EQU 8                                 ; collision box half-size in pixels
DEF BULLET_SPEED  EQU 4                                 ; bullet pixels per frame

DEF RNG_SEED      EQU $ACE1                             ; fixed RNG seed for determinism
DEF PW_KEY0       EQU $3B                               ; password obfuscation key for level
DEF PW_KEY1       EQU $5D                               ; password obfuscation key for score
DEF PW_KEY2       EQU $1E                               ; password obfuscation key for health
DEF PW_KEY3       EQU $7C                               ; password checksum key
DEF TILE_PLAYER   EQU 1                                 ; player tile index
DEF TILE_ENEMY    EQU 2                                 ; enemy tile index
DEF TILE_BULLET   EQU 3                                 ; bullet tile index
