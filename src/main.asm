;
; FILE: main.asm
;
; DESCRIPTION:
; kGB entry point and main loop. Initializes the hardware and game state, then
; runs one frame of input and movement per VBlank.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "hardware.inc"
INCLUDE "constants.inc"

SECTION "Main", ROM0[$0150]                            ; code section after the header

;
; @brief   Program start.
;
; @details Disables interrupts, sets the stack, turns the LCD off to set up
;          VRAM and state, turns the LCD back on, enables the VBlank interrupt
;          and falls through into the main loop.
;
; @param   None
; @retval  None
;
Start::
.Start_Setup_CPU:
  di                                                  ; disable interrupts during setup
  ld   sp, $FFFE                                      ; set the stack pointer to the top of HRAM
.Start_Blank_Screen:
  call Wait_VBlank                                    ; wait for VBlank before touching the LCD
  call LCD_Off                                        ; turn the LCD off
.Start_Load_Assets:
  call Load_Tiles                                     ; load the tile graphics into VRAM
  call Load_Font                                      ; load the HUD font into VRAM
  call Clear_BG                                       ; clear the background map
  call Init_Palettes                                  ; program the palettes
  call Install_OAMDMA                                 ; copy the OAM DMA routine into HRAM
.Start_Self_Check:
  call Verify_Password                                ; round-trip self-test the password
  call Init_State                                     ; set up state for the demo
  call Run_Demo                                       ; replay the demo and store the result
.Start_Init_State:
  call Clear_Shadow_OAM                               ; clear the shadow OAM
  call Init_State                                     ; reset health, score, level, player, enemies
  call Update_Sprites                                 ; write the entities into shadow OAM
.Start_Enable_Video:
  call LCD_On                                         ; turn the LCD on
  ld   a, IEF_VBLANK                                  ; load the VBlank interrupt enable bit
  ldh  [rIE], a                                       ; enable the VBlank interrupt
  xor  a, a                                           ; load zero
  ldh  [rIF], a                                       ; clear any pending interrupts
  ei                                                  ; enable interrupts

;
; @brief   Main loop.
;
; @details Waits for the VBlank interrupt, reads the joypad, moves the player
;          and refreshes the player sprite, once per frame, forever.
;
; @param   None
; @retval  None
;
Main_Loop::
.Main_Loop_Wait:
  halt                                                ; wait for the next interrupt
  call Draw_HUD                                       ; refresh the HUD during VBlank
.Main_Loop_Frame:
  call Read_Input                                     ; read the joypad into wInput
  ld   a, [wMode]                                     ; load the game mode
  and  a, a                                           ; test whether the game is still playing
  jr   nz, .Main_Loop_Idle                            ; freeze updates once won or lost
  call Update_Player                                  ; move the player from the input
  call Fire_Bullet                                    ; fire a bullet on a fresh A press
  call Update_Bullet                                  ; advance the bullet and resolve hits
  call Update_Enemies                                 ; move the enemies and apply contact
  call Update_Game                                    ; handle level progress and win or lose
  call Make_Password                                  ; refresh the password for current progress
  call Update_Sprites                                 ; write the entities into shadow OAM
  ld   a, [wInput]                                    ; load this frame's input
  ld   [wPrevInput], a                                ; remember it for edge detection
  jr   .Main_Loop_Wait                                ; loop forever
.Main_Loop_Idle:
  ld   a, [wInput]                                    ; load this frame's input
  ld   [wPrevInput], a                                ; remember it for edge detection
  jr   .Main_Loop_Wait                                ; loop while frozen
