# Preamble 4 - The Memory Map

By the end of this preamble you will know where code, graphics and game state live in the DMG's address space, so that any address you meet in kGB tells you immediately what kind of thing it is.

The SM83 reaches everything through one 16-bit address bus. That gives 65536 addresses, $0000 through $FFFF, and every byte the machine can touch has exactly one of them: cartridge code, video memory, game variables and hardware controls all share the same numbering. The single most useful skill when reading a disassembly is to glance at an address and know, from its value alone, which region it belongs to. Here is the map, region by region.

The bottom half, $0000-$7FFF, is the cartridge ROM. This is where kgb.gb is mapped and where all the code runs. Because kGB is a 32 KiB ROM-only cartridge with no memory-bank controller, both of its 16 KiB banks are fixed in place: nothing ever swaps what is visible here. That gives you the golden rule from the setup preamble, that on this cartridge the file offset equals the address, so byte 0x150 of the file is the instruction at $0150. A handful of low addresses in this region are special because the CPU jumps to them on hardware events; the one kGB uses is $0040, the VBlank interrupt vector, which holds a jump to the game's VBlank_Handler.

Next, $8000-$9FFF is video RAM, the memory the PPU reads to draw the screen. kGB puts its tile pixel data at the start of this region, $8000, and its background tile map at $9800, where it writes the status line every frame. Writing here while the screen is drawing is unsafe, which is the whole reason the game does its video work during VBlank.

The region $A000-$BFFF is reserved for cartridge RAM, the battery-backed save memory some games carry. kGB has none, so this region is simply empty on this cartridge; seeing an access here would itself be a clue that something is wrong.

Then comes $C000-$DFFF, work RAM, and this is the heart of the game to a reverse engineer. Every mutable value kGB owns lives in a tidy block at the very start of work RAM. The first 160 bytes, $C000-$C09F, are a shadow copy of the sprite list that gets sent to the real OAM each frame. From $C0A0 the live game variables run contiguously, and the map is worth memorising because you will return to it in nearly every chapter. From constants.inc, verbatim:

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
```

The block continues past this excerpt through enemy, bullet and bookkeeping bytes up to wSelfTest at $C0BA; the full map gets its own chapter. What matters here is the shape: human-sized variables, one or two bytes each, packed from $C0A0 upward. When a disassembled instruction reads or writes a $C0xx address, it is touching game state, and this table tells you which.

Near the top sits $FE00-$FE9F, the object attribute memory (OAM), the real sprite list the PPU draws. kGB builds sprites in its shadow copy at $C000 and transfers them here in bulk. Above that, $FF00-$FF7F holds the hardware control registers, the I/O ports: the joypad at $FF00, the LCD control at $FF40, the palettes, and the OAM DMA trigger among them. Finally, $FF80-$FFFE is HRAM, a small block of fast memory. kGB copies its OAM DMA routine here (hOAMDMA at $FF80) and, as you saw in the CPU preamble, parks its stack at the very top, $FFFE. The single byte above HRAM, $FFFF, is the interrupt enable register.

## Try it

Prove that game state lives exactly where the map says. Boot the ROM, let it settle, and read two work-RAM addresses directly:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("wLevel   @C0A9 =", pb.memory[0xC0A9])   # expect: 1
print("wPlayerX @C0A2 =", pb.memory[0xC0A2])   # expect: 80
```

Expect wLevel = 1 and wPlayerX = 80, the new-game level and the player's starting X. You read two meaningful game values by name, straight out of work RAM, purely because you knew which region of the address space to look in. That is the memory map doing its job.

---
[<- Previous](preamble-03-the-sharp-sm83-cpu.md) | [Home](README.md) | [Next ->](preamble-05-reading-sm83-assembly.md)
