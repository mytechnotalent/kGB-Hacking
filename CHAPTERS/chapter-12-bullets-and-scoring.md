# Chapter 12 - Bullets and Scoring

By the end of this chapter you will have reversed how the A button spawns a bullet, how that bullet travels, and how a hit turns into a point.

Press A and a single shot leaves the hero in the direction he faces, flies across the field, and either sails off the edge or deletes an enemy and scores a point. Three rules jump out immediately: only one bullet exists at a time, a fresh press is needed for each shot (holding A does not stream bullets), and a hit both kills the enemy and increments the score. Each of those rules should be a guard in the code. The symbol map gives two routines: Fire_Bullet at $02fe, which spawns, and Update_Bullet at $0327, which moves and resolves hits.

Start with spawning:

```asm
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
```

Every one of the three rules is here as an early return. `ld a, [wBulletActive]` with `and a` and `ret nz` enforces one-bullet-at-a-time: if a shot is already flying, the routine quits. Then `bit 0, a` on wInput tests PADF_A and `ret z` quits when A is not pressed this frame. The fresh-press rule is the clever one: it loads wPrevInput, tests bit 0 again, and `ret nz` quits if A was also down last frame. Only a rising edge, down now and up last frame, gets past. The spawn then copies the player's X, Y and facing into the bullet and sets wBulletActive to 1. A bullet is born at the hero, pointed where he looks.

Now travel and hits:

```asm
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
```

The move stage is a four-way switch on wBulletDir: 0 adds BULLET_SPEED to Y (down), 1 subtracts from Y (up), 2 subtracts from X (left), and anything else adds to X (right). BULLET_SPEED is 4, so a shot covers four pixels per frame. The bounds stage deactivates the bullet the moment its X leaves [4, 169) or its Y leaves [4, 161), clearing wBulletActive and returning. If the bullet is still on screen, the hits loop walks the two enemy slots, skips dead ones, loads each living enemy into (D, E) and the bullet into (B, C), and calls Boxes_Overlap. The first overlap wins: it zeroes that enemy's alive flag, does `ld a, [wScore]` / `inc a` / `ld [wScore], a` to add exactly one point, and clears wBulletActive so the shot is spent. That is the whole scoring system: one point per bullet that connects.

## Try it

Rather than patch, prove the spawn live. Boot the clean ROM to interactive play (the hero rests at X=80, Y=72 facing down, which is direction 0), then tap A for a single frame and watch the bullet appear and move:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(250):
    pb.tick()
print("before: active =", pb.memory[0xC0B3])       # expect 0
pb.button_press("a"); pb.tick(); pb.button_release("a")
print("after press: active =", pb.memory[0xC0B3],
      "pos =", (pb.memory[0xC0B0], pb.memory[0xC0B1]),
      "dir =", pb.memory[0xC0B2])                   # expect 1, (80, 76), 0
for _ in range(3):
    pb.tick()
print("3 frames later: pos =", (pb.memory[0xC0B0], pb.memory[0xC0B1]))  # expect (80, 88)
pb.stop(save=False)
```

Before the press wBulletActive ($C0B3) is 0. The single tap is a rising edge, so Fire_Bullet passes all three guards and spawns: the flag becomes 1, the bullet sits at the player's X=80 and carries facing 0 (down). Its Y already reads 76 rather than 72 because Update_Bullet runs the same frame and advances it one BULLET_SPEED step down. Three frames later it has travelled to Y=88, exactly 4 pixels per frame, confirming both the spawn-at-player rule and the four-pixel-per-frame travel you read in the move switch.

---
[<- Previous](chapter-11-enemy-ai.md) | [Home](README.md) | [Next ->](chapter-13-win-and-lose-logic.md)
