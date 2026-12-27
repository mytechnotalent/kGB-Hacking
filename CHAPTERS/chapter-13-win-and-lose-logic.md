# Chapter 13 - Win and Lose Logic

By the end of this chapter you will have found kGB's single game-mode variable and the exact conditions that flip it to won or lost.

kGB has three outcomes you can see from the couch: you keep playing, you win, or you die. Three outcomes means the engine is almost certainly tracking a mode in one byte, and WRAM map wMode at $C0B5 is the obvious candidate: Chapter 9 showed Init_State clearing it to zero for "playing". So the question becomes: what writes a non-zero value there, and when? The symbol map names one routine that owns progression, Update_Game at $05e0. Read it whole:

```asm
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
```

The routine is a three-question cascade, and every write to wMode is spelled out as an immediate. The first question is death: load wHealth, `and a`, and if it is zero fall through to `ld a, 2` / `ld [wMode], a`. So mode 2 is "lost", and the only trigger is health reaching zero. If you are alive, the `jr nz` skips to the clear check.

The second question is whether the level is clear: load both wEnemyAlive flags, `or` them together, and `ret nz` while the result is non-zero. This is the guard that keeps the game running. As long as either enemy is alive, Update_Game returns here and does nothing more. Only when both flags are zero, both enemies defeated, does control reach the final check.

The third question is whether that was the last level: `ld a, [wLevel]`, `cp a, LEVEL_COUNT`, where LEVEL_COUNT is 3. `jr c` is taken when wLevel is below 3, jumping to Advance, which increments wLevel and calls Load_Level to spawn the next level's enemies (marking them alive again, which re-arms the clear guard). If wLevel is not below 3, you have just cleared level three, and the routine runs `ld a, 1` / `ld [wMode], a`. So mode 1 is "won", reachable only by clearing the final level. The three values line up exactly with the WRAM map: 0 playing, 1 won, 2 lost.

The pivot of the whole machine is that `ret nz` in the clear check. It is the one instruction standing between "still playing" and "the level is over", and it assembles to a single byte, `c0`, at offset $05f4.

## Try it

Knock out the clear guard and the game can no longer tell that enemies are still alive; it will treat every level as instantly cleared and race to the end. Replace the `ret nz` at $05f4 with a `nop` (`00`):

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x5f4] = 0x00   # clear-check 'ret nz' (c0) -> nop
open("kgb-win.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-win.gb
xxd -s 0x5f4 -l 1 kgb-win.gb    # expect 00
```

Boot kgb-win.gb headless, tick 300 frames, and read two bytes. Because the guard no longer returns, Update_Game runs the final check every frame regardless of the enemies: on level 1 and 2 it advances (`jr c` taken, wLevel incremented), and on level 3 `cp a, 3` is no longer below the bound, so it sets the won mode. Within a few frames the game climbs to the final level and declares victory on its own. wLevel at $C0A9 reads 3 and wMode at $C0B5 reads $01 (won), even though both enemies are still standing. One zeroed byte, placed on the exact instruction you identified as the clear guard, is enough to make kGB win itself.

---
[<- Previous](chapter-12-bullets-and-scoring.md) | [Home](README.md) | [Next ->](chapter-14-cracking-the-password-system.md)
