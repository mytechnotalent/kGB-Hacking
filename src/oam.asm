;
; FILE: oam.asm
;
; DESCRIPTION:
; kGB shadow OAM management. The game writes sprites into a shadow copy of OAM
; in work RAM; the VBlank handler DMAs it into real OAM each frame. Sprite 0 is
; the player, 1 and 2 are the enemies and 3 is the bullet.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "OAM", ROM0                                   ; code section

;
; @brief   Clears the shadow OAM.
;
; @details Writes zero to all 160 bytes of the shadow OAM, parking every sprite
;          off the top of the screen.
;
; @param   None
; @retval  None
;
Clear_Shadow_OAM::
.Clear_Shadow_OAM_Init:
  ld   hl, wShadowOAM                                 ; load the shadow OAM address
  ld   b, 160                                         ; load the number of bytes to clear
  xor  a, a                                           ; load the clear value
.Clear_Shadow_OAM_Loop:
  ld   [hl+], a                                       ; clear a byte, advance the pointer
  dec  b                                              ; decrement the byte counter
  jr   nz, .Clear_Shadow_OAM_Loop                     ; loop until the shadow OAM is clear
.Clear_Shadow_OAM_Return:
  ret                                                 ; return to caller

;
; @brief   Writes the player, enemies and bullet into shadow OAM.
;
; @details Builds sprites 0-3 from the game state, converting each position to
;          sprite coordinates (Y + 16, X + 8). A dead enemy or an inactive
;          bullet is parked off-screen with a zero entry.
;
; @param   None
; @retval  None
;
Update_Sprites::
.Update_Sprites_Player:
  ld   hl, wShadowOAM                                 ; point at shadow OAM sprite 0
  ld   a, [wPlayerY]                                  ; load the player Y
  add  a, 16                                          ; convert to the sprite Y
  ld   [hl+], a                                       ; store sprite Y, advance
  ld   a, [wPlayerX]                                  ; load the player X
  add  a, 8                                           ; convert to the sprite X
  ld   [hl+], a                                       ; store sprite X, advance
  ld   a, TILE_PLAYER                                 ; load the player tile
  ld   [hl+], a                                       ; store the tile, advance
  xor  a, a                                           ; load zero attributes
  ld   [hl+], a                                       ; store the attributes, advance
.Update_Sprites_Enemy0:
  ld   a, [wEnemyAlive + 0]                           ; load the enemy 0 alive flag
  and  a, a                                           ; test whether enemy 0 is alive
  jr   z, .Update_Sprites_Enemy0_Hide                 ; hide the sprite when dead
  ld   a, [wEnemyY + 0]                               ; load the enemy 0 Y
  add  a, 16                                          ; convert to the sprite Y
  ld   [hl+], a                                       ; store sprite Y, advance
  ld   a, [wEnemyX + 0]                               ; load the enemy 0 X
  add  a, 8                                           ; convert to the sprite X
  ld   [hl+], a                                       ; store sprite X, advance
  ld   a, TILE_ENEMY                                  ; load the enemy tile
  ld   [hl+], a                                       ; store the tile, advance
  xor  a, a                                           ; load zero attributes
  ld   [hl+], a                                       ; store the attributes, advance
  jr   .Update_Sprites_Enemy1                         ; continue to enemy 1
.Update_Sprites_Enemy0_Hide:
  xor  a, a                                           ; load zero
  ld   [hl+], a                                       ; park Y
  ld   [hl+], a                                       ; park X
  ld   [hl+], a                                       ; blank tile
  ld   [hl+], a                                       ; blank attributes
.Update_Sprites_Enemy1:
  ld   a, [wEnemyAlive + 1]                           ; load the enemy 1 alive flag
  and  a, a                                           ; test whether enemy 1 is alive
  jr   z, .Update_Sprites_Enemy1_Hide                 ; hide the sprite when dead
  ld   a, [wEnemyY + 1]                               ; load the enemy 1 Y
  add  a, 16                                          ; convert to the sprite Y
  ld   [hl+], a                                       ; store sprite Y, advance
  ld   a, [wEnemyX + 1]                               ; load the enemy 1 X
  add  a, 8                                           ; convert to the sprite X
  ld   [hl+], a                                       ; store sprite X, advance
  ld   a, TILE_ENEMY                                  ; load the enemy tile
  ld   [hl+], a                                       ; store the tile, advance
  xor  a, a                                           ; load zero attributes
  ld   [hl+], a                                       ; store the attributes, advance
  jr   .Update_Sprites_Bullet                         ; continue to the bullet
.Update_Sprites_Enemy1_Hide:
  xor  a, a                                           ; load zero
  ld   [hl+], a                                       ; park Y
  ld   [hl+], a                                       ; park X
  ld   [hl+], a                                       ; blank tile
  ld   [hl+], a                                       ; blank attributes
.Update_Sprites_Bullet:
  ld   a, [wBulletActive]                             ; load the bullet active flag
  and  a, a                                           ; test whether the bullet is active
  jr   z, .Update_Sprites_Bullet_Hide                 ; hide the sprite when inactive
  ld   a, [wBulletY]                                  ; load the bullet Y
  add  a, 16                                          ; convert to the sprite Y
  ld   [hl+], a                                       ; store sprite Y, advance
  ld   a, [wBulletX]                                  ; load the bullet X
  add  a, 8                                           ; convert to the sprite X
  ld   [hl+], a                                       ; store sprite X, advance
  ld   a, TILE_BULLET                                 ; load the bullet tile
  ld   [hl+], a                                       ; store the tile, advance
  xor  a, a                                           ; load zero attributes
  ld   [hl+], a                                       ; store the attributes, advance
  ret                                                 ; return to caller
.Update_Sprites_Bullet_Hide:
  xor  a, a                                           ; load zero
  ld   [hl+], a                                       ; park Y
  ld   [hl+], a                                       ; park X
  ld   [hl+], a                                       ; blank tile
  ld   [hl+], a                                       ; blank attributes
  ret                                                 ; return to caller
