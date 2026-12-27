# Chapter 16 - The Demo Self-Check as a Measurement Tool

By the end of this chapter you will understand the one-byte digest kGB computes at boot, and use it as an oscilloscope: a single number that moves whenever a patch changes how the game actually runs.

Every reverse engineer wants a cheap, honest answer to "did my change do anything?" kGB hands you one for free. Before it ever shows an interactive frame, the ROM plays itself. `Start` calls `Run_Demo` at `00:0438`, which drives a fixed script of inputs through the real game logic with the LCD off, then folds the final state into a single byte at `wResult` (`$C0B4`). Because the script and the RNG seed are fixed, the digest is perfectly deterministic: the clean ROM always lands on `$6A`.

Here is the driver, from `src/demo.asm`:

```asm
Run_Demo::
.Run_Demo_Init:
  ld   hl, DEMO                                       ; point at the demo script
.Run_Demo_Next_Pair:
  ld   a, [hl+]                                       ; load the input byte, advance
  ld   d, a                                           ; keep the input in d
  ld   a, [hl+]                                       ; load the frame count, advance
  and  a, a                                           ; test for the end sentinel
  jr   z, .Run_Demo_Finish                            ; finish when the count is zero
  ld   e, a                                           ; keep the frame count in e
.Run_Demo_Frame:
  ld   a, d                                           ; load the scripted input
  ld   [wInput], a                                    ; publish it as this frame's input
  push de                                             ; save the input and frame count
  push hl                                             ; save the demo script pointer
  call Update_Player                                  ; move the player
  call Fire_Bullet                                    ; fire on a fresh A press
  call Update_Bullet                                  ; advance the bullet and resolve hits
  call Update_Enemies                                 ; move the enemies and apply contact
  call Update_Game                                    ; handle level progress and win or lose
  pop  hl                                             ; restore the demo script pointer
  pop  de                                             ; restore the input and frame count
  ld   a, d                                           ; load the scripted input again
  ld   [wPrevInput], a                                ; record it so A fires once per segment
  dec  e                                              ; decrement the frame count
  jr   nz, .Run_Demo_Frame                            ; loop over the segment's frames
  jr   .Run_Demo_Next_Pair                            ; advance to the next pair
.Run_Demo_Finish:
  call Compute_Result                                 ; checksum the final state
  ret                                                 ; return to caller
```

The script is a table of (input, frame-count) pairs ending in a zero count. Note the `push de` / `push hl` around the five `Update_` calls: those routines clobber `HL` and `DE`, so the demo must preserve its script pointer and loop counters across them. Leave the saves out and the demo walks into garbage, the program counter runs off into low memory, and the LCD never comes on; the whole measurement depends on this bookkeeping being right.

When the script ends, `Compute_Result` at `00:0466` builds the digest. It simply adds nine bytes of final state into one register, which wraps at 8 bits:

```asm
Compute_Result::
.Compute_Result_Sum:
  ld   a, [wLevel]                                    ; load the level
  ld   c, a                                           ; start the running sum
  ld   a, [wScore]                                    ; load the score
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wHealth]                                   ; load the health
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wPlayerX]                                  ; load the player X
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wPlayerY]                                  ; load the player Y
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wEnemyX + 0]                               ; load enemy 0 X
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wEnemyY + 0]                               ; load enemy 0 Y
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wRNG + 0]                                  ; load the RNG low byte
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wRNG + 1]                                  ; load the RNG high byte
  add  a, c                                           ; add to the sum
  ld   [wResult], a                                   ; store the state checksum
  ret                                                 ; return to caller
```

So the digest folds level, score, health, the player position, enemy 0's position and both RNG bytes into one value: `wResult = (level + score + health + playerX + playerY + enemyX0 + enemyY0 + rngLo + rngHi) AND $FF`. Change anything that alters where the player ends up, how the enemies wander, or how the RNG advances, and the sum changes. The clean value is `$6A`.

The RNG term makes it sensitive. kGB seeds its LFSR with `$ACE1`, loaded by `Init_RNG` at `00:060d` as two immediates: the low byte `$E1` at file offset `$60E` and the high byte `$AC` at `$613`. Change the seed and every random enemy step downstream changes, so the digest moves.

## Try it

Reseed the RNG with a two-byte patch and watch the digest jump. The offsets are exactly the two immediates `Init_RNG` loads:

```python
data = bytearray(open("kgb.gb", "rb").read())
assert data[0x60E] == 0xE1 and data[0x613] == 0xAC   # the $ACE1 seed
data[0x60E] = 0x34                                    # low byte  $E1 -> $34
data[0x613] = 0x12                                    # high byte $AC -> $12
open("kgb-seed.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-seed.gb
```

Then boot `kgb-seed.gb` and read `$C0B4`. The clean ROM reads `$6A`; seeded with `$1234` it reads `$3E`. Re-running `rgbfix -v` is not optional: any byte you change invalidates the header checksum at `$014D`, and PyBoy refuses a cartridge whose header checksum is wrong. From here on, treat `wResult` as your meter. In Chapter 18 a four-byte edit to the level table drives it to `$E4`; when a patch leaves it at `$6A`, you have learned something too, as the next chapter shows.

---
[<- Previous](chapter-15-forging-a-valid-password.md) | [Home](README.md) | [Next ->](chapter-17-patch-infinite-health.md)
