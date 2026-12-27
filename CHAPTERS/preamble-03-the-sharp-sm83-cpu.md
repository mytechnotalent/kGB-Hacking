# Preamble 3 - The Sharp SM83 CPU

By the end of this preamble you will know the registers and flags of the SM83 by name, so you can trace what every kGB routine does to them.

A disassembly is a list of instructions, but instructions only make sense once you know what they operate on. The SM83 has a small, fixed set of storage slots inside the CPU called registers, and almost every instruction in kGB reads or writes one of them. Learn the registers and the flags and you can step through any routine in the ROM in your head.

The star register is A, the accumulator. Arithmetic and logic happen in A: when the password code computes a checksum, the running total lives in A; when the RNG returns a byte, it comes back in A. There are six more general-purpose 8-bit registers named B, C, D, E, H and L. They hold working values, and they also pair up into 16-bit registers: B with C form BC, D with E form DE, and H with L form HL. The 16-bit pairs matter because an address is 16 bits, so a pointer into memory is kept in a pair, most often HL. When you read `ld a, [wRNG + 0]` the CPU uses a 16-bit address to fetch one byte into A.

Two more registers track where the program is and where its stack sits. PC, the program counter, holds the address of the next instruction; following PC is how you follow execution. SP, the stack pointer, marks the top of the stack, the scratch area the CPU uses to remember return addresses across `call` and `ret` and to stash registers with `push` and `pop`. kGB sets it up in its very first instructions:

```asm
.Start_Setup_CPU:
  di                                                  ; disable interrupts during setup
  ld   sp, $FFFE                                      ; set the stack pointer to the top of HRAM
```

It places the stack at $FFFE, the top of the small fast memory at the very end of the address space, and it does so with interrupts disabled (`di`) so that nothing can fire mid-setup; much later it re-enables them with `ei`. Watching SP tells you how deep the call chain is, and a stack that walks off into the wrong memory is a classic cause of a crash.

The register that repays the closest attention is F, the flags. You never load F directly; instead, arithmetic and comparison instructions set its individual bits as a side effect, and conditional jumps read them. The SM83 has four flags that matter. Z, the zero flag, is set when a result came out exactly zero. C, the carry flag, is set when an addition overflowed past 255 or a subtraction borrowed below 0. N records whether the last operation was a subtraction, and H is a half-carry used by decimal adjustment. Of these, Z and C are the two you will test constantly, because they are how the machine makes decisions.

Carry is worth dwelling on, because it is where byte-sized arithmetic reveals itself. A byte holds 0-255, so when a sum exceeds 255 the extra bit is lost from the byte and captured in the carry flag instead. kGB's password checksum is built on exactly this wrap. Here is Make_Password in full, verbatim from the ROM's source:

```asm
Make_Password::
.Make_Password_Level:
  ld   a, [wLevel]                                    ; load the level
  xor  a, PW_KEY0                                     ; obfuscate with the level key
  ld   [wPassword + 0], a                             ; store password byte 0
  ld   c, a                                           ; start the running sum
.Make_Password_Score:
  ld   a, [wScore]                                    ; load the score
  xor  a, PW_KEY1                                     ; obfuscate with the score key
  ld   [wPassword + 1], a                             ; store password byte 1
  add  a, c                                           ; add to the running sum
  ld   c, a                                           ; keep the running sum
.Make_Password_Health:
  ld   a, [wHealth]                                   ; load the health
  xor  a, PW_KEY2                                     ; obfuscate with the health key
  ld   [wPassword + 2], a                             ; store password byte 2
  add  a, c                                           ; add to the running sum
.Make_Password_Checksum:
  add  a, PW_KEY3                                     ; add the checksum key
  ld   [wPassword + 3], a                             ; store the checksum byte
  ret                                                 ; return to caller
```

Follow the arithmetic. A carries each obscured byte in turn, and register C holds the running sum between steps; the two `add a, c` instructions fold the score and health bytes back into the total. The final `add a, PW_KEY3` adds the checksum key, and because A is only eight bits wide each add can overflow past 255, losing the top bit from the byte and setting the carry flag instead. The byte that lands in wPassword + 3 is therefore the sum modulo 256. That automatic truncation is the whole checksum. Understanding that the CPU discards the high bits for you, and records the loss in C, is the difference between predicting the password system and guessing at it.

## Try it

Reproduce the checksum arithmetic the SM83 performs for the new-game password, and watch the byte wrap:

```python
p0, p1, p2 = 0x3A, 0x5D, 0x7A      # level, score, health bytes
PW_KEY3 = 0x7C
total = p0 + p1 + p2 + PW_KEY3
print(hex(total), "->", hex(total & 0xFF))   # expect: 0x18d -> 0x8d
```

Expect 0x18d -> 0x8d. The true sum is $18D, which does not fit in a byte; the SM83 keeps only the low eight bits, $8D, and sets the carry flag to record that bit 8 was lost. $8D is the fourth byte of the verified new-game password $3A $5D $7A $8D. You have just run the accumulator and the carry flag by hand.

---
[<- Previous](preamble-02-binary-and-hexadecimal.md) | [Home](README.md) | [Next ->](preamble-04-the-memory-map.md)
