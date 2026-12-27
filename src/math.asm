;
; FILE: math.asm
;
; DESCRIPTION:
; kGB collision helper. Tests whether two entity boxes overlap, used for
; bullet-enemy hits and enemy-player contact.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Math", ROM0                                  ; code section

;
; @brief   Tests whether two 8x8 boxes overlap.
;
; @details Computes the absolute distance on each axis between (b,c) and
;          (d,e). If both distances are below HIT_RANGE the boxes overlap and
;          carry is set, otherwise carry is cleared.
;
; @param   b   first box X
; @param   c   first box Y
; @param   d   second box X
; @param   e   second box Y
; @retval  cf  set when the boxes overlap
;
Boxes_Overlap::
.Boxes_Overlap_X:
  ld   a, b                                           ; load the first box X
  sub  a, d                                           ; subtract the second box X
  jr   nc, .Boxes_Overlap_X_Test                      ; skip negation when already positive
  cpl                                                 ; complement for two's-complement negate
  inc  a                                              ; finish the negate to get the absolute value
.Boxes_Overlap_X_Test:
  cp   a, HIT_RANGE                                   ; compare the X distance with the range
  jr   nc, .Boxes_Overlap_None                        ; no overlap when X distance is too large
.Boxes_Overlap_Y:
  ld   a, c                                           ; load the first box Y
  sub  a, e                                           ; subtract the second box Y
  jr   nc, .Boxes_Overlap_Y_Test                      ; skip negation when already positive
  cpl                                                 ; complement for two's-complement negate
  inc  a                                              ; finish the negate to get the absolute value
.Boxes_Overlap_Y_Test:
  cp   a, HIT_RANGE                                   ; compare the Y distance with the range
  jr   nc, .Boxes_Overlap_None                        ; no overlap when Y distance is too large
.Boxes_Overlap_Yes:
  scf                                                 ; set carry to report an overlap
  ret                                                 ; return to caller
.Boxes_Overlap_None:
  or   a, a                                           ; clear carry to report no overlap
  ret                                                 ; return to caller
