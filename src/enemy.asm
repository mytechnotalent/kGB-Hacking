;
; FILE: enemy.asm
;
; DESCRIPTION:
; kGB enemy logic. Each living enemy takes one random-walk step per frame from
; the RNG and drains the player's health on contact.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Enemy", ROM0                                 ; code section

;
; @brief   Updates every enemy for one frame.
;
; @details Loops over the enemy slots. For each living enemy it takes one
;          random-walk step and tests contact with the player.
;
; @param   None
; @retval  None
;
Update_Enemies::
.Update_Enemies_Init:
  ld   c, 0                                           ; start at enemy index zero
.Update_Enemies_Loop:
  ld   a, c                                           ; load the current index
  cp   a, ENEMY_COUNT                                 ; compare with the enemy count
  ret  z                                              ; return when every enemy is done
  push bc                                             ; save the loop index
  call Update_One_Enemy                               ; update the current enemy
  pop  bc                                             ; restore the loop index
  inc  c                                              ; advance to the next enemy
  jr   .Update_Enemies_Loop                           ; loop over the remaining enemies

;
; @brief   Updates a single enemy.
;
; @details The enemy index is in c. If the enemy is alive it steps one pixel on
;          each axis in a random direction (clamped to the playfield), then
;          drains one health if it overlaps the player.
;
; @param   c   enemy index
; @retval  None
;
Update_One_Enemy::
.Update_One_Enemy_Alive:
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyAlive                                ; point at the alive flags
  add  hl, bc                                         ; index the current enemy
  ld   a, [hl]                                        ; load the alive flag
  and  a, a                                           ; test whether the enemy is alive
  ret  z                                              ; return if the enemy is dead
.Update_One_Enemy_Random:
  call Next_RNG                                       ; get a random byte (index c preserved)
  ld   d, a                                           ; keep the random bits in d
.Update_One_Enemy_Move_X:
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyX                                    ; point at the enemy X array
  add  hl, bc                                         ; index the current enemy
  ld   a, [hl]                                        ; load the enemy X
  bit  0, d                                           ; test random bit 0 for direction
  jr   z, .Update_One_Enemy_Move_X_Minus              ; step left when the bit is clear
  inc  a                                              ; step one pixel right
  jr   .Update_One_Enemy_Clamp_X_Low                  ; clamp the result
.Update_One_Enemy_Move_X_Minus:
  dec  a                                              ; step one pixel left
.Update_One_Enemy_Clamp_X_Low:
  cp   a, PLAYER_XMIN                                 ; compare with the left bound
  jr   nc, .Update_One_Enemy_Clamp_X_High             ; keep when at or past the bound
  ld   a, PLAYER_XMIN                                 ; clamp to the left bound
.Update_One_Enemy_Clamp_X_High:
  cp   a, PLAYER_XMAX                                 ; compare with the right bound
  jr   c, .Update_One_Enemy_Store_X                   ; keep when under the bound
  ld   a, PLAYER_XMAX                                 ; clamp to the right bound
.Update_One_Enemy_Store_X:
  ld   [hl], a                                        ; store the enemy X
.Update_One_Enemy_Move_Y:
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyY                                    ; point at the enemy Y array
  add  hl, bc                                         ; index the current enemy
  ld   a, [hl]                                        ; load the enemy Y
  bit  1, d                                           ; test random bit 1 for direction
  jr   z, .Update_One_Enemy_Move_Y_Minus              ; step up when the bit is clear
  inc  a                                              ; step one pixel down
  jr   .Update_One_Enemy_Clamp_Y_Low                  ; clamp the result
.Update_One_Enemy_Move_Y_Minus:
  dec  a                                              ; step one pixel up
.Update_One_Enemy_Clamp_Y_Low:
  cp   a, PLAYER_YMIN                                 ; compare with the top bound
  jr   nc, .Update_One_Enemy_Clamp_Y_High             ; keep when at or past the bound
  ld   a, PLAYER_YMIN                                 ; clamp to the top bound
.Update_One_Enemy_Clamp_Y_High:
  cp   a, PLAYER_YMAX                                 ; compare with the bottom bound
  jr   c, .Update_One_Enemy_Store_Y                   ; keep when under the bound
  ld   a, PLAYER_YMAX                                 ; clamp to the bottom bound
.Update_One_Enemy_Store_Y:
  ld   [hl], a                                        ; store the enemy Y
.Update_One_Enemy_Contact:
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyX                                    ; point at the enemy X array
  add  hl, bc                                         ; index the current enemy
  ld   d, [hl]                                        ; load the enemy X into d
  ld   hl, wEnemyY                                    ; point at the enemy Y array
  add  hl, bc                                         ; index the current enemy
  ld   e, [hl]                                        ; load the enemy Y into e
  ld   b, d                                           ; first box X is the enemy X
  ld   c, e                                           ; first box Y is the enemy Y
  ld   a, [wPlayerX]                                  ; load the player X
  ld   d, a                                           ; second box X is the player X
  ld   a, [wPlayerY]                                  ; load the player Y
  ld   e, a                                           ; second box Y is the player Y
  call Boxes_Overlap                                  ; test enemy-player contact
  ret  nc                                             ; return when there is no contact
.Update_One_Enemy_Damage:
  ld   a, [wHealth]                                   ; load the player health
  and  a, a                                           ; test whether health is zero
  ret  z                                              ; return when already at zero
  dec  a                                              ; remove one health
  ld   [wHealth], a                                   ; store the player health
  ret                                                 ; return to caller
