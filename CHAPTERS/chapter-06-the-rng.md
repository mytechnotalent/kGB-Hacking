# Chapter 6 - The RNG

By the end of this chapter you can recognise kGB's random-number generator for what it really is, recover its seed, and predict its sequence.

Enemies in kGB wander, and wandering needs randomness. But a game that is checked by a deterministic self-test cannot use real randomness, so somewhere there must be a pseudo-random generator that produces the same stream on every run. You already spotted its footprint in Chapter 3: the two bytes at `wRNG` (`$C0A5..$C0A6`) churn every frame even when you touch nothing. That restlessness is the fingerprint of a generator ticking over. Two bytes of state means a 16-bit generator. Now you find the code that drives it. The symbol map lists two routines, `00:060D Init_RNG` and `00:0618 Next_RNG`.

Seeding comes first:

```asm
Init_RNG::
.Init_RNG_Store_Seed:
  ld   a, LOW(RNG_SEED)                               ; load the seed low byte
  ld   [wRNG + 0], a                                  ; store the RNG state low byte
  ld   a, HIGH(RNG_SEED)                              ; load the seed high byte
  ld   [wRNG + 1], a                                  ; store the RNG state high byte
.Init_RNG_Return:
  ret                                                 ; return to caller
```

This is how you recover the seed. `RNG_SEED` is `$ACE1`; the routine splits it and stores the low byte `$E1` into `$C0A5` and the high byte `$AC` into `$C0A6`. The state is little-endian, so the 16-bit value reads back as `$ACE1`. If you had no source, you could recover the same number by breaking just after `Init_RNG` and reading the two bytes, or by seeking to the `ld a, n` immediates in the ROM: on this build the seed low byte lives at file offset `0x60E` and the high byte at `0x613`. Either way the seed is not a secret, it is baked into the cartridge.

Now the generator itself. This is the part worth slowing down for, because its shape invites a wrong guess:

```asm
Next_RNG::
.Next_RNG_Load_State:
  ld   a, [wRNG + 0]                                  ; load the RNG state low byte
  ld   l, a                                           ; place the low byte into l
  ld   a, [wRNG + 1]                                  ; load the RNG state high byte
  ld   h, a                                           ; place the high byte into h
.Next_RNG_Advance:
  ld   b, 8                                           ; advance eight bits for a fresh byte
.Next_RNG_Step:
  srl  h                                              ; shift the high byte right, bit 0 into carry
  rr   l                                              ; rotate the low byte right through carry
  jr   nc, .Next_RNG_No_Tap                           ; the shifted-out bit was zero, skip the tap
  ld   a, h                                           ; load the high byte
  xor  a, $B4                                         ; apply the 0xB400 tap polynomial high byte
  ld   h, a                                           ; store the high byte
.Next_RNG_No_Tap:
  dec  b                                              ; count down the eight shifts
  jr   nz, .Next_RNG_Step                             ; repeat until the byte is advanced
.Next_RNG_Store_State:
  ld   a, l                                           ; load the new low byte
  ld   [wRNG + 0], a                                  ; store the RNG state low byte
  ld   a, h                                           ; load the new high byte
  ld   [wRNG + 1], a                                  ; store the RNG state high byte
.Next_RNG_Return:
  ld   a, l                                           ; return the low byte as the result
  ret                                                 ; return to caller
```

A shift and a conditional XOR of a constant makes it tempting to shout "xorshift" and move on. Resist. Look at the structure of one step. `srl h` shifts the high byte right, dropping its bit 0 into carry; `rr l` rotates the low byte right, pulling that carry into bit 7 and ejecting the low byte's old bit 0 into carry. Together those two instructions shift the whole 16-bit state right by exactly one bit, with the bit that falls off the bottom left in carry. Then the `jr nc` tests that ejected bit: if it was 0, nothing more happens; if it was 1, the code XORs the constant `$B4` into the high byte before continuing.

That is not a xorshift. "Shift right one bit, and when the bit shifted out is 1, XOR a fixed constant into the state" is the exact definition of a Galois linear-feedback shift register. The constant marks the feedback taps: XORing `$B4` into the high byte corresponds to the tap polynomial `0xB400`. This polynomial is primitive for a 16-bit register, which is why its period is the maximal 65535, every non-zero 16-bit value is visited exactly once before the sequence repeats. A naive xorshift with a poorly chosen shift set could cycle in a handful of steps; this one marches through 65535 distinct states, so the enemies never fall into a short visible loop. Getting the polynomial exactly right is why `wResult` is so sensitive: change the seed or the tap and the entire stream, and therefore the whole demo, diverges.

The outer `ld b, 8` wrapper runs that single-bit step eight times per call, advancing the register a full byte at a time, and `Next_RNG` returns the new low byte in `a`. So each call to the generator consumes eight bits of the LFSR and hands back one fresh pseudo-random byte.

Because the whole thing is deterministic, prediction is just replay. Knowing the seed `$ACE1` and the step rule, you can compute every future state and output by hand, and the game will agree with you byte for byte on every run. That determinism is exactly what makes the boot-time self-check possible.

## Try it

Prove the generator is load-bearing by changing only its seed and watching the whole simulation move. The self-check digest `wResult` folds the final RNG state into its sum, so re-seeding shifts it. Patch the two seed immediates from `$ACE1` to `$1234`, re-stamp the header with `rgbfix`, and read `wResult`:

```python
# patch_seed.py
b = bytearray(open("kgb.gb", "rb").read())
b[0x60E] = 0x34      # RNG_SEED low  (was 0xE1)
b[0x613] = 0x12      # RNG_SEED high (was 0xAC)
open("kgb-seed1234.gb", "wb").write(b)
```

```bash
python3 patch_seed.py
rgbfix -v -p 0xFF kgb-seed1234.gb      # repair the header checksum or PyBoy rejects it
```

Then boot the patched ROM and read `$C0B4`. The clean ROM reports `wResult = $6A`; the re-seeded one reports:

```
wResult = 3E
```

One two-byte change to the seed moved the digest from `$6A` to `$3E`, because a different seed sends the Galois LFSR down a different path through its 65535 states and every enemy move that depends on it changes with it.

---
[<- Previous](chapter-05-the-joypad-handler.md) | [Home](README.md) | [Next ->](chapter-07-collision-detection.md)
