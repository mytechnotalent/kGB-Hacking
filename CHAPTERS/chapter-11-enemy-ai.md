# Chapter 11 - Enemy AI

By the end of this chapter you will have reversed the enemies' random walk and the contact damage they deal, and proven that their jitter drives the deterministic demo.

Watch an enemy for a few seconds and it looks alive: it stutters one pixel at a time, drifts without a goal, and bleeds your health away when it touches you. But you have already seen (Chapter 6) that kGB's randomness is a seeded generator with a tiny period, so this "AI" cannot be more than a thin wrapper around that generator. The symbol map lays out the shape: a driver, Update_Enemies at $04af, and a worker it calls per enemy, Update_One_Enemy at $04bd.

The driver is a counted loop:

```asm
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
```

It walks C from 0 up to ENEMY_COUNT, which constants.inc fixes at 2, calling the worker once per slot and carefully pushing and popping the index around the call. Now the worker, where the behaviour actually lives:

```asm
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
```

Read it as four stages. First the guard: index wEnemyAlive by the loop counter in BC and `ret z` if the enemy is dead, so corpses cost nothing. Second the step: one `call Next_RNG` fills D with a random byte, and the entire "AI" is two of its bits. `bit 0, d` chooses the X direction (set means `inc a`, clear means `dec a`) and `bit 1, d` chooses the Y direction the same way. That is it. Each enemy wanders exactly one pixel on each axis per frame, steered by two bits of a generator you can already predict. Third the clamp: each axis is pinned between PLAYER_XMIN / PLAYER_XMAX and PLAYER_YMIN / PLAYER_YMAX (8 and 152, 8 and 128), the same bounds the player obeys. Fourth the damage: it packs the enemy position into (B, C) and the player position into (D, E) and calls Boxes_Overlap, the proximity test from Chapter 7. On a hit it removes one health per frame, with an `and a` / `ret z` floor so health never underflows past zero.

So there is no pathfinding, no aggression, no state. An enemy is a one-pixel drunkard's walk on two RNG bits, fenced into the playfield, that nibbles your health whenever it happens to stumble into you.

## Try it

If the walk is really driven by those `inc`/`dec` steps, freezing them should leave the enemies pinned to their spawn X and change the deterministic demo. The X step is `inc a` (byte `3c`) at offset $04d5 and `dec a` (byte `3d`) at $04d8. Replace both with `nop` (`00`):

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x4d5] = 0x00   # inc a (step right) -> nop
data[0x4d8] = 0x00   # dec a (step left)  -> nop
open("kgb-still.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-still.gb
xxd -s 0x4d5 -l 4 kgb-still.gb    # expect 0018 0100 around the patched steps
```

Boot kgb-still.gb headless, tick 300 frames, and read wResult at $C0B4. It changes from the clean $6A to $72. With the X step neutralised the enemies can only drift on Y, so their X coordinates at the end of the scripted demo differ from the clean run and the digest moves. Two zeroed bytes, aimed at the exact instructions you decoded as the random walk, are enough to prove that the enemies' wandering is nothing more than those two increments driven by two bits of the RNG.

---
[<- Previous](chapter-10-player-movement.md) | [Home](README.md) | [Next ->](chapter-12-bullets-and-scoring.md)
