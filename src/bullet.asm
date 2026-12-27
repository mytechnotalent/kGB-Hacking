;
; FILE: bullet.asm
;
; DESCRIPTION:
; kGB bullet logic. The A button fires a single bullet in the player's facing
; direction; it travels each frame and defeats an enemy on contact.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Bullet", ROM0                                ; code section

;
; @brief   Fires a bullet on a fresh A press.
;
; @details Does nothing if a bullet is already in flight or if A was held last
;          frame. On a new A press it spawns a bullet at the player position
;          and facing.
;
; @param   None
; @retval  None
;
Fire_Bullet::
.Fire_Bullet_Check_Active:
  ld   a, [wBulletActive]                             ; load the bullet active flag
  and  a, a                                           ; test whether a bullet is in flight
  ret  nz                                             ; return when one already exists
.Fire_Bullet_Check_Press:
  ld   a, [wInput]                                    ; load the current input
  bit  0, a                                           ; test the A button (PADF_A)
  ret  z                                              ; return when A is not pressed
  ld   a, [wPrevInput]                                ; load the previous input
  bit  0, a                                           ; test whether A was held
  ret  nz                                             ; return when A was already down
.Fire_Bullet_Spawn:
  ld   a, [wPlayerX]                                  ; load the player X
  ld   [wBulletX], a                                  ; set the bullet X
  ld   a, [wPlayerY]                                  ; load the player Y
  ld   [wBulletY], a                                  ; set the bullet Y
  ld   a, [wPlayerDir]                                ; load the player facing
  ld   [wBulletDir], a                                ; set the bullet direction
  ld   a, 1                                           ; load the active flag
  ld   [wBulletActive], a                             ; activate the bullet
  ret                                                 ; return to caller

;
; @brief   Advances the bullet and resolves hits.
;
; @details Moves an active bullet in its direction, deactivates it when it
;          leaves the screen, and otherwise defeats the first enemy it overlaps
;          (scoring one point and clearing the bullet).
;
; @param   None
; @retval  None
;
Update_Bullet::
.Update_Bullet_Check_Active:
  ld   a, [wBulletActive]                             ; load the bullet active flag
  and  a, a                                           ; test whether the bullet is active
  ret  z                                              ; return when there is no bullet
.Update_Bullet_Move:
  ld   a, [wBulletDir]                                ; load the bullet direction
  cp   a, 0                                           ; compare with down
  jr   nz, .Update_Bullet_Up                          ; not down, try up
  ld   a, [wBulletY]                                  ; load the bullet Y
  add  a, BULLET_SPEED                                ; move down
  ld   [wBulletY], a                                  ; store the bullet Y
  jr   .Update_Bullet_Bounds                          ; check the bounds
.Update_Bullet_Up:
  cp   a, 1                                           ; compare with up
  jr   nz, .Update_Bullet_Left                        ; not up, try left
  ld   a, [wBulletY]                                  ; load the bullet Y
  sub  a, BULLET_SPEED                                ; move up
  ld   [wBulletY], a                                  ; store the bullet Y
  jr   .Update_Bullet_Bounds                          ; check the bounds
.Update_Bullet_Left:
  cp   a, 2                                           ; compare with left
  jr   nz, .Update_Bullet_Right                       ; not left, must be right
  ld   a, [wBulletX]                                  ; load the bullet X
  sub  a, BULLET_SPEED                                ; move left
  ld   [wBulletX], a                                  ; store the bullet X
  jr   .Update_Bullet_Bounds                          ; check the bounds
.Update_Bullet_Right:
  ld   a, [wBulletX]                                  ; load the bullet X
  add  a, BULLET_SPEED                                ; move right
  ld   [wBulletX], a                                  ; store the bullet X
.Update_Bullet_Bounds:
  ld   a, [wBulletX]                                  ; load the bullet X
  cp   a, 4                                           ; compare with the left edge
  jr   c, .Update_Bullet_Off                          ; off-screen to the left
  cp   a, 169                                         ; compare with the right edge
  jr   nc, .Update_Bullet_Off                         ; off-screen to the right
  ld   a, [wBulletY]                                  ; load the bullet Y
  cp   a, 4                                           ; compare with the top edge
  jr   c, .Update_Bullet_Off                          ; off-screen at the top
  cp   a, 161                                         ; compare with the bottom edge
  jr   nc, .Update_Bullet_Off                         ; off-screen at the bottom
  jr   .Update_Bullet_Hits                            ; still on screen, test hits
.Update_Bullet_Off:
  xor  a, a                                           ; load zero
  ld   [wBulletActive], a                             ; deactivate the bullet
  ret                                                 ; return to caller
.Update_Bullet_Hits:
  ld   c, 0                                           ; start at enemy index zero
.Update_Bullet_Hits_Loop:
  ld   a, c                                           ; load the current index
  cp   a, ENEMY_COUNT                                 ; compare with the enemy count
  ret  z                                              ; return when every enemy was tested
  push bc                                             ; save the loop index
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyAlive                                ; point at the alive flags
  add  hl, bc                                         ; index the current enemy
  ld   a, [hl]                                        ; load the alive flag
  and  a, a                                           ; test whether the enemy is alive
  jr   z, .Update_Bullet_Hits_Next                    ; skip dead enemies
  ld   hl, wEnemyX                                    ; point at the enemy X array
  add  hl, bc                                         ; index the current enemy
  ld   d, [hl]                                        ; load the enemy X into d
  ld   hl, wEnemyY                                    ; point at the enemy Y array
  add  hl, bc                                         ; index the current enemy
  ld   e, [hl]                                        ; load the enemy Y into e
  ld   a, [wBulletX]                                  ; load the bullet X
  ld   b, a                                           ; first box X is the bullet X
  ld   a, [wBulletY]                                  ; load the bullet Y
  ld   c, a                                           ; first box Y is the bullet Y
  call Boxes_Overlap                                  ; test bullet-enemy contact
  jr   nc, .Update_Bullet_Hits_Next                   ; no hit, try the next enemy
.Update_Bullet_Hits_Kill:
  pop  bc                                             ; restore the hit enemy index
  ld   b, 0                                           ; clear the index high byte
  ld   hl, wEnemyAlive                                ; point at the alive flags
  add  hl, bc                                         ; index the hit enemy
  xor  a, a                                           ; load zero
  ld   [hl], a                                        ; mark the enemy defeated
  ld   a, [wScore]                                    ; load the score
  inc  a                                              ; add one point
  ld   [wScore], a                                    ; store the score
  xor  a, a                                           ; load zero
  ld   [wBulletActive], a                             ; deactivate the bullet
  ret                                                 ; return to caller
.Update_Bullet_Hits_Next:
  pop  bc                                             ; restore the loop index
  inc  c                                              ; advance to the next enemy
  jr   .Update_Bullet_Hits_Loop                       ; loop over the remaining enemies
