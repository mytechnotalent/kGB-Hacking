# Chapter 7 - Collision Detection

By the end of this chapter you can read kGB's box-overlap test, find the hit-range constant, and locate it in the ROM.

Something has to decide when a bullet strikes an enemy and when an enemy touches the player. In a game this small that decision is one short routine, and finding it is a matter of following the consequences. You know from the main loop that `Update_Bullet` resolves hits and `Update_Enemies` applies contact; both need the same question answered: are these two things close enough to count as touching? That shared question points to a shared helper. The symbol map names it `00:0685 Boxes_Overlap`, and its doc comment tells you the calling convention up front: the two boxes arrive in registers `b, c` and `d, e`.

```asm
Boxes_Overlap::
.Boxes_Overlap_X:
  ld   a, b                                           ; load the first box X
  sub  a, d                                           ; subtract the second box X
  jr   nc, .Boxes_Overlap_X_Test                      ; skip negation when already positive
  cpl                                                 ; complement for two's-complement negate
  inc  a                                              ; finish the negate to get the absolute value
.Boxes_Overlap_X_Test:
  cp   a, HIT_RANGE                                   ; compare the X distance with the range
  jr   nc, .Boxes_Overlap_None                        ; no overlap when X distance is too large
.Boxes_Overlap_Y:
  ld   a, c                                           ; load the first box Y
  sub  a, e                                           ; subtract the second box Y
  jr   nc, .Boxes_Overlap_Y_Test                      ; skip negation when already positive
  cpl                                                 ; complement for two's-complement negate
  inc  a                                              ; finish the negate to get the absolute value
.Boxes_Overlap_Y_Test:
  cp   a, HIT_RANGE                                   ; compare the Y distance with the range
  jr   nc, .Boxes_Overlap_None                        ; no overlap when Y distance is too large
.Boxes_Overlap_Yes:
  scf                                                 ; set carry to report an overlap
  ret                                                 ; return to caller
.Boxes_Overlap_None:
  or   a, a                                           ; clear carry to report no overlap
  ret                                                 ; return to caller
```

The routine tests the two axes independently, and each axis is the same three-step idea: find the distance, make it positive, compare it to a threshold. Take the X axis. `ld a, b` then `sub a, d` computes the signed difference of the two X coordinates. If the first box is to the right of the second the result is positive and the `sub` leaves carry clear, so `jr nc` skips ahead. If the first box is to the left the result went negative and borrowed, setting carry; the two instructions `cpl` and `inc a` then negate the accumulator in two's complement, turning the negative difference into its absolute value. Either way, by `Boxes_Overlap_X_Test` the accumulator holds `|box1X - box2X|`, a plain unsigned distance.

Now the threshold. `cp a, HIT_RANGE` compares that distance against the constant, and `jr nc` bails to `Boxes_Overlap_None` when the distance is greater than or equal to it. `cp` sets carry when the accumulator is less than the operand, so carry-clear means "distance >= HIT_RANGE", that is, too far apart on this axis. One axis failing is enough to declare no overlap, so the X test short-circuits straight to the "none" exit. If X passes, the Y block runs the identical computation on `c` and `e`.

The two exits encode the answer in the carry flag, the Game Boy's natural boolean channel for a test like this. `Boxes_Overlap_Yes` runs `scf` to set carry and returns; `Boxes_Overlap_None` runs `or a, a` to clear carry and returns. So the contract is simple: carry set means the boxes overlap, carry clear means they do not. Every caller just does `call Boxes_Overlap` and branches on carry.

The whole decision pivots on one number, `HIT_RANGE`. From the constants it is 8: two entities count as touching when they are within eight pixels on both axes. Since the game's tiles are 8 pixels wide, that threshold is one tile, a sensible "are these sprites on top of each other" test. This constant is a prime tampering target. Shrink it and nothing can ever hit; enlarge it and the player becomes a vacuum that destroys enemies from across the screen. Because the boot demo fires bullets and bumps enemies, any change to `HIT_RANGE` ripples into the self-check digest `wResult`.

## Try it

Find `HIT_RANGE` in the raw ROM. The constant is not stored in a data table; it is baked directly into the two `cp a, HIT_RANGE` comparisons as an immediate operand. Each of those assembles to `fe 08` (the opcode `fe` for `cp n`, then the value `08`). Dump the routine and you can see both of them:

```bash
$ xxd -s 0x685 -l 0x18 kgb.gb
00000685: 7892 3002 2f3c fe08 300c 7993 3002 2f3c  x.0./<..0.y.0./<
00000695: fe08 3002 37c9 b7c9                      ..0.7...
```

Expected result: two `fe08` pairs, one for the X test and one for the Y test, framed by the recognisable negate-and-compare pattern (`2f 3c` is `cpl` then `inc a`) and ending in `37 c9` (`scf`; `ret`) and `b7 c9` (`or a`; `ret`). The `08` bytes at file offsets `0x68C` and `0x696` are the hit range. To experiment, change both to a larger value such as `40`, re-run `rgbfix -v -p 0xFF`, and watch `wResult` shift as the demo's collisions start landing from much farther away.

---
[<- Previous](chapter-06-the-rng.md) | [Home](README.md) | [Next ->](chapter-08-the-level-table.md)
