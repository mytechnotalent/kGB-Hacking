;
; FILE: rng.asm
;
; DESCRIPTION:
; kGB pseudo-random number generator. A 16-bit Galois LFSR keeps the game
; deterministic from a fixed seed, so the same inputs always replay the same.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "RNG", ROM0                                   ; code section

;
; @brief   Seeds the RNG with the fixed start value.
;
; @details Stores RNG_SEED into the 16-bit RNG state so every run that reads
;          the RNG produces the same sequence.
;
; @param   None
; @retval  None
;
Init_RNG::
.Init_RNG_Store_Seed:
  ld   a, LOW(RNG_SEED)                               ; load the seed low byte
  ld   [wRNG + 0], a                                  ; store the RNG state low byte
  ld   a, HIGH(RNG_SEED)                              ; load the seed high byte
  ld   [wRNG + 1], a                                  ; store the RNG state high byte
.Init_RNG_Return:
  ret                                                 ; return to caller

;
; @brief   Advances the RNG and returns the next 8-bit value.
;
; @details Advances a 16-bit Galois LFSR (maximal-length tap polynomial
;          0xB400) by eight bits and returns the new low byte in a. The state
;          has period 65535, so the enemies wander without repeating.
;
; @param   None
; @retval  a   the next pseudo-random byte
;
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
