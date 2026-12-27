# Preamble 5 - Reading SM83 Assembly

By the end of this preamble you will recognise the handful of patterns that make up almost all SM83 code: loads, arithmetic, loops, calls and table lookups.

The Game Boy's CPU is a Sharp SM83, a close cousin of the Z80. Reversing kGB means reading its machine code, and the good news is that there is very little to learn. A few registers, a few instruction shapes, and the same patterns over and over. Once you can see those patterns, a screen of disassembly stops being noise and starts being a story.

The SM83 has one accumulator, `a`, where arithmetic happens, and six general registers: `b`, `c`, `d`, `e`, `h` and `l`. They pair up into 16-bit registers `bc`, `de` and `hl`, and `hl` is the one you point at memory. There is a flag register whose carry and zero flags drive every branch. Memory is little-endian: a 16-bit value is stored low byte first. That one fact explains a lot of what you will see.

## Loads move bytes around

Nothing computes until data is in a register. The load instruction `ld` does that, and square brackets mean "the byte at this address." Here are the first two instructions of `Make_Password` (at 00:0043 in the symbol map):

```asm
  ld   a, [wLevel]                                    ; load the level
  xor  a, PW_KEY0                                     ; obfuscate with the level key
```

The first line reads the byte at `wLevel` ($C0A9) into `a`. No brackets would mean a literal number instead. Reading loads is the first thing you do with any routine: follow what lands in `a`.

## Arithmetic, and the compare that is really a subtract

The accumulator does the maths. kGB's password encoder is a tour of the common operators:

```asm
  xor  a, PW_KEY0                                     ; obfuscate with the level key
  ...
  add  a, c                                           ; add to the running sum
  ...
  add  a, PW_KEY3                                     ; add the checksum key
```

`xor` flips bits against a key ($3B here), `add` sums. The subtle one is `cp`: it subtracts without storing the result, purely to set flags. You will see it everywhere a decision is made, paired with a conditional jump. `cp a, HIT_RANGE` followed by `jr nc` means "if `a` is greater than or equal to 8, branch." Learn to read `cp` + `jr` as a single thought: compare, then branch on the outcome.

## Loops count down with dec and jr nz

A loop on the SM83 is almost always a counter in a register, a `dec`, and a `jr nz` back to the top. The random-number routine `Next_RNG` (at 00:0618) advances eight bits like this:

```asm
.Next_RNG_Advance:
  ld   b, 8                                           ; advance eight bits for a fresh byte
.Next_RNG_Step:
  srl  h                                              ; shift the high byte right, bit 0 into carry
  rr   l                                              ; rotate the low byte right through carry
  ...
  dec  b                                              ; count down the eight shifts
  jr   nz, .Next_RNG_Step                             ; repeat until the byte is advanced
```

`b` is loaded with 8, the body runs, `dec b` drops it and sets the zero flag when it hits zero, and `jr nz` jumps back while it is not zero. Eight passes, then fall through. Any time you see a register set to a small number just before a label, suspect a loop.

## Calls stack up and ret unwinds

Subroutines use `call` to jump in and `ret` to come back. The main loop is nothing but a list of calls:

```asm
  call Read_Input                                     ; read the joypad into wInput
  ...
  call Update_Player                                  ; move the player from the input
  call Fire_Bullet                                    ; fire a bullet on a fresh A press
```

Reading a `call` is reading intent: the name tells you what happens, and you can dive into that routine later or stay at this altitude for now.

## Table lookups: base plus index in hl

When code reads from a data table, it builds an address in `hl`. `Load_Level` indexes the level table (four bytes per level) by adding a computed offset in `de` to the table base, then streams bytes with `ld a, [hl+]`, which reads and auto-increments:

```asm
  ld   hl, LEVELS                                     ; load the level table base
  add  hl, de                                         ; point at the current level row
.Load_Level_Enemy0:
  ld   a, [hl+]                                       ; load enemy 0 X, advance
```

Base into `hl`, index into `de`, `add hl, de`, then `[hl+]` to walk the row. That shape means "array access" every time.

## Try it

You do not need a disassembler to read the first instructions of `Make_Password`. Dump the raw bytes at its address and translate them by hand:

```bash
xxd -s 0x43 -l 9 kgb.gb
```

Expected output:

```
00000043: faa9 c0ee 3bea b6c0 4f                   .........O
```

Read it against what you just learned. `fa a9 c0` is `ld a, [$C0A9]` (that is `wLevel`, stored low byte first, so a9 c0 means $C0A9). `ee 3b` is `xor a, $3B` (PW_KEY0 = $3B). `ea b6 c0` is `ld [$C0B6], a` (store into `wPassword`). `4f` is `ld c, a`. That is exactly the source for `.Make_Password_Level`: load the level, XOR the key, store byte 0, start the running sum. You have just read machine code.

---
[<- Previous](preamble-04-the-memory-map.md) | [Home](README.md) | [Next ->](preamble-06-the-rom-file-and-the-cartridge-header.md)
