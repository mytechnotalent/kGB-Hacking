# Appendix 6 - Debugging with mGBA

By the end of this appendix you will be able to set breakpoints, watch memory live, and single-step kGB in mGBA, so you can watch a routine run instead of only reasoning about it.

PyBoy answers "what is the state after boot?". mGBA answers "what happens, instruction by instruction, while the code runs?". It is a cycle-accurate emulator with a debugger, and it shines when you need to stop inside a routine and inspect registers mid-flight. Install it with `brew install mgba`; kGB is developed against mGBA 0.10.5.

## Two ways in

mGBA offers a built-in debugger and a GDB stub. The built-in debugger is reached from the running emulator (Tools -> Game state views and the scripting/debugger console, depending on build). The GDB stub is the more powerful route for assembly work: mGBA opens a port that a standard GDB speaks to, giving you breakpoints, stepping and memory reads with familiar commands.

## Launching with the GDB stub

Start mGBA and expose the stub, then point GDB at it:

```bash
mgba -g kgb.gb
```

The `-g` flag starts the GDB server (its default port is 2345) and halts the CPU waiting for a connection. In another terminal:

```bash
gdb
(gdb) target remote localhost:2345
```

You are now attached at the CPU's current point, before kGB has run.

## Breakpoints

Because file offset equals address on this ROM, the addresses in `kgb.sym` are exactly what you break on. Set a breakpoint at the password encoder and let the program run to it:

```text
(gdb) break *0x0043        # Make_Password, from kgb.sym
(gdb) continue
```

When execution stops there you are at the first instruction of `Make_Password`, which loads `wLevel`. Good addresses to break on, read straight from `kgb.sym`: `Start` at `0x0150`, `Make_Password` at `0x0043`, `Check_Password` at `0x0065`, `Run_Demo` at `0x0438` and `Compute_Result` at `0x0466`. Always confirm the address in the symbol map you built, because relinking can move routines.

## Stepping and registers

Step one instruction at a time and watch the registers change:

```text
(gdb) stepi                # execute one instruction
(gdb) info registers       # a, f, bc, de, hl, sp, pc
```

Stepping through `Make_Password` you will see A load the level, `xor` with `$3B`, and the running sum build in C: the exact arithmetic the disassembly promises, now observed. When C holds the expected checksum and the routine writes `wPassword + 3`, you have watched the checksum being born.

## Watching memory

Read any address with GDB's memory examine. kGB's state lives in WRAM, so to watch the live password:

```text
(gdb) x/4xb 0xC0B6         # wPassword: four bytes P0 P1 P2 P3
```

On the new-game state this shows `3a 5d 7a 8d`. Read the digest the same way with `x/xb 0xC0B4` (`0x6a`) and the self-test with `x/xb 0xC0BA` (`0x01`). mGBA's own memory viewer window shows the same bytes in a scrolling hex grid if you prefer a visual; set it to the `$C000` page to watch all of kGB's state at once.

## A worked session

Suppose you want to prove that `Check_Password` rejects a bad checksum. Break at `Check_Password` (`0x0065`), continue until the game builds and validates a password, and step to the compare at its `.Check_Password_Compare` label. Inspect A (the stored checksum) and B (the recomputed one): on a valid password they match and the routine runs `scf` and returns with carry set; corrupt `wPassword + 3` in the memory viewer first and you will watch the `jr nz` divert to `.Check_Password_Fail`, which clears carry. You have confirmed the accept/reject logic by seeing the branch taken, not by trusting the listing.

## Try it

Attach, break at `Start`, and confirm the stack pointer setup:

```bash
mgba -g kgb.gb
```

```text
(gdb) target remote localhost:2345
(gdb) break *0x0150
(gdb) continue
(gdb) stepi
(gdb) info registers sp
```

After the first two instructions of `Start` (`di` then `ld sp, $FFFE`) the stack pointer reads `0xFFFE`, the top of HRAM. You have just watched the machine set up its own stack, the very first thing kGB does.

---
[<- Previous](appendix-5-analysis-with-pyboy.md) | [Home](README.md) | [Next ->](appendix-7-the-code-style.md)
