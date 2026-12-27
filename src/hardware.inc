;
; FILE: hardware.inc
;
; DESCRIPTION:
; Game Boy hardware register addresses and bit values used by kGB. Only the
; registers the game touches are defined here.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

DEF rP1    EQU $FF00                                   ; joypad register
DEF rDIV   EQU $FF04                                   ; divider register
DEF rIF    EQU $FF0F                                   ; interrupt flag register
DEF rLCDC  EQU $FF40                                   ; LCD control register
DEF rSTAT  EQU $FF41                                   ; LCD status register
DEF rSCY   EQU $FF42                                   ; background scroll Y
DEF rSCX   EQU $FF43                                   ; background scroll X
DEF rLY    EQU $FF44                                   ; LCD scanline register
DEF rDMA   EQU $FF46                                   ; OAM DMA start register
DEF rBGP   EQU $FF47                                   ; background palette
DEF rOBP0  EQU $FF48                                   ; object palette 0
DEF rOBP1  EQU $FF49                                   ; object palette 1
DEF rIE    EQU $FFFF                                   ; interrupt enable register

DEF LCDCF_ON      EQU %10000000                        ; LCD on
DEF LCDCF_BG8000  EQU %00010000                        ; BG/Window tile data at $8000
DEF LCDCF_OBJON   EQU %00000010                        ; objects on
DEF LCDCF_BGON    EQU %00000001                        ; background on
DEF LCDCF_ON_BG_OBJ EQU %10010011 ; LCD on, BG $8000, objects, BG on

DEF IEF_VBLANK    EQU %00000001                        ; VBlank interrupt enable bit

DEF P1F_DPAD      EQU %00100000                        ; select the d-pad (P14 low)
DEF P1F_BUTTONS   EQU %00010000                        ; select the buttons (P15 low)
DEF P1F_NONE      EQU %00110000                        ; deselect both groups
