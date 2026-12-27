# Preamble 1 - What Is the Game Boy?

By the end of this preamble you will understand the DMG hardware you are about to reverse: the SM83 CPU that runs the code, the PPU that draws the screen, and the memory map that ties them together.

The original Game Boy, codenamed DMG, is a small enough machine that one person can hold the whole thing in their head, which is exactly why it is such a good place to learn reverse engineering. There is no operating system, no hidden firmware intercepting your calls, no multitasking. When kGB runs, its instructions *are* the only instructions executing. Whatever the ROM says to do, the hardware does, and nothing else is in the way. To reverse the ROM you only need to understand three things: the processor, the picture-maker, and the map of addresses they share.

The processor is a Sharp SM83, an 8-bit CPU closely related to the Z80 and the Intel 8080. "8-bit" means its natural unit of work is a single byte: its accumulator holds one byte, most of its instructions move or combine bytes, and arithmetic wraps around at 256. It can also treat certain register pairs as 16-bit values to hold addresses, and when it stores a 16-bit value in memory it writes the low byte first. That is called little-endian storage, and you will meet it constantly. kGB keeps its random-number state at wRNG as two bytes, low byte then high byte, so the seed value $ACE1 appears in memory as $E1 followed by $AC. Read a 16-bit value backwards and every address you compute will be wrong, so the byte order is the first habit to build.

The picture-maker is the PPU, the pixel-processing unit. The DMG screen is 160 by 144 pixels, and the PPU does not think in pixels but in tiles: 8-by-8 blocks of pixels stored in video RAM. kGB loads its tile graphics to VRAM starting at $8000, and uses a tiny set of them: tile 0 is blank, tile 1 is the player, tile 2 an enemy, tile 3 a bullet, and the HUD font lives in tiles 16 through 29 holding the digits, the letters L, S and H, and a blank. A background map at $9800 tells the PPU which tile to draw in each cell of the screen; kGB redraws its status line there every frame. Moving objects are drawn as sprites through a separate list called OAM. The colours come from palette registers: kGB programs the background palette BGP and object palette OBP0 both to $E4, the standard four-shade mapping.

The PPU also gives the CPU its heartbeat. Once per frame the screen finishes drawing and enters a brief blanking period, VBlank, during which it is safe to touch video memory. The hardware can fire an interrupt at that moment, and kGB uses it as its clock: the main loop does one frame of work per VBlank, forever. There is a subtlety the boot process imposes. When a DMG powers on, its built-in boot ROM scrolls the Nintendo logo before handing control to the cartridge at $0100, and that handoff does not happen until frame 64. Any automated probe therefore has to let the machine settle before reading game state; this book ticks 300 frames to be safe.

Tying the two together is the memory map, a single 16-bit address space of 65536 bytes that both the CPU and the PPU reach into. The cartridge ROM is mapped low, at $0000-$7FFF. Video RAM sits at $8000, work RAM (where all of kGB's mutable state lives) at $C000, the sprite list at $FE00, and the hardware control registers up at $FF00 and above. Everything the game does is reads and writes somewhere in this one flat space, which is why mapping it is the subject of its own preamble shortly.

## Try it

Watch the PPU come to life. Boot the ROM headless, let it settle past the boot logo, and read the LCD control register and background palette the game programmed:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("LCDC", hex(pb.memory[0xFF40]))   # expect: 0x93
print("BGP",  hex(pb.memory[0xFF47]))   # expect: 0xe4
print("OBP0", hex(pb.memory[0xFF48]))   # expect: 0xe4
```

Expect LCDC = $93 and both palettes = $E4. The $93 in LCDC is four bits set at once: the LCD is on, background tiles are read from $8000, and both the background and the objects are enabled. You have just read the hardware state kGB establishes before it ever draws a frame, straight out of the registers, without a single line of its source.

---
[<- Previous](preamble-00-setup.md) | [Home](README.md) | [Next ->](preamble-02-binary-and-hexadecimal.md)
