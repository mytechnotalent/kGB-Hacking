;
; FILE: state.asm
;
; DESCRIPTION:
; kGB game-state initialization. Resets the run: health, score, level, the
; player, the RNG, the first level's enemies and the bullet.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "State", ROM0                                 ; code section

;
; @brief   Initializes a fresh game run.
;
; @details Sets starting health, zero score, level one and a cleared input
;          history and bullet, then seeds the RNG, places the player and loads
;          the first level's enemies.
;
; @param   None
; @retval  None
;
Init_State::
.Init_State_Counters:
  ld   a, HEALTH_START                                ; load the starting health
  ld   [wHealth], a                                   ; store the health
  xor  a, a                                           ; load zero
  ld   [wScore], a                                    ; clear the score
  ld   [wBulletActive], a                             ; clear the bullet
  ld   [wPrevInput], a                                ; clear the input history
  ld   [wMode], a                                     ; set playing mode
  ld   a, 1                                           ; load level one
  ld   [wLevel], a                                    ; store the level
.Init_State_Subsystems:
  call Init_RNG                                       ; seed the RNG
  call Init_Player                                    ; place the player
  call Load_Level                                     ; load the first level's enemies
.Init_State_Return:
  ret                                                 ; return to caller
