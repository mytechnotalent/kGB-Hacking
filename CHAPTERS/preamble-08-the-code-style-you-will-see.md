# Preamble 8 - The Code Style You Will See

By the end of this preamble you will know the structure and naming of the kGB code, so its patterns jump out at you instead of hiding.

Every ROM has a dialect. Before you reverse kGB in earnest it pays to learn its handwriting, because once you know the conventions, the symbol map reads like a table of contents and each routine reads like a short paragraph with a topic sentence. kGB is written in a strict, regular style, and that regularity is a gift to the person taking it apart.

## One concern per module

The game is split into small source modules, each owning one job: `input`, `rng`, `math`, `levels`, `player`, `enemy`, `bullet`, `password`, `demo`, `hud`, and so on. They are assembled separately and linked in a fixed order. You are reversing the single linked `kgb.gb`, but the modular origin still shows: related routines sit together, and the symbol map clusters by purpose. When you find one password routine, the others are next door.

## Routines announce themselves

Every routine is introduced by a structured comment block before you reach a single instruction. Here is the one above `Init_Player`, verbatim:

```asm
;
; @brief   Places the player at its start position.
;
; @details Stores the start coordinates and a default downward facing into the
;          player state in work RAM.
;
; @param   None
; @retval  None
;
```

In a disassembly these comments are gone, but the discipline behind them is not: each routine does one clearly nameable thing, takes its inputs in documented registers, and reports through documented registers or flags. When you read `Boxes_Overlap`, expecting a single clean job with a carry-flag result, you are reading with the grain.

## Labels tell you the control flow

kGB uses two kinds of labels, and the difference is load-bearing. A double-colon label like `Make_Password::` is an exported routine entry point; these are the names you see in `kgb.sym` with no dot. A dotted label like `.Make_Password_Level` is a local subsection inside that routine, and it reads as a named step. Look at the shape of the encoder:

```asm
Make_Password::
.Make_Password_Level:
  ...
.Make_Password_Score:
  ...
.Make_Password_Health:
  ...
.Make_Password_Checksum:
  ...
```

Those four sublabels are the four stages of building a password, spelled out. In the symbol map they appear as `Make_Password.Make_Password_Score` and friends, each with its own address, so the structure you are reading in the source is literally mapped onto the ROM. Subsection names are your free commentary on a stripped binary.

## Names reveal the memory map

Work-RAM variables carry a `w` prefix: `wLevel`, `wScore`, `wHealth`, `wPassword`, `wResult`. Hardware registers copied into high RAM carry `h`, as in `hOAMDMA`. Constants are shouty and grouped: button bits are `PADF_RIGHT`, `PADF_A`; the password keys are `PW_KEY0` through `PW_KEY3` ($3B, $5D, $1E, $7C); gameplay tuning is `HIT_RANGE`, `HEALTH_START`, `BULLET_SPEED`. When you watch memory in the emulator and see a write to $C0A9, the name `wLevel` tells you what you are looking at. The naming is the map.

## One instruction, one line, one comment

Every line holds a single instruction with a right-aligned comment stating its purpose, never a dense block of packed operations. That rhythm makes control flow easy to trace by eye and makes a patched or inserted instruction stand out as soon as the alignment breaks.

## Try it

The symbol map is where this style pays off first. List just the exported routine entry points, which are the lines with no dot:

```bash
grep -vE '\.' kgb.sym | grep -E '^00:' | head -20
```

You will see a tidy index of the game, including:

```
00:0043 Make_Password
00:0065 Check_Password
00:0097 Verify_Password
00:0150 Start
00:0186 Main_Loop
```

Each name is a routine, each address is where it lives in the ROM (and, because offset equals address, where it lives in the file). The dotted lines you filtered out are the subsections inside each routine. That two-level naming is the whole structure of kGB, handed to you for free.

---
[<- Previous](preamble-07-static-vs-dynamic-analysis.md) | [Home](README.md) | [Next ->](preamble-09-your-toolkit-pyboy-and-mgba.md)
