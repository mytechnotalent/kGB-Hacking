# Chapter 3 - Mapping WRAM

By the end of this chapter you can watch the running game and build the `$C0xx` variable map from scratch, naming each byte of live state.

A disassembly tells you what the code does; the memory map tells you what the code is about. On the Game Boy, all mutable game state lives in work RAM, the 8 KiB window starting at `$C000`. kGB uses only a small slice of it, and every meaningful variable sits in the first page, `$C0xx`. Your job in this chapter is to rebuild the map the author worked from, using nothing but observation and the disassembly, and then to check your answer against the source.

Start with the one landmark you already have. The shadow OAM, the sprite table copied to the PPU each frame, almost always sits at the base of work RAM, and kGB is no exception. It occupies `$C000` for 160 bytes, through `$C09F`. That means the interesting scalar variables begin at `$C0A0`. Now you hunt.

The technique is simple and powerful: poke the game, diff the memory. Boot the ROM in PyBoy, snapshot the `$C0A0..$C0BA` range, press a direction, snapshot again, and see which byte moved. Press and release a button and watch a different byte toggle between two values one frame apart. Take damage and watch a byte count down from 100. Each experiment labels one address. After a dozen such pokes you have the whole table, and it looks like this:

```asm
DEF wShadowOAM    EQU $C000                            ; shadow OAM, 160 bytes ($C000-$C09F)
DEF wInput        EQU $C0A0                            ; current pressed-button bitmask
DEF wPrevInput    EQU $C0A1                            ; previous frame button bitmask
DEF wPlayerX      EQU $C0A2                            ; player X position in pixels
DEF wPlayerY      EQU $C0A3                            ; player Y position in pixels
DEF wPlayerDir    EQU $C0A4                            ; player facing (0 down 1 up 2 left 3 right)
DEF wRNG          EQU $C0A5                            ; 16-bit RNG state ($C0A5-$C0A6)
DEF wHealth       EQU $C0A7                            ; player health
DEF wScore        EQU $C0A8                            ; enemies defeated this run
DEF wLevel        EQU $C0A9                            ; current level number (1-based)
DEF wEnemyX       EQU $C0AA                            ; enemy X positions (2 bytes)
DEF wEnemyY       EQU $C0AC                            ; enemy Y positions (2 bytes)
DEF wEnemyAlive   EQU $C0AE                            ; enemy alive flags (2 bytes)
DEF wBulletX      EQU $C0B0                            ; bullet X position
DEF wBulletY      EQU $C0B1                            ; bullet Y position
DEF wBulletDir    EQU $C0B2                            ; bullet travel direction
DEF wBulletActive EQU $C0B3                            ; bullet active flag
DEF wResult       EQU $C0B4                            ; self-check result byte
DEF wMode         EQU $C0B5                            ; game mode (0 playing 1 won 2 lost)
DEF wPassword     EQU $C0B6                            ; 4-byte level password ($C0B6-$C0B9)
DEF wSelfTest     EQU $C0BA                            ; password round-trip self-test result
```

Walk through what your pokes would have revealed. The two bytes at `$C0A0` and `$C0A1` move together one frame apart whenever you press anything: that is the current input and the previous-frame copy kept for edge detection. `$C0A2` and `$C0A3` track the player, and you can confirm their boot values are 80 and 72 (the player starts dead centre). `$C0A4` only ever holds 0 through 3, which screams "facing direction". The pair at `$C0A5..$C0A6` churns constantly even when you do nothing; that restlessness is the fingerprint of a running random-number generator, and indeed it is the 16-bit RNG state. `$C0A7` starts at 100 and only falls, so it is health; `$C0A8` only rises, so it is score; `$C0A9` holds 1 and advances, so it is the level.

Notice how the layout rewards a reverser. The two-byte fields (`wEnemyX`, `wEnemyY`, `wEnemyAlive`) are one byte per enemy, and kGB has two enemies, so each field is exactly two bytes wide. The bullet occupies a tidy four-byte cluster. And right after the bullet sit three control bytes that are pure gold: `wResult` is the self-check digest from Chapter 2, `wMode` tells you whether the game is playing, won, or lost, and `wPassword` is the four-byte level password that the second half of this book takes apart. The round-trip self-test flag `wSelfTest` closes the page at `$C0BA`.

With this map in hand you can read any routine in the game and know immediately what it is touching. An instruction that writes `[$C0A7]` is spending or restoring health; one that reads `[$C0B5]` is branching on the game mode. The map turns raw addresses into meaning.

## Try it

Rebuild the three state variables that are easiest to verify by watching them change. Boot the ROM, read the trio at `$C0A7..$C0A9`, and confirm the new-game values:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("health=%d score=%d level=%d" %
      (pb.memory[0xC0A7], pb.memory[0xC0A8], pb.memory[0xC0A9]))
print("player=(%d,%d)" % (pb.memory[0xC0A2], pb.memory[0xC0A3]))
pb.stop(save=False)
```

Expected output:

```
health=100 score=0 level=1
player=(80,72)
```

Health 100, score 0, level 1, player at (80, 72): the opening state of a fresh run, and proof that the three addresses you labelled by hand are the right ones.

---
[<- Previous](chapter-02-the-header-and-the-entry-point.md) | [Home](README.md) | [Next ->](chapter-04-finding-the-game-loop.md)
