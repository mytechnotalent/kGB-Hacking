# Chapter 9 - State Initialization

By the end of this chapter you will have traced the single routine that resets a kGB run and seen exactly how the starting health, score, level and RNG are set.

Every new game in kGB starts in precisely the same place. Boot the ROM a dozen times, tick past the logo, and the live state is byte-for-byte identical each time: health is 100, score is 0, level is 1, the player sits at the centre of the field, both enemies stand on level one's spawn marks, and the RNG holds its fixed seed. A game that reproduces itself this exactly has a single, deterministic reset path, and finding it tells you where every initial value in the game is written.

The symbol map points at Init_State at $0664. Read it in full:

```asm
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
```

The routine splits cleanly in two. The counters block writes the scalar state. HEALTH_START, which constants.inc fixes at 100, goes into wHealth. Then a single `xor a, a` produces a zero that is reused four times in a row, clearing wScore, wBulletActive, wPrevInput and wMode. Writing wMode to zero is what "playing" means; you will meet mode 1 and mode 2 in a later chapter. Finally `ld a, 1` sets wLevel to level one. That is every number a run begins with, laid out in the order the engine writes them.

The subsystems block delegates the rest to three routines you have already met or will meet by name. `call Init_RNG` stores the fixed seed into wRNG, which is why the "random" enemies replay identically. `call Init_Player` writes the start coordinates. `call Load_Level` reads level one's row out of the table from Chapter 8 and marks both enemies alive. In the binary those three calls assemble to `cd 0d 06`, `cd 26 05` and `cd 00 00`, that is, calls to $060d, $0526 and $0000, which the symbol map confirms are Init_RNG, Init_Player and Load_Level. Notice what Init_State does not touch: wResult, wSelfTest and wPassword are set elsewhere, during the boot self-checks, not here. This routine owns the live run and nothing else.

## Try it

The starting health is not a computed value; it is the immediate operand of the very first instruction. `ld a, HEALTH_START` assembles to `3e 64` at offset $0664, so the byte `64` (100) at $0665 is the entire difference between a full life bar and a short one. Halve it:

```python
data = bytearray(open("kgb.gb", "rb").read())
data[0x665] = 50   # HEALTH_START immediate: 100 -> 50
open("kgb-hp.gb", "wb").write(data)
```

```bash
rgbfix -v -p 0xFF kgb-hp.gb    # repair the header checksum so PyBoy accepts it
```

Boot kgb-hp.gb headless, tick 300 frames, and read two bytes. The live health at $C0A7 is now 50 instead of 100, confirming you moved the exact value Init_State writes. The demo digest wResult at $C0B4 changes from its clean $6A to $38, because the scripted demo starts the run at the new health and that number folds into the final digest. For a second, independent confirmation that the subsystem calls matter too, reseed the RNG as in Chapter 6: patching the seed to $1234 leaves Init_State's counters untouched yet still moves the digest to $3E, proving that the `call Init_RNG` on this very routine's second half is what feeds every later random step.

---
[<- Previous](chapter-08-the-level-table.md) | [Home](README.md) | [Next ->](chapter-10-player-movement.md)
