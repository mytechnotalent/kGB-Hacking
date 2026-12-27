# Appendix 7 - The Code Style

By the end of this appendix you will read kGB's source the way its author wrote it, so the disassembly's structure, names and comments work for you instead of against you.

A ROM you reverse was written by someone with conventions. kGB's are strict and consistent, and once you internalise them the source reads like prose. Every one of these conventions is visible in `src/`, and knowing them lets you predict where a routine starts, what a label means, and where the game's constants live.

## File headers

Every source file opens with a banner comment: `FILE`, `DESCRIPTION`, `AUTHOR`, `CREATION DATE` and `UPDATE DATE`. The description is a plain-English summary of the module's job. When you are orienting in an unfamiliar module, read this banner first; `rng.asm`'s tells you it is "A 16-bit ... generator [that] keeps the game deterministic from a fixed seed," which is the whole premise of the RNG chapter in one sentence.

## Routine documentation

Each routine carries a Doxygen-style block before it: `@brief` (one line), `@details` (the mechanism), `@param` (inputs, by register) and `@retval` (outputs). These are gold for a reverse engineer because they state the calling convention explicitly. `Boxes_Overlap` documents `@param b` first box X, `@param c` first box Y, `@param d` and `@param e` the second box, and `@retval cf set when the boxes overlap`. That tells you the routine takes its arguments in registers and returns a boolean in the carry flag, before you read a single instruction.

## Sections and labels

Code is placed with `SECTION "Name", ROM0`, sometimes pinned to an address (`SECTION "Main", ROM0[$0150]`). Exported routine labels end in `::` and appear in `kgb.sym`; this is the set of names you can break on and call. Inside a routine, every step has a local label beginning with `.`, and the names are descriptive and prefixed with the routine name: `Next_RNG` contains `.Next_RNG_Load_State`, `.Next_RNG_Advance`, `.Next_RNG_Step`, `.Next_RNG_No_Tap`, `.Next_RNG_Store_State` and `.Next_RNG_Return`. The symbol map lists these sub-labels too, so the structure of a routine is legible from `kgb.sym` alone, before you even open the source.

## Constants, never magic numbers

Values are named with `DEF name EQU value` in `constants.inc` and `hardware.inc`, and the code refers to the name. You see `xor a, PW_KEY0`, not `xor a, $3B`; `cp a, HIT_RANGE`, not `cp a, 8`; `ld a, IEF_VBLANK`, not `ld a, 1`. Constant names are uppercase; register names are prefixed `r` (`rLCDC`); WRAM symbols are prefixed `w` (`wHealth`); the HRAM symbol is prefixed `h` (`hOAMDMA`). When the disassembler shows you a bare number, the include files tell you its name and intent, so keep `constants.inc` open beside any listing.

## One instruction, one line, one comment

Every instruction sits on its own line with an aligned trailing comment that says what it does in plain words. The comments explain intent, not just mnemonics: in `Read_Input` the line `cpl` is annotated "invert so a pressed key reads as 1," which tells you why the joypad is complemented. kGB never packs several operations onto a line and never leaves a non-obvious step uncommented, so the comment column is a faithful running narration you can trust while reversing.

## Register conventions

kGB uses registers consistently. A is the working value for every load and arithmetic step. C is the running accumulator for the checksum sums in `Make_Password`, `Check_Password` and `Compute_Result`. B frequently holds a saved copy or a loop counter (`ld b, 8` in `Next_RNG`). HL is the pointer for table walks (`ld hl, DEMO`, `ld a, [hl+]`). DE carries paired values that must survive across calls, which is why `Run_Demo` pushes DE and HL around its `Update_*` calls: those routines clobber HL and DE, so the loop state is saved and restored. Recognising these roles lets you predict what a register means at any point in a routine.

## Boolean-in-carry idiom

Routines that answer a yes/no question return it in the carry flag: `scf` for true, `or a, a` for false (which clears carry while leaving A unchanged). `Boxes_Overlap` and `Check_Password` both do this, and callers branch with `jr c` / `jr nc`. Whenever you see a routine end in `scf; ret` on one path and `or a, a; ret` on another, you are looking at a predicate.

## Try it

Let the conventions guide a blind lookup. Without opening the source, run:

```bash
grep "Check_Password" kgb.sym
```

The sub-labels (`.Check_Password_Sum`, `.Check_Password_Compare`, `.Check_Password_Decode`, `.Check_Password_Fail`) spell out the routine's shape: it sums, compares, then either decodes or fails. You have read the algorithm's skeleton from names alone, which is exactly what the style is designed to let you do.

---
[<- Previous](appendix-6-debugging-with-mgba.md) | [Home](README.md) | [Next ->](appendix-8-troubleshooting.md)
