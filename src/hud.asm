;
; FILE: hud.asm
;
; DESCRIPTION:
; kGB heads-up display. Loads a small font into VRAM and draws the level,
; score and health onto the top background row each frame.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "HUD", ROM0                                   ; code section

;
; @brief   Loads the font tiles into VRAM.
;
; @details Copies the font glyph data to VRAM starting at tile index 16
;          ($8000 + 16 * 16), so the HUD can print digits and labels.
;
; @param   None
; @retval  None
;
Load_Font::
.Load_Font_Init:
  ld   hl, FontData                                   ; load the font source address
  ld   de, $8000 + 16 * 16                            ; load the VRAM destination (tile 16)
  ld   bc, FontData_End - FontData                    ; load the number of bytes to copy
.Load_Font_Loop:
  ld   a, [hl+]                                       ; load a font byte, advance source
  ld   [de], a                                        ; store the byte into VRAM
  inc  de                                             ; advance the VRAM destination
  dec  bc                                             ; decrement the byte counter
  ld   a, b                                           ; load the counter high byte
  or   a, c                                           ; test whether the counter reached zero
  jr   nz, .Load_Font_Loop                            ; loop until every byte is copied
.Load_Font_Return:
  ret                                                 ; return to caller

;
; @brief   Prints a byte as three decimal digits.
;
; @details The value is in a and the destination background address is in hl.
;          Writes the hundreds, tens and ones digit tiles (tile 16 is '0').
;
; @param   a   value to print (0-255)
; @param   hl  background map destination
; @retval  None
;
Print_Dec3::
.Print_Dec3_Hundreds:
  ld   b, 0                                           ; clear the hundreds counter
.Print_Dec3_Hundreds_Loop:
  cp   a, 100                                         ; compare with one hundred
  jr   c, .Print_Dec3_Hundreds_Done                   ; stop when below one hundred
  sub  a, 100                                         ; remove one hundred
  inc  b                                              ; count a hundred
  jr   .Print_Dec3_Hundreds_Loop                      ; keep counting hundreds
.Print_Dec3_Hundreds_Done:
  push af                                             ; save the remainder
  ld   a, b                                           ; load the hundreds count
  add  a, 16                                          ; convert to a digit tile
  ld   [hl+], a                                       ; write the hundreds digit
  pop  af                                             ; restore the remainder
.Print_Dec3_Tens:
  ld   b, 0                                           ; clear the tens counter
.Print_Dec3_Tens_Loop:
  cp   a, 10                                          ; compare with ten
  jr   c, .Print_Dec3_Tens_Done                       ; stop when below ten
  sub  a, 10                                          ; remove ten
  inc  b                                              ; count a ten
  jr   .Print_Dec3_Tens_Loop                          ; keep counting tens
.Print_Dec3_Tens_Done:
  push af                                             ; save the ones
  ld   a, b                                           ; load the tens count
  add  a, 16                                          ; convert to a digit tile
  ld   [hl+], a                                       ; write the tens digit
  pop  af                                             ; restore the ones
.Print_Dec3_Ones:
  add  a, 16                                          ; convert the ones to a digit tile
  ld   [hl+], a                                       ; write the ones digit
  ret                                                 ; return to caller

;
; @brief   Draws the HUD on the top background row.
;
; @details Writes the level, score and health with their labels to the first
;          background row. Call during VBlank so the writes are not visible.
;
; @param   None
; @retval  None
;
Draw_HUD::
.Draw_HUD_Level:
  ld   hl, $9800                                      ; top-left background cell
  ld   a, 26                                          ; 'L' label tile
  ld   [hl], a                                        ; write the level label
  ld   hl, $9801                                      ; next cell
  ld   a, [wLevel]                                    ; load the level
  add  a, 16                                          ; convert to a digit tile
  ld   [hl], a                                        ; write the level digit
.Draw_HUD_Score:
  ld   hl, $9803                                      ; score label cell
  ld   a, 27                                          ; 'S' label tile
  ld   [hl], a                                        ; write the score label
  ld   a, [wScore]                                    ; load the score
  ld   hl, $9804                                      ; score digits cell
  call Print_Dec3                                     ; print the score
.Draw_HUD_Health:
  ld   hl, $9808                                      ; health label cell
  ld   a, 28                                          ; 'H' label tile
  ld   [hl], a                                        ; write the health label
  ld   a, [wHealth]                                   ; load the health
  ld   hl, $9809                                      ; health digits cell
  call Print_Dec3                                     ; print the health
  ret                                                 ; return to caller

;
; The font glyphs, 14 tiles starting at tile index 16: '0'-'9', 'L', 'S', 'H'
; and a blank. Each glyph is 16 bytes of 2bpp data.
;
FontData:
  db   $38,$38,$44,$44,$4C,$4C,$54,$54                ; '0' rows 0-3
  db   $64,$64,$44,$44,$38,$38,$00,$00                ; '0' rows 4-7
  db   $10,$10,$30,$30,$10,$10,$10,$10                ; '1' rows 0-3
  db   $10,$10,$10,$10,$38,$38,$00,$00                ; '1' rows 4-7
  db   $38,$38,$44,$44,$04,$04,$08,$08                ; '2' rows 0-3
  db   $10,$10,$20,$20,$7C,$7C,$00,$00                ; '2' rows 4-7
  db   $7C,$7C,$08,$08,$10,$10,$08,$08                ; '3' rows 0-3
  db   $04,$04,$44,$44,$38,$38,$00,$00                ; '3' rows 4-7
  db   $08,$08,$18,$18,$28,$28,$48,$48                ; '4' rows 0-3
  db   $7C,$7C,$08,$08,$08,$08,$00,$00                ; '4' rows 4-7
  db   $7C,$7C,$40,$40,$78,$78,$04,$04                ; '5' rows 0-3
  db   $04,$04,$44,$44,$38,$38,$00,$00                ; '5' rows 4-7
  db   $18,$18,$20,$20,$40,$40,$78,$78                ; '6' rows 0-3
  db   $44,$44,$44,$44,$38,$38,$00,$00                ; '6' rows 4-7
  db   $7C,$7C,$04,$04,$08,$08,$10,$10                ; '7' rows 0-3
  db   $20,$20,$20,$20,$20,$20,$00,$00                ; '7' rows 4-7
  db   $38,$38,$44,$44,$44,$44,$38,$38                ; '8' rows 0-3
  db   $44,$44,$44,$44,$38,$38,$00,$00                ; '8' rows 4-7
  db   $38,$38,$44,$44,$44,$44,$3C,$3C                ; '9' rows 0-3
  db   $04,$04,$08,$08,$30,$30,$00,$00                ; '9' rows 4-7
  db   $40,$40,$40,$40,$40,$40,$40,$40                ; 'L' rows 0-3
  db   $40,$40,$40,$40,$7C,$7C,$00,$00                ; 'L' rows 4-7
  db   $3C,$3C,$40,$40,$40,$40,$38,$38                ; 'S' rows 0-3
  db   $04,$04,$04,$04,$78,$78,$00,$00                ; 'S' rows 4-7
  db   $44,$44,$44,$44,$44,$44,$7C,$7C                ; 'H' rows 0-3
  db   $44,$44,$44,$44,$44,$44,$00,$00                ; 'H' rows 4-7
  db   $00,$00,$00,$00,$00,$00,$00,$00                ; space rows 0-3
  db   $00,$00,$00,$00,$00,$00,$00,$00                ; space rows 4-7
FontData_End:
