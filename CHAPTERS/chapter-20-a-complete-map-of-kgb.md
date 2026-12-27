# Chapter 20 - A Complete Map of kGB

By the end of this chapter you will hold every finding from this book in one place: an annotated map of the 32 KiB ROM, its work RAM, its golden values and the exact offsets you patched.

You started this book with 32768 unknown bytes. You end it able to point at any routine, name any variable, and predict the effect of changing a byte before you change it. This chapter is the reference that captures that, assembled from the symbol map of the ROM you built and verified against its running behaviour.

## The cartridge

kGB is a 32 KiB ROM-only cartridge (MBC0): no banking, no save RAM, no battery. That has one consequence you leaned on in every patch chapter: there is a single ROM bank, bank 0, and on it the file offset equals the CPU address. A routine the symbol map lists at `00:0521` is at file offset `$521`, so a hex editor and the disassembly speak the same coordinates. The DMG boot ROM runs its logo scroll first; cartridge code at `$0100` does not execute until frame 64, which is why every probe in this book ticks 300 frames before reading state.

## Routine map (bank 0)

These are the top-level entry points, in address order, from `kgb.sym`:

```
0000  Load_Level        load a level's enemy spawns into WRAM
0026  LEVELS            level data: 4 bytes per level, 3 levels
0043  Make_Password     encode level/score/health into 4 bytes
0065  Check_Password    validate a password, decode on success
0097  Verify_Password   round-trip self-test -> wSelfTest
00d8  Read_Input        sample the joypad into wInput
0150  Start             entry point: boot, self-checks, demo
0186  Main_Loop         the interactive game loop
01b8  Load_Font         copy the HUD font to VRAM tile 16+
01ca  Print_Dec3        print a byte as three decimal digit tiles
01f0  Draw_HUD          draw the "L.. S... H.." status bar
02fe  Fire_Bullet       spawn a bullet on a fresh A press
0327  Update_Bullet     advance the bullet and resolve hits
03ca  Update_Sprites    build shadow OAM from game state
0438  Run_Demo          replay the scripted demo with LCD off
0466  Compute_Result    fold final state into the wResult digest
0495  DEMO              the demo input script
04af  Update_Enemies    update every enemy for one frame
04bd  Update_One_Enemy  move one enemy, apply contact damage
0535  Update_Player     move the player from wInput
058e  Load_Tiles        copy the game tiles to VRAM $8000
05e0  Update_Game       level progress, win and lose logic
060d  Init_RNG          seed the LFSR with $ACE1
0618  Next_RNG          advance the LFSR, return the low byte
0639  Wait_VBlank       spin until the VBlank flag
065e  VBlank_Handler    OAM DMA each frame
0664  Init_State        reset all game state at boot
0685  Boxes_Overlap     the one proximity test for all collisions
069d  Install_OAMDMA    copy the DMA trampoline into HRAM
```

## Work RAM ($C0xx)

All mutable state lives in a tight block from `constants.inc`:

```
C0A0 wInput      C0A1 wPrevInput  C0A2 wPlayerX     C0A3 wPlayerY
C0A4 wPlayerDir  C0A5 wRNG (2)    C0A7 wHealth      C0A8 wScore
C0A9 wLevel      C0AA wEnemyX (2) C0AC wEnemyY (2)  C0AE wEnemyAlive (2)
C0B0 wBulletX    C0B1 wBulletY    C0B2 wBulletDir   C0B3 wBulletActive
C0B4 wResult     C0B5 wMode       C0B6 wPassword(4) C0BA wSelfTest
```

The 160-byte shadow OAM fills `$C000` to `$C09F` and is DMA'd to `$FE00` each VBlank.

## Golden values

These are the fixed numbers that let you tell a clean ROM from a patched one:

```
Password keys   PW_KEY0 $3B  PW_KEY1 $5D  PW_KEY2 $1E  PW_KEY3 $7C
Boot password   3A 5D 7A 8D         (level 1, score 0, health 100)
Self-test       wSelfTest = 1       (password round trip passes)
Demo digest     wResult   = $6A     (clean, deterministic)
RNG seed        $ACE1               (Galois LFSR, poly 0xB400)
Hardware        LCDC $93  BGP $E4  OBP0 $E4  IE $01
```

Forging rule: any `(P0, P1, P2)` is a valid password once you append `P3 = (P0 + P1 + P2 + $7C) AND $FF`. The demo digest is additive over level, score, health, player X/Y, enemy 0 X/Y and both RNG bytes.

## The patches, by offset

Every byte patch in this book, with the file offset (equal to the address) and the effect, confirmed against the running ROM:

```
$1F4   $1A -> $1C   HUD 'L' label becomes 'H'   ($9800 tile 26 -> 28)
$26..  40,40,120,100 -> 100,120,8,150   new level 1   (wResult $6A -> $E4)
$521   $3D -> $00   dec a -> nop: infinite health   (digest stays $6A; prove by contact)
$60E   $E1 -> $34   RNG seed low byte
$613   $AC -> $12   RNG seed high byte   (seed $ACE1 -> $1234, wResult $6A -> $3E)
```

After any of these, re-run `rgbfix -v -p 0xFF kgb.gb`. Each patch invalidates the header checksum at `$014D`, and the emulator refuses a cartridge whose header checksum is wrong, so the fix is the final step of every edit.

That is kGB, end to end. You found the game loop, the input handler and the RNG; you read the collision test that underlies all combat; you cracked and forged the password system; you turned the boot demo into a measurement instrument; and you rewrote health, levels, the seed and the HUD with surgical byte patches. Thirty-two kilobytes, fully mapped.

---
[<- Previous](chapter-19-the-hud-font-and-on-screen-text.md) | [Home](README.md) | [Next ->](appendix-1-sm83-instruction-reference.md)
