;
; FILE: game.asm
;
; DESCRIPTION:
; kGB game-progression logic. Decides each frame whether the player has lost,
; cleared the level (advancing to the next) or won the final level.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Game", ROM0                                  ; code section

;
; @brief   Advances the game state for one frame.
;
; @details Sets the lost mode when health reaches zero. Otherwise, when both
;          enemies are defeated it advances to the next level, or sets the won
;          mode after the final level.
;
; @param   None
; @retval  None
;
Update_Game::
.Update_Game_Check_Lost:
  ld   a, [wHealth]                                   ; load the player health
  and  a, a                                           ; test whether health is zero
  jr   nz, .Update_Game_Check_Clear                   ; still alive, check the level
  ld   a, 2                                           ; load the lost mode
  ld   [wMode], a                                     ; set the lost mode
  ret                                                 ; return to caller
.Update_Game_Check_Clear:
  ld   a, [wEnemyAlive + 0]                           ; load the enemy 0 alive flag
  ld   b, a                                           ; keep it in b
  ld   a, [wEnemyAlive + 1]                           ; load the enemy 1 alive flag
  or   a, b                                           ; combine the two flags
  ret  nz                                             ; return while any enemy lives
.Update_Game_Check_Final:
  ld   a, [wLevel]                                    ; load the current level
  cp   a, LEVEL_COUNT                                 ; compare with the last level
  jr   c, .Update_Game_Advance                        ; advance when more levels remain
  ld   a, 1                                           ; load the won mode
  ld   [wMode], a                                     ; set the won mode
  ret                                                 ; return to caller
.Update_Game_Advance:
  ld   a, [wLevel]                                    ; load the current level
  inc  a                                              ; move to the next level
  ld   [wLevel], a                                    ; store the new level
  call Load_Level                                     ; spawn the next level's enemies
  ret                                                 ; return to caller
