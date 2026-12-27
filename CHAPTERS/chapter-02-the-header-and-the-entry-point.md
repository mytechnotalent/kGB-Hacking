# Chapter 2 - The Header and the Entry Point

By the end of this chapter you can follow the jump at `$0100` into Start and read the boot sequence instruction by instruction.

In the last chapter you found four bytes at `$0100` that decode to `nop` and `jp $0150`. Those bytes are not arbitrary; they are law. The DMG boot ROM, after it scrolls the Nintendo logo and validates the header, always hands control to `$0100`. There is only room for a few bytes there before the cartridge header proper begins at `$0104`, so the universal convention is a `nop` and a jump to the real code. kGB follows it exactly. Here is the section that lays out that region:

```asm
SECTION "Header", ROM0[$0100]
  nop                                                 ; required no-op before the jump
  jp   Start                                          ; jump to the program start
  ds   $0150 - @, $00                                 ; reserve the rest of the header

SECTION "VBlank Interrupt", ROM0[$0040]
  jp   VBlank_Handler                                 ; jump to the VBlank handler
```

Two things are worth noticing. First, `ds $0150 - @, $00` reserves every byte from the end of the jump up to `$0150` and fills it with zero. That is the stretch `rgbfix` later overwrites with the logo and header fields, which is why the file's `$0104..$014F` is full of logo data and not code. Second, there is a second section pinned at `$0040`. That address is the VBlank interrupt vector, the fixed location the CPU jumps to when a VBlank interrupt fires. kGB puts a single `jp VBlank_Handler` there. File that away: the game's per-frame heartbeat runs through `$0040`, and we will chase it down when we study the main loop.

The jump target, `Start`, is pinned at `$0150`, immediately after the reserved header. The symbol map confirms it: `00:0150 Start`. This is the first instruction that is genuinely the game's own. Read it as a checklist of everything a Game Boy program must do before it can safely draw:

```asm
Start::
.Start_Setup_CPU:
  di                                                  ; disable interrupts during setup
  ld   sp, $FFFE                                      ; set the stack pointer to the top of HRAM
.Start_Blank_Screen:
  call Wait_VBlank                                    ; wait for VBlank before touching the LCD
  call LCD_Off                                        ; turn the LCD off
.Start_Load_Assets:
  call Load_Tiles                                     ; load the tile graphics into VRAM
  call Load_Font                                      ; load the HUD font into VRAM
  call Clear_BG                                       ; clear the background map
  call Init_Palettes                                  ; program the palettes
  call Install_OAMDMA                                 ; copy the OAM DMA routine into HRAM
.Start_Self_Check:
  call Verify_Password                                ; round-trip self-test the password
  call Init_State                                     ; set up state for the demo
  call Run_Demo                                       ; replay the demo and store the result
.Start_Init_State:
  call Clear_Shadow_OAM                               ; clear the shadow OAM
  call Init_State                                     ; reset health, score, level, player, enemies
  call Update_Sprites                                 ; write the entities into shadow OAM
.Start_Enable_Video:
  call LCD_On                                         ; turn the LCD on
  ld   a, IEF_VBLANK                                  ; load the VBlank interrupt enable bit
  ldh  [rIE], a                                       ; enable the VBlank interrupt
  xor  a, a                                           ; load zero
  ldh  [rIF], a                                       ; clear any pending interrupts
  ei                                                  ; enable interrupts
```

The shape is textbook, and each labelled block is a phase. `Start_Setup_CPU` kills interrupts and parks the stack pointer at `$FFFE`, the top of high RAM, so the stack grows downward through HRAM. `Start_Blank_Screen` waits for a VBlank and then switches the LCD off, because VRAM can only be written freely while the screen is dark. `Start_Load_Assets` fills VRAM with tiles, the HUD font, a cleared background, and palettes, and copies the OAM DMA routine into HRAM where it must live to run during transfers.

Then comes the block that makes kGB such a good teaching target: `Start_Self_Check`. Before the game is ever interactive, it runs `Verify_Password`, re-initialises state, and runs `Run_Demo`. That demo replays a scripted session with the screen off and folds the final state into a one-byte digest. This is the `wResult = $6A` you read in Chapter 1. The ROM measures itself at boot, which means any byte you change that touches the simulation will move that number. Keep that in mind; it is the lever you will pull again and again.

Finally `Start_Init_State` resets the real game state and sprites, and `Start_Enable_Video` turns the LCD back on, enables only the VBlank interrupt (`IEF_VBLANK`), clears pending flags, and runs `ei`. The very next instruction after `ei` falls through into the main loop, which is the subject of Chapter 4.

## Try it

Prove to yourself that `$0100` really sends control to `$0150` and that `Start` leaves the hardware in the documented state. Boot the ROM in mGBA with the GDB stub (`mgba -g kgb.gb`), connect your debugger, and set a breakpoint at `$0150`. It should fire once, early. Let it run to the main loop, then read the LCD control register. In PyBoy the same end-state check is one probe:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("LCDC=%02X IE=%02X" % (pb.memory[0xFF40], pb.memory[0xFFFF]))
pb.stop(save=False)
```

Expected output:

```
LCDC=93 IE=01
```

`LCDC = $93` is the LCD on with background and sprites enabled; `IE = $01` is VBlank-only, exactly what `Start_Enable_Video` set. You have confirmed the boot path end to end.

---
[<- Previous](chapter-01-first-contact-loading-the-rom.md) | [Home](README.md) | [Next ->](chapter-03-mapping-wram.md)
