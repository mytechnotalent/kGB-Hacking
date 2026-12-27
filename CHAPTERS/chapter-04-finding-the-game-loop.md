# Chapter 4 - Finding the Game Loop

By the end of this chapter you can locate the main loop, recognise its `halt`, and name every per-frame update call in order.

Every game has a heartbeat: a loop that runs once per displayed frame, reads input, advances the world, and draws. Find it and the whole structure of the program opens up, because everything that happens during play hangs off that one loop. In kGB the loop is easy to find because `Start` falls straight into it. At the end of Chapter 2 we saw `Start` finish with `ei` and no jump; the very next bytes are the loop itself. The symbol map pins it at `00:0186 Main_Loop`.

```asm
Main_Loop::
.Main_Loop_Wait:
  halt                                                ; wait for the next interrupt
  call Draw_HUD                                       ; refresh the HUD during VBlank
.Main_Loop_Frame:
  call Read_Input                                     ; read the joypad into wInput
  ld   a, [wMode]                                     ; load the game mode
  and  a, a                                           ; test whether the game is still playing
  jr   nz, .Main_Loop_Idle                            ; freeze updates once won or lost
  call Update_Player                                  ; move the player from the input
  call Fire_Bullet                                    ; fire a bullet on a fresh A press
  call Update_Bullet                                  ; advance the bullet and resolve hits
  call Update_Enemies                                 ; move the enemies and apply contact
  call Update_Game                                    ; handle level progress and win or lose
  call Make_Password                                  ; refresh the password for current progress
  call Update_Sprites                                 ; write the entities into shadow OAM
  ld   a, [wInput]                                    ; load this frame's input
  ld   [wPrevInput], a                                ; remember it for edge detection
  jr   .Main_Loop_Wait                                ; loop forever
.Main_Loop_Idle:
  ld   a, [wInput]                                    ; load this frame's input
  ld   [wPrevInput], a                                ; remember it for edge detection
  jr   .Main_Loop_Wait                                ; loop while frozen
```

The first instruction is the key to the whole rhythm. `halt` stops the CPU until an interrupt fires. Back in `Start` the only interrupt enabled was VBlank, so `halt` here means precisely "sleep until the start of the next VBlank." That is how kGB locks itself to the 60 Hz display without a single timing loop: the hardware wakes it once per frame. The moment it wakes, it calls `Draw_HUD` while still inside the VBlank window, the one safe time to write the background map, then drops into `Main_Loop_Frame` to do the frame's real work.

The frame body reads like a pipeline, and the order is not incidental. First `Read_Input` samples the joypad into `wInput`. Then comes a gate: it loads `wMode`, ANDs it with itself to set the zero flag, and if the mode is non-zero it jumps to `Main_Loop_Idle`. Recall from the memory map that `wMode` is 0 while playing and 1 or 2 once the game is won or lost. So this one test freezes the entire simulation the instant the game ends: the player, bullet, and enemies stop updating, and only input bookkeeping continues. That is a clean, deliberate design you can exploit later: force `wMode` back to 0 and a "finished" game springs back to life.

When the game is still playing, the pipeline runs its seven updates in a fixed sequence: move the player, fire a bullet on a fresh A press, advance the bullet and resolve any hit, move the enemies and apply contact damage, handle level progress and the win or lose decision, refresh the password for the current progress, and finally write every entity into shadow OAM so the next VBlank's DMA shows them. The sequence matters. Input is sampled before movement; collisions are resolved after the bullet and enemies have moved; the sprites are written last so they reflect the final positions.

Both exits, the playing path and the idle path, end the same way: copy `wInput` into `wPrevInput` and jump back to `Main_Loop_Wait`. That copy is the mechanism behind edge detection. By remembering last frame's buttons, routines like `Fire_Bullet` can tell a freshly pressed A from one that is merely still held. Then `halt` again, and the heartbeat continues forever.

Notice what is not here. There is no drawing of sprites in the loop body beyond `Update_Sprites` populating shadow OAM; the actual copy to the PPU happens in `VBlank_Handler` at `$0040`, triggered by the same interrupt that wakes the `halt`. The loop and the interrupt handler share the frame between them.

## Try it

Confirm the `wMode` gate really controls the whole simulation. Break the loop open with mGBA: launch `mgba -g kgb.gb`, connect your debugger, and set a breakpoint at `Main_Loop_Frame` (`$018A`). Step past the `ld a, [wMode]` and watch the `jr nz` decision. On a fresh boot `wMode` is 0, so the branch is not taken and all seven updates run.

You can see the opposite case without play by forcing the flag. In PyBoy, write 1 to `wMode` after boot and observe that the player position stops responding to input because the pipeline now skips `Update_Player`:

```python
from pyboy import PyBoy
pb = PyBoy("kgb.gb", window="null")
for _ in range(300):
    pb.tick()
print("wMode at boot = %d" % pb.memory[0xC0B5])
```

Expected output:

```
wMode at boot = 0
```

Zero means "playing", which is why the full seven-call pipeline runs every frame of a fresh game.

---
[<- Previous](chapter-03-mapping-wram.md) | [Home](README.md) | [Next ->](chapter-05-the-joypad-handler.md)
