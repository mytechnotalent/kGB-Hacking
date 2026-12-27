# Appendix 1 - SM83 Instruction Reference

By the end of this appendix you will recognise every SM83 instruction kGB executes, and know what each one does to the flags and how long it takes.

The Game Boy's CPU is a Sharp SM83: an eight-bit core in the same family as the Z80 and the Intel 8080, but with its own cut-down instruction set. When you reverse a ROM you are reading the bytes this core fetches, so the first thing to own is its register file. There are seven eight-bit registers (A, B, C, D, E, H, L) plus the flag register F. A is the accumulator: almost all arithmetic flows through it. The others pair up into sixteen-bit registers BC, DE and HL; HL is the usual pointer, which is why you see `ld [hl+], a` copying through memory all over kGB. SP is the sixteen-bit stack pointer, set once at boot with `ld sp, $FFFE`, and PC is the program counter.

## The flags

F holds four flags in its high nibble: Z (zero, set when a result is zero), N (set after a subtraction, used only by decimal adjust), H (half-carry from bit 3 to bit 4) and C (carry/borrow from bit 7). kGB leans on two of them constantly. Carry is how `Boxes_Overlap` reports a hit: it ends with `scf` (set carry) for an overlap or `or a, a` (which clears carry) for a miss, and the caller branches on `jr nc`. Zero is how loops end: `dec b` then `jr nz` counts the eight shifts in `Next_RNG`.

A flag column below reads Z N H C. A letter means the instruction sets that flag from the result, `0`/`1` means it is forced to that value, and `-` means it is left untouched.

## Timing

The SM83 runs at 4194304 Hz. Timing is quoted in machine cycles (M-cycles); one M-cycle is four clock ticks (T-states). The shortest instructions take 1 M-cycle, a memory access adds cycles, and a taken branch costs more than one not taken. The figures below are M-cycles.

## Data movement

| Instruction | Example in kGB | Flags | M-cycles |
|---|---|---|---|
| `ld r, r'` | `ld l, a` | - - - - | 1 |
| `ld r, n8` | `ld b, 8` | - - - - | 2 |
| `ld r, [hl]` / `ld [hl], r` | `ld a, [hl+]` | - - - - | 2 |
| `ld a, [n16]` / `ld [n16], a` | `ld a, [wLevel]` | - - - - | 4 |
| `ld rr, n16` | `ld hl, DEMO` | - - - - | 3 |
| `ld sp, n16` | `ld sp, $FFFE` | - - - - | 3 |
| `ldh a, [n8]` / `ldh [n8], a` | `ldh [rIE], a` | - - - - | 3 |
| `ldh a, [c]` / `ldh [c], a` | `ldh [c], a` | - - - - | 2 |
| `push rr` | `push de` | - - - - | 4 |
| `pop rr` | `pop hl` | - - - - | 3 |

`ld` is by far the most common instruction in kGB; the `ldh` forms are a one-byte shortcut for the `$FF00`-`$FFFF` page, which is why every hardware register and the OAM DMA trampoline are reached with `ldh`. The `[hl+]` form loads through HL and then increments HL, so a copy loop needs no separate pointer bump.

## Arithmetic and logic

| Instruction | Example in kGB | Flags | M-cycles |
|---|---|---|---|
| `add a, r` / `add a, n8` | `add a, c` | Z 0 H C | 1 / 2 |
| `sub a, r` / `sub a, n8` | `sub a, d` | Z 1 H C | 1 / 2 |
| `and r` / `and n8` | `and $0F` | Z 0 1 0 | 1 / 2 |
| `or r` | `or b` | Z 0 0 0 | 1 |
| `xor a, r` / `xor a, n8` | `xor a, PW_KEY0` | Z 0 0 0 | 1 / 2 |
| `cp a, r` / `cp a, n8` | `cp a, HIT_RANGE` | Z 1 H C | 1 / 2 |
| `inc r` | `inc a` | Z 0 H - | 1 |
| `inc rr` | `inc c` (as pair) | - - - - | 2 |
| `dec r` | `dec b` | Z 1 H - | 1 |
| `cpl` | `cpl` | - 1 1 - | 1 |

Three of these carry the whole password system. `xor a, PW_KEY0` obfuscates and, applied a second time, de-obfuscates (that is what makes `Make_Password` and `Check_Password` inverses). `add` folds the checksum. `cp` is a subtract that throws away the difference and keeps only the flags, so `cp a, b` followed by `jr nz` is the checksum compare. `cpl` complements A, and kGB uses the `cpl` / `inc a` pair in `Boxes_Overlap` as a two's-complement negate to take an absolute value, and uses `cpl` in `Read_Input` to turn the joypad's active-low lines into an active-high mask.

## Bit operations (CB-prefixed)

A handful of instructions are two bytes: a `$CB` prefix then the opcode. They cost an extra fetch.

| Instruction | Example in kGB | Flags | M-cycles |
|---|---|---|---|
| `bit n, r` | `bit 4, a` | Z 0 1 - | 2 |
| `swap r` | `swap a` | Z 0 0 0 | 2 |
| `srl r` | `srl h` | Z 0 0 C | 2 |
| `rr r` | `rr l` | Z 0 0 C | 2 |

`srl` shifts right and drops bit 0 into carry; `rr` rotates right through carry. The RNG's `srl h` then `rr l` shift the sixteen-bit state right one place as a unit, moving the bit that falls out of H through carry into the top of L. `swap` exchanges the nibbles of a byte, which is how `Read_Input` moves the d-pad bits into the high nibble.

## Control flow

| Instruction | Example in kGB | Flags | M-cycles (taken / not) |
|---|---|---|---|
| `jr e8` | `jr .Main_Loop_Wait` | - - - - | 3 |
| `jr cc, e8` | `jr nz, .Next_RNG_Step` | - - - - | 3 / 2 |
| `jp n16` | `jp Start` | - - - - | 4 |
| `call n16` | `call Read_Input` | - - - - | 6 |
| `ret` | `ret` | - - - - | 4 |
| `reti` | `reti` | - - - - | 4 |

`jr` takes a signed one-byte offset relative to the next instruction, so it is both shorter and faster than `jp` and is the branch kGB uses almost everywhere; `jp` appears only at the entry point (`jp Start`) and the interrupt vector. `call` pushes the return address and `ret` pops it. `reti` returns and re-enables interrupts in one step, which is exactly what the VBlank handler needs.

## Miscellaneous

| Instruction | Example in kGB | Flags | M-cycles |
|---|---|---|---|
| `nop` | `nop` (at `$0100`) | - - - - | 1 |
| `di` | `di` | - - - - | 1 |
| `ei` | `ei` | - - - - | 1 |
| `halt` | `halt` | - - - - | 1 |
| `scf` | `scf` | - 0 0 1 | 1 |

`di` and `ei` disable and enable the interrupt handler; `Start` runs `di` first so setup is not interrupted, and `ei` last once the VBlank interrupt is wired up. `halt` stops the CPU until the next interrupt, which is how the main loop sleeps until VBlank instead of spinning. `scf` sets carry unconditionally; paired with `or a, a` (which clears it) it is kGB's idiom for returning a boolean in the carry flag.

## Try it

Disassemble the first bytes of the ROM and match them to this table. With RGBDS installed:

```bash
xxd -s 0x100 -l 8 kgb.gb
```

The bytes are `00 c3 50 01 00 ...`: `00` is `nop`, and `c3 50 01` is `jp $0150`, the little-endian jump to `Start`. You have just read the entry point one opcode at a time, which is every disassembly in miniature.

---
[<- Previous](chapter-20-a-complete-map-of-kgb.md) | [Home](README.md) | [Next ->](appendix-2-hardware-register-reference.md)
