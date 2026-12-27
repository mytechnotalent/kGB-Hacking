;
; FILE: video.asm
;
; DESCRIPTION:
; kGB video setup. Controls the LCD, programs the palettes, waits for VBlank
; and services the VBlank interrupt (which refreshes OAM via DMA).
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "hardware.inc"
INCLUDE "constants.inc"

SECTION "Video", ROM0                                 ; code section

;
; @brief   Waits for the start of VBlank.
;
; @details Polls the scanline register until it reaches line 144, the first
;          line of VBlank, where VRAM and OAM may be touched safely.
;
; @param   None
; @retval  None
;
Wait_VBlank::
.Wait_VBlank_Loop:
  ldh  a, [rLY]                                       ; load the current scanline
  cp   a, 144                                         ; compare with the first VBlank line
  jr   c, .Wait_VBlank_Loop                           ; loop until the scanline reaches VBlank
.Wait_VBlank_Return:
  ret                                                 ; return to caller

;
; @brief   Turns the LCD off.
;
; @details Clears the LCD control register, which blanks the screen and makes
;          VRAM and OAM freely accessible. Only call this during VBlank.
;
; @param   None
; @retval  None
;
LCD_Off::
.LCD_Off_Clear:
  xor  a, a                                           ; load zero
  ldh  [rLCDC], a                                     ; clear the LCD control register
.LCD_Off_Return:
  ret                                                 ; return to caller

;
; @brief   Turns the LCD on with the background and objects enabled.
;
; @details Sets the LCD control register to enable the display, select the
;          $8000 tile data block and enable both the background and objects.
;
; @param   None
; @retval  None
;
LCD_On::
.LCD_On_Set:
  ld   a, LCDCF_ON_BG_OBJ                             ; load the LCD control value
  ldh  [rLCDC], a                                     ; write the LCD control register
.LCD_On_Return:
  ret                                                 ; return to caller

;
; @brief   Programs the background and object palettes.
;
; @details Loads the standard four-shade palette into the background palette
;          and object palette 0.
;
; @param   None
; @retval  None
;
Init_Palettes::
.Init_Palettes_Set:
  ld   a, %11100100                                   ; build the four-shade palette value
  ldh  [rBGP], a                                      ; set the background palette
  ldh  [rOBP0], a                                     ; set object palette 0
.Init_Palettes_Return:
  ret                                                 ; return to caller

;
; @brief   Clears the background map to blank tiles.
;
; @details Writes tile 0 to all 1024 entries of the background map at $9800,
;          removing the boot logo so only the HUD and sprites are seen.
;
; @param   None
; @retval  None
;
Clear_BG::
.Clear_BG_Init:
  ld   hl, $9800                                      ; background map start
  ld   bc, 1024                                       ; number of map entries
.Clear_BG_Loop:
  xor  a, a                                           ; blank tile index (reloaded each pass)
  ld   [hl+], a                                       ; clear a map entry, advance
  dec  bc                                             ; decrement the counter
  ld   a, b                                           ; load the counter high byte
  or   a, c                                           ; test for zero
  jr   nz, .Clear_BG_Loop                             ; loop until the map is clear
  ret                                                 ; return to caller

;
; @brief   VBlank interrupt handler.
;
; @details Runs once per frame at the start of VBlank. Calls the HRAM OAM DMA
;          routine to refresh the sprites from the shadow OAM, then returns.
;
; @param   None
; @retval  None
;
VBlank_Handler::
.VBlank_Handler_Save:
  push af                                             ; save the accumulator and flags
.VBlank_Handler_DMA:
  call hOAMDMA                                        ; refresh OAM from the shadow page
.VBlank_Handler_Restore:
  pop  af                                             ; restore the accumulator and flags
  reti                                                ; return from interrupt and enable interrupts
